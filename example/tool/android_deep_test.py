#!/usr/bin/env python3
"""Run the Android example's deep-test APK on an ADB emulator."""

import argparse
from contextlib import ExitStack
from datetime import datetime, timezone
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path, PurePosixPath
from queue import Empty, Queue
import re
import subprocess
from threading import Thread
import time
from urllib.parse import urlencode, urlsplit
from urllib.request import urlopen

PACKAGE = "com.sijia.flutter.sijia_base_kit_example"
ACTIVITY = f"{PACKAGE}/.deep_test.DeepTestActivity"
PORT = 18765
EXAMPLE = Path(__file__).resolve().parents[1]
EVENT = re.compile(r"^\d\d-\d\d\s+\S+\s+(\d+)\s+.*?(?:\[SJDeepTest\]|SJDeepHost:)\s+(\{.*\})$")


class EchoHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = json.dumps({"source": "host-loopback", "request": self.path}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def save_json(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def capture_log(process, path, messages):
    try:
        with path.open("w", encoding="utf-8") as log:
            for line in process.stdout:
                log.write(line)
                log.flush()
                messages.put(line)
    finally:
        messages.put(None)


def stop_logcat(process, log_thread):
    process.terminate()
    try:
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait(timeout=5)
    if log_thread.ident is not None:
        log_thread.join(timeout=5)
    process.stdout.close()


def collect_dart(vm_url, isolate_id):
    query = urlencode({"isolateId": isolate_id, "gc": "true"})
    with urlopen(f"{vm_url}getAllocationProfile?{query}", timeout=5) as response:
        value = json.load(response)
    if value.get("result", value).get("type") != "AllocationProfile":
        raise RuntimeError(f"Unexpected Dart VM GC response: {value}")


def run(device_id, apk, output):
    command = ["adb", "-s", device_id]

    def adb(*args, timeout=20):
        return subprocess.check_output([*command, *args], text=True, timeout=timeout).strip()

    if not device_id.startswith("emulator-"):
        raise ValueError("Use an Android emulator serial from adb devices")
    if not apk.is_file():
        raise FileNotFoundError(f"Build the deep-test APK first: {apk}")
    if adb("shell", "getprop", "sys.boot_completed") != "1":
        raise RuntimeError("Wait for the Android emulator to finish booting")

    output.mkdir(parents=True, exist_ok=False)
    metadata = {
        "startedAt": datetime.now(timezone.utc).isoformat(),
        "device": device_id,
        "avd": adb("emu", "avd", "name").splitlines()[0],
        "android": adb("shell", "getprop", "ro.build.version.release"),
        "api": adb("shell", "getprop", "ro.build.version.sdk"),
        "apk": str(apk),
        "apkSha256": hashlib.sha256(apk.read_bytes()).hexdigest(),
    }
    save_json(output / "metadata.json", metadata)

    with ThreadingHTTPServer(("127.0.0.1", PORT), EchoHandler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        forward = None
        with ExitStack() as cleanup:
            cleanup.callback(server.shutdown)
            adb("reverse", "--no-rebind", f"tcp:{PORT}", f"tcp:{PORT}")
            cleanup.callback(adb, "reverse", "--remove", f"tcp:{PORT}")
            installed = adb("install", "-r", str(apk), timeout=90)
            (output / "install.txt").write_text(installed + "\n", encoding="utf-8")
            adb("shell", "am", "force-stop", PACKAGE)
            adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
            adb("shell", "wm", "dismiss-keyguard")
            messages = Queue()
            logcat = subprocess.Popen(
                [*command, "logcat", "-b", "main", "-b", "crash", "-v", "threadtime", "-T", "1",
                 "SJDeepHost:I", "flutter:I", "AndroidRuntime:E", "*:S"],
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                encoding="utf-8",
                errors="replace",
            )
            log_thread = Thread(
                target=capture_log, args=(logcat, output / "logcat.txt", messages), daemon=True
            )
            cleanup.callback(stop_logcat, logcat, log_thread)
            log_thread.start()
            launch = adb("shell", "am", "start", "-W", "-n", ACTIVITY, timeout=45)
            (output / "launch.txt").write_text(launch + "\n", encoding="utf-8")
            if "Status: ok" not in launch:
                raise RuntimeError(f"Could not launch the deep-test activity: {launch}")
            pid = adb("shell", "pidof", PACKAGE)
            vm_url = None
            isolate_id = None
            gc_requests = []
            deadline = time.monotonic() + 360
            while time.monotonic() < deadline:
                try:
                    line = messages.get(timeout=2)
                except Empty:
                    if adb("shell", "pidof", PACKAGE) != pid:
                        raise RuntimeError("Deep-test process exited. See logcat.txt")
                    continue
                if line is None:
                    raise RuntimeError("ADB logcat exited. See logcat.txt")
                match = EVENT.search(line)
                if match is None or match[1] != pid:
                    continue
                try:
                    event = json.loads(match[2])
                except json.JSONDecodeError:
                    # Logcat may truncate long error messages. The persisted report has the full JSON.
                    continue
                name = event.get("event")
                if name == "ready":
                    uri = urlsplit(event["serverUri"])
                    if uri.port is None:
                        raise RuntimeError("The Dart VM service has no port")
                    if forward is not None:
                        raise RuntimeError("The test process emitted a second VM ready event")
                    forward = adb("forward", "tcp:0", f"tcp:{uri.port}")
                    cleanup.callback(adb, "forward", "--remove", f"tcp:{forward}")
                    vm_url = f"http://127.0.0.1:{forward}{uri.path}"
                    isolate_id = event["isolateId"]
                    metadata["sessionId"] = event["bootstrap"]["sessionId"]
                elif name == "case.end":
                    outcome = "PASS" if event["passed"] else "FAIL"
                    print(f"{event['id']} {outcome} ({event['elapsedMs']} ms)", flush=True)
                elif name == "background.request":
                    adb("shell", "input", "keyevent", "KEYCODE_HOME")
                    time.sleep(event["holdMillis"] / 1000)
                    resume = adb("shell", "am", "start", "-W", "-n", ACTIVITY)
                    (output / "resume.txt").write_text(resume + "\n", encoding="utf-8")
                elif name == "gc.request":
                    if vm_url is None:
                        raise RuntimeError("Dart VM service was unavailable during GC")
                    collect_dart(vm_url, isolate_id)
                    gc_requests.append({"nativeSequence": event["sequence"], "type": "AllocationProfile"})
                    save_json(output / "dart-gc.json", gc_requests)
                elif name == "run.finished":
                    report_path = PurePosixPath(event["reportPath"])
                    if (not re.fullmatch(r"/data/(?:user/\d+|data)/" + re.escape(PACKAGE)
                                         + r"/files/deep-tests/sijia_base_kit/[a-f0-9-]+/report-\d+\.json",
                                         str(report_path))):
                        raise RuntimeError(f"Unexpected test report path: {report_path}")
                    for file in (report_path.name, "events.jsonl", "native-events.jsonl"):
                        content = adb("exec-out", "run-as", PACKAGE, "cat", str(report_path.parent / file))
                        (output / file).write_text(content + "\n", encoding="utf-8")
                    report = json.loads((output / report_path.name).read_text(encoding="utf-8"))
                    metadata["completedAt"] = datetime.now(timezone.utc).isoformat()
                    metadata["reportPath"] = str(report_path)
                    save_json(output / "metadata.json", metadata)
                    print(f"{len(report['cases'])} cases, {report['passed']} passed assertions, "
                          f"{report['failed']} failed assertions, {len(report['asyncErrors'])} async errors, "
                          f"{len(gc_requests)} Dart GCs")
                    return int(report["failed"] > 0 or bool(report["asyncErrors"]))
            raise TimeoutError("Deep test did not finish within 360 seconds. See logcat.txt")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("device", help="emulator serial from adb devices")
    parser.add_argument("output", type=Path, help="new directory for the report and execution logs")
    parser.add_argument("--apk", type=Path, default=EXAMPLE / "build/app/outputs/flutter-apk/app-debug.apk")
    args = parser.parse_args()
    try:
        return run(args.device, args.apk, args.output)
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
