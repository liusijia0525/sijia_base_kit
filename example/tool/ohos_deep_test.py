#!/usr/bin/env python3
"""Run the HarmonyOS example's deep-test HAP with real Dart VM GC."""

import argparse
from contextlib import ExitStack
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path, PurePosixPath
import random
import re
import shutil
import subprocess
from queue import Empty, Queue
from threading import Thread
import time
from urllib.parse import urlencode, urlsplit
from urllib.request import urlopen


EXAMPLE = Path(__file__).resolve().parents[1]
OHOS = EXAMPLE / "ohos"
BUNDLE = "com.example.sijia_base_kit_example"
ABILITY = "EntryAbility"
HAP = OHOS / "entry/build/default/outputs/default/entry-default-signed.hap"
EVENT = re.compile(r"\[SJDeepTest\]\s+(\{.*\})$")
NATIVE_EVENT = re.compile(r"SJDeepHost:\s+(\{.*\})$")
VM_URI = re.compile(r"(?:Dart VM service is listening on|VM Service URL on device:)\s+(https?://\S+)")


def save_json(path: Path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def run_checked(command, *, cwd=None, timeout=60, capture=True):
    return subprocess.run(
        command,
        cwd=cwd,
        check=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.STDOUT if capture else None,
        timeout=timeout,
    )


def collect_dart(vm_url, isolate_id):
    query = urlencode({"isolateId": isolate_id, "gc": "true"})
    with urlopen(f"{vm_url}getAllocationProfile?{query}", timeout=5) as response:
        value = json.load(response)
    result = value.get("result", value)
    if result.get("type") != "AllocationProfile":
        raise RuntimeError(f"Unexpected Dart VM GC response: {value}")


def read_device_file(hdc, device, bundle, remote, local):
    try:
        local.unlink()
    except FileNotFoundError:
        pass
    run_checked(
        [hdc, "-t", device, "file", "recv", "-b", bundle, remote, str(local)],
        timeout=60,
    )
    return local.read_text(encoding="utf-8")


def choose_host_port(hdc, device, device_port):
    """Create an hdc forward, retrying stale/random port collisions."""
    for _ in range(12):
        host_port = random.randint(50000, 65500)
        command = [hdc, "-t", device, "fport", f"tcp:{host_port}", f"tcp:{device_port}"]
        result = subprocess.run(
            command,
            text=True,
            encoding="utf-8",
            errors="replace",
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=15,
        )
        output = result.stdout.lower()
        if result.returncode == 0 and not any(token in output for token in ("fail", "error")):
            return host_port
    raise RuntimeError(f"Could not forward Dart VM service port {device_port}")


def remove_forward(hdc, device, host_port, device_port):
    subprocess.run(
        [hdc, "-t", device, "fport", "rm", f"tcp:{host_port}", f"tcp:{device_port}"],
        text=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        timeout=15,
    )


def install_hap(hdc, device, hap):
    remote = "data/local/tmp/flutterInstallTemp"
    run_checked([hdc, "-t", device, "shell", "rm", "-rf", remote], timeout=30)
    run_checked([hdc, "-t", device, "shell", "mkdir", remote], timeout=30)
    run_checked([hdc, "-t", device, "file", "send", str(hap), remote], timeout=90)
    try:
        run_checked([hdc, "-t", device, "shell", "bm", "install", "-p", remote], timeout=120)
    finally:
        subprocess.run(
            [hdc, "-t", device, "shell", "rm", "-rf", remote],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=30,
        )


def build_hap(flutter, target):
    run_checked(
        [flutter, "build", "hap", "--debug", "--target", str(target)],
        cwd=EXAMPLE,
        timeout=900,
        capture=False,
    )
    if HAP.is_file():
        return HAP
    candidates = sorted(
        OHOS.glob("**/*-signed.hap"), key=lambda path: path.stat().st_mtime, reverse=True
    )
    if not candidates:
        raise FileNotFoundError("Flutter did not produce a signed HarmonyOS HAP")
    return candidates[0]


def start_log(hdc, device):
    return subprocess.Popen(
        [hdc, "-t", device, "shell", "hilog", "-v", "time"],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )


def stop_process(process):
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=5)
    if process.stdout is not None:
        process.stdout.close()


def capture_log(process, path, messages):
    try:
        with path.open("w", encoding="utf-8") as log_file:
            for line in process.stdout:
                log_file.write(line)
                log_file.flush()
                messages.put(line)
    finally:
        messages.put(None)


def run(device, output, *, flutter, hdc, target, cycles, skip_build):
    output.mkdir(parents=True, exist_ok=False)
    hdc = str(Path(hdc).expanduser())
    flutter = str(Path(flutter).expanduser())
    run_checked([hdc, "-t", device, "shell", "echo", "connected"], timeout=20)

    hap = HAP if skip_build else build_hap(flutter, target)
    if not hap.is_file():
        raise FileNotFoundError(f"HAP does not exist: {hap}")
    metadata = {
        "startedAt": datetime.now(timezone.utc).isoformat(),
        "device": device,
        "bundle": BUNDLE,
        "hap": str(hap),
        "hapSha256": hashlib.sha256(hap.read_bytes()).hexdigest(),
        "target": str(target),
        "cycles": cycles,
    }
    save_json(output / "metadata.json", metadata)

    with ExitStack() as cleanup:
        install_hap(hdc, device, hap)
        cleanup.callback(
            lambda: subprocess.run(
                [hdc, "-t", device, "shell", "aa", "force-stop", BUNDLE],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=20,
            )
        )
        run_checked([hdc, "-t", device, "shell", "hilog", "-r"], timeout=20)
        logs = start_log(hdc, device)
        cleanup.callback(stop_process, logs)
        log_path = output / "hilog.txt"
        messages = Queue()
        log_thread = Thread(target=capture_log, args=(logs, log_path, messages), daemon=True)
        log_thread.start()
        cleanup.callback(log_thread.join, 5)

        launch = run_checked(
            [
                hdc,
                "-t",
                device,
                "shell",
                "aa",
                "start",
                "-a",
                ABILITY,
                "-b",
                BUNDLE,
                "--ps",
                "sjDeepTest",
                "true",
            ],
            timeout=45,
        ).stdout
        (output / "launch.txt").write_text(launch + "\n", encoding="utf-8")
        attach = subprocess.run(
            [hdc, "-t", device, "shell", "aa", "attach", "-b", BUNDLE],
            text=True,
            encoding="utf-8",
            errors="replace",
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=45,
        ).stdout
        (output / "attach.txt").write_text(attach + "\n", encoding="utf-8")

        vm_url = None
        isolate_id = None
        forwarded = None
        gc_requests = []
        report_path = None
        started = time.monotonic()
        deadline = started + 900
        while time.monotonic() < deadline:
            try:
                raw_line = messages.get(timeout=2)
            except Empty:
                if logs.poll() is not None:
                    raise RuntimeError("hdc hilog exited before the deep test finished")
                continue
            if raw_line is None:
                raise RuntimeError("hdc hilog exited before the deep test finished")
            line = raw_line.rstrip()
            event = None
            match = EVENT.search(line) or NATIVE_EVENT.search(line)
            if match:
                try:
                    event = json.loads(match.group(1))
                except json.JSONDecodeError:
                    continue
            if event is None:
                vm_match = VM_URI.search(line)
                if vm_match and forwarded is None:
                    uri = urlsplit(vm_match.group(1))
                    forwarded = choose_host_port(hdc, device, uri.port)
                    vm_url = f"http://127.0.0.1:{forwarded}{uri.path}"
                    cleanup.callback(remove_forward, hdc, device, forwarded, uri.port)
                continue

            name = event.get("event")
            if name == "ready":
                uri = urlsplit(event.get("serverUri") or "")
                if uri.port is None or not uri.path:
                    raise RuntimeError(f"Deep test emitted an invalid VM service URI: {event}")
                if forwarded is None:
                    forwarded = choose_host_port(hdc, device, uri.port)
                    cleanup.callback(remove_forward, hdc, device, forwarded, uri.port)
                vm_url = f"http://127.0.0.1:{forwarded}{uri.path}"
                isolate_id = event.get("isolateId")
                metadata["sessionId"] = event.get("bootstrap", {}).get("sessionId")
                metadata["vmService"] = vm_url
                save_json(output / "metadata.json", metadata)
            elif name == "background.request":
                subprocess.run(
                    [hdc, "-t", device, "shell", "uitest", "uiInput", "keyEvent", "Home"],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    timeout=20,
                )
                time.sleep(float(event.get("holdMillis", 1600)) / 1000)
                run_checked(
                    [
                        hdc,
                        "-t",
                        device,
                        "shell",
                        "aa",
                        "start",
                        "-a",
                        ABILITY,
                        "-b",
                        BUNDLE,
                        "--ps",
                        "sjDeepTest",
                        "true",
                    ],
                    timeout=45,
                )
            elif name == "gc.request":
                if vm_url is None or not isolate_id:
                    raise RuntimeError("Dart VM service was unavailable during GC")
                last_error = None
                for _ in range(8):
                    try:
                        collect_dart(vm_url, isolate_id)
                        last_error = None
                        break
                    except Exception as error:  # service can briefly pause during lifecycle transitions
                        last_error = error
                        time.sleep(0.25)
                if last_error is not None:
                    raise RuntimeError(f"Dart VM GC failed: {last_error}")
                gc_requests.append({"nativeSequence": event["sequence"], "type": "AllocationProfile"})
                save_json(output / "dart-gc.json", gc_requests)
            elif name == "run.finished":
                report_path = PurePosixPath(event["reportPath"])
                save_json(output / "run-finished.json", event)
                report = None
                try:
                    report_file = output / report_path.name
                    report = json.loads(read_device_file(hdc, device, BUNDLE, str(report_path), report_file))
                    save_json(output / report_path.name, report)
                    for filename in ("events.jsonl", "native-events.jsonl"):
                        read_device_file(hdc, device, BUNDLE, str(report_path.parent / filename), output / filename)
                except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
                    (output / "report-unavailable.txt").write_text(
                        f"{error}\npath={report_path}\n", encoding="utf-8"
                    )
                metadata["completedAt"] = datetime.now(timezone.utc).isoformat()
                metadata["reportPath"] = str(report_path)
                metadata["reportAvailable"] = report is not None
                save_json(output / "metadata.json", metadata)
                case_count = event.get("cases", len(report["cases"]) if report is not None else "unknown")
                async_errors = event.get("asyncErrors", len(report["asyncErrors"]) if report is not None else "unknown")
                print(
                    f"{case_count} cases, {event['passed']} passed assertions, "
                    f"{event['failed']} failed assertions, {async_errors} async errors, "
                    f"{len(gc_requests)} Dart GCs"
                )
                return int(event["failed"] > 0)
        raise TimeoutError("HarmonyOS deep test did not finish within 900 seconds")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("device", help="hdc device serial, for example 127.0.0.1:5555")
    parser.add_argument("output", type=Path, help="new directory for reports and execution logs")
    parser.add_argument("--flutter", default=shutil.which("flutter") or "flutter")
    parser.add_argument("--hdc", default="/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc")
    parser.add_argument("--target", type=Path, default=EXAMPLE / "test/ohos_deep_test.dart")
    parser.add_argument("--cycles", type=int, default=30)
    parser.add_argument("--skip-build", action="store_true", help="reuse the existing signed debug HAP")
    args = parser.parse_args()
    try:
        return run(
            args.device,
            args.output,
            flutter=args.flutter,
            hdc=args.hdc,
            target=args.target,
            cycles=max(1, min(args.cycles, 100)),
            skip_build=args.skip_build,
        )
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, TimeoutError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
