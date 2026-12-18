package com.sijia.flutter.sijia_base_kit.plugin.air_transfer.udp;

import com.google.gson.Gson;
import com.google.gson.JsonParseException;
import com.google.gson.reflect.TypeToken;
import com.google.gson.stream.JsonReader;
import com.google.gson.stream.JsonToken;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;
import com.sijia.flutter.sijia_base_kit.plugin.notification.SJNotificationUtils;
import com.sijia.flutter.sijia_base_kit.utils.InMainThread;
import com.sijia.flutter.sijia_base_kit.utils.SJMapParser;

import java.io.IOException;
import java.io.StringReader;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * 接收 AirTransfer 的 IPv4 UDP 广播，解析出服务信息后通知 Flutter。
 * 每个引擎持有独立订阅句柄，接收器统一管理票据、绑定等待及共享套接字的生命周期。
 */
public class UDPBroadcastReceiver {
    private static final String TAG = "AirTransfer";
    private static final String TAG1 = "UDP";
    private static final String SERVER_NAME = "AirTransferServer";
    private static final int PORT = 9696;
    private static final int BUFFER_SIZE = 20480;
    private static final int MAX_JSON_DEPTH = 32;
    private static final long BIND_TIMEOUT_SECONDS = 3;
    // 收包线程意外退出后稍后再绑，避免端口刚释放时立刻失败。
    private static final long RESTART_DELAY_MS = 1000;
    private static final Gson gson = new Gson();

    private final Object lock = new Object();
    // 订阅和套接字使用同一把锁，避免最后一次停止与下一次启动交错。
    private int activeSubscriptionCount;
    private int nextTicket;
    // 绑定等待放到后台串行执行，主线程仍能立即取消尚未完成的订阅。
    private final ExecutorService startExecutor = Executors.newSingleThreadExecutor(runnable -> {
        Thread thread = new Thread(runnable, "AirTransferStart");
        thread.setDaemon(true);
        return thread;
    });
    // 与启动队列分开，重新绑定的延迟不能堵住正在等待结果的启动任务。
    private final ScheduledExecutorService restartExecutor = Executors.newSingleThreadScheduledExecutor(runnable -> {
        Thread thread = new Thread(runnable, "AirTransferRestart");
        thread.setDaemon(true);
        return thread;
    });
    private UDPBroadcastStartRequest currentStart;
    // 每开一轮接收加一。停止后再启动时，已经排队的旧广播对不上这个编号。
    private long deliveryGeneration;

    /**
     * 一轮接收线程的绑定结果。过期等待只能碰自己这一轮的套接字。
     */
    private static final class UDPBroadcastStartRequest {
        private final CountDownLatch bindLatch = new CountDownLatch(1);
        private Thread receiverThread;
        private DatagramSocket socket;
        private Exception bindError;

        private UDPBroadcastStartRequest() {
        }
    }

    /**
     * 启动结果在主线程回传；票据对应本次调用，started 表示端口绑定成功且订阅仍有效。
     */
    public interface StartCallback {
        /**
         * 回传本次订阅的编号和绑定结果；关闭句柄上的新请求使用编号 0 并返回失败。
         */
        void onStarted(int ticket, boolean started);
    }

    /**
     * 隔离一个引擎持有的票据，关闭后不能再次启动，也不会影响其他引擎。
     */
    public final class UDPBroadcastSubscription {
        // 全部字段均由接收器的 lock 保护；同一引擎可以嵌套打开多份服务列表。
        private final ArrayDeque<Integer> tickets = new ArrayDeque<>();
        private boolean closed;

        /**
         * 句柄只能由接收器创建，保证订阅始终归属同一个接收器。
         */
        private UDPBroadcastSubscription() {
        }

        /**
         * 新增一份订阅，异步等待端口绑定，并在主线程回传结果。
         */
        public void start(StartCallback callback) {
            startSubscription(this, callback);
        }

        /**
         * 只释放本句柄中的指定票据，编号不存在时不影响其他订阅。
         */
        public boolean stop(int ticket) {
            return stopSubscription(this, ticket);
        }

        /**
         * 永久关闭句柄并释放全部剩余票据；排队中的启动任务随之失效。
         */
        public void close() {
            closeSubscription(this);
        }
    }

    private UDPBroadcastReceiver() {
    }

    private static class SJSharedHolder {
        private static final UDPBroadcastReceiver INSTANCE = new UDPBroadcastReceiver();
    }

    /**
     * 获取全局共享的接收器。
     */
    public static UDPBroadcastReceiver shared() {
        return SJSharedHolder.INSTANCE;
    }

    /**
     * 为一个引擎创建独立句柄；创建本身不会启动 UDP 或增加订阅数。
     */
    public UDPBroadcastSubscription createSubscription() {
        return new UDPBroadcastSubscription();
    }

    /**
     * 先登记票据，再在后台等待绑定。关闭句柄不能重新登记，也不会提交启动任务。
     */
    private void startSubscription(UDPBroadcastSubscription subscription, StartCallback callback) {
        Objects.requireNonNull(callback, "callback 不能为空");
        final int ticket;
        synchronized (lock) {
            if (subscription.closed) {
                ticket = 0;
            } else {
                // 0 是无效票据，整数回绕时跳过它，也不复用本句柄仍在持有的编号。
                do {
                    nextTicket++;
                } while (nextTicket == 0 || subscription.tickets.contains(nextTicket));
                ticket = nextTicket;
                subscription.tickets.addLast(ticket);
                activeSubscriptionCount++;
            }
        }
        if (ticket == 0) {
            replyStartResult(subscription, callback, ticket, false);
            return;
        }
        try {
            startExecutor.execute(() -> finishStart(subscription, ticket, callback));
        } catch (Exception e) {
            SJLogUtils.e("startBroadcastReceiver 失败", e.toString(), TAG, TAG1, "", "");
            finishSubscription(subscription, ticket, false);
            replyStartResult(subscription, callback, ticket, false);
        }
    }

    /**
     * 登记接收轮次时核对票据，随后在锁外等待，停止请求无需等待端口绑定。
     */
    private void finishStart(UDPBroadcastSubscription subscription, int ticket, StartCallback callback) {
        boolean started = false;
        try {
            UDPBroadcastStartRequest request;
            synchronized (lock) {
                request = !subscription.closed && subscription.tickets.contains(ticket) ? beginStart() : null;
            }
            if (request != null) {
                started = awaitStart(request);
            }
        } catch (Exception e) {
            SJLogUtils.e("startBroadcastReceiver 失败", e.toString(), TAG, TAG1, "", "");
        }
        boolean accepted = finishSubscription(subscription, ticket, started);
        replyStartResult(subscription, callback, ticket, accepted);
    }

    /**
     * 绑定失败时撤销票据；已经被停止或关闭的票据不会重复扣减。
     */
    private boolean finishSubscription(UDPBroadcastSubscription subscription, int ticket, boolean started) {
        synchronized (lock) {
            if (subscription.closed || !subscription.tickets.contains(ticket)) {
                return false;
            }
            if (started) {
                return true;
            }
            subscription.tickets.remove(Integer.valueOf(ticket));
            applyRemoval(1);
            return false;
        }
    }

    /**
     * 在主线程交付绑定结果。排队期间被停止的订阅不得再回传启动成功。
     */
    private void replyStartResult(UDPBroadcastSubscription subscription, StartCallback callback, int ticket, boolean started) {
        InMainThread.run(() -> {
            final boolean accepted;
            synchronized (lock) {
                accepted = started && !subscription.closed && subscription.tickets.contains(ticket);
            }
            try {
                callback.onStarted(ticket, accepted);
            } catch (Exception e) {
                SJLogUtils.e("startBroadcastReceiver 返回结果失败", e.toString(), TAG, TAG1, "", "");
            }
        });
    }

    /**
     * 精确释放本句柄的一张票据，其他引擎或嵌套列表的票据不受影响。
     */
    private boolean stopSubscription(UDPBroadcastSubscription subscription, int ticket) {
        synchronized (lock) {
            if (!subscription.tickets.remove(Integer.valueOf(ticket))) {
                return false;
            }
            applyRemoval(1);
            return true;
        }
    }

    /**
     * 标记句柄永久关闭并释放全部票据，旧后台任务检查票据后即可自然取消。
     */
    private void closeSubscription(UDPBroadcastSubscription subscription) {
        synchronized (lock) {
            if (subscription.closed) {
                return;
            }
            subscription.closed = true;
            int released = subscription.tickets.size();
            subscription.tickets.clear();
            applyRemoval(released);
        }
    }

    /**
     * 扣减共享订阅数，最后一份退出时才关闭套接字。调用方必须持有 lock。
     */
    private void applyRemoval(int removed) {
        if (removed <= 0) {
            return;
        }
        activeSubscriptionCount -= removed;
        if (activeSubscriptionCount == 0) {
            stopRequest(currentStart);
        }
    }

    /**
     * 登记接收线程并立即返回。已经在接收时复用当前这轮绑定。
     */
    private UDPBroadcastStartRequest beginStart() {
        synchronized (lock) {
            if (currentStart != null && currentStart.bindError != null) {
                // 上一轮绑定失败后先清掉，下一次请求才能重新启动。
                stopRequest(currentStart);
            }
            if (currentStart != null) {
                return currentStart;
            }
            deliveryGeneration++;
            UDPBroadcastStartRequest request = new UDPBroadcastStartRequest();
            request.receiverThread = new Thread(() -> receiveBroadcast(request), "AirTransferUDPReceiver");
            currentStart = request;
            try {
                request.receiverThread.start();
            } catch (RuntimeException e) {
                currentStart = null;
                finishBind(request, e);
                throw e;
            }
            return request;
        }
    }

    /**
     * 等待这一轮端口绑定。某一次等待超时只放弃自己的票据，不关闭其他订阅还在用的套接字。
     */
    private boolean awaitStart(UDPBroadcastStartRequest request) {
        Objects.requireNonNull(request, "request 不能为空");
        try {
            if (!request.bindLatch.await(BIND_TIMEOUT_SECONDS, TimeUnit.SECONDS)) {
                SJLogUtils.e("UDP 绑定超时", "", TAG, TAG1, "", "");
                return false;
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            SJLogUtils.e("UDP 绑定等待被中断", "", TAG, TAG1, "", "");
            return false;
        }
        synchronized (lock) {
            return currentStart == request
                    && request.bindError == null
                    && request.socket != null
                    && request.socket.isBound()
                    && !request.socket.isClosed();
        }
    }

    /**
     * 绑定本轮套接字，然后一直读到停止。旧线程不能清理新一轮的状态。
     */
    private void receiveBroadcast(UDPBroadcastStartRequest request) {
        DatagramSocket receiverSocket = null;
        try {
            synchronized (lock) {
                // stop 可能在线程开始运行前调用，此时不再创建套接字。
                if (currentStart != request) {
                    return;
                }
            }
            // 套接字先交给本方法的局部变量，绑定失败时 finally 仍能关闭它。
            receiverSocket = new DatagramSocket(null);
            if (!bindSocket(request, receiverSocket)) {
                return;
            }
            readPackets(request, receiverSocket);
        } catch (Exception e) {
            boolean shouldLog;
            synchronized (lock) {
                finishBind(request, e);
                // 停止时关闭尚未绑定完成的套接字，这个异常是正常取消。
                shouldLog = currentStart == request;
            }
            if (shouldLog) {
                SJLogUtils.e("UDP 绑定或接收失败", e.toString(), TAG, TAG1, "", "");
            }
        } finally {
            boolean restart = false;
            synchronized (lock) {
                if (receiverSocket != null) {
                    receiverSocket.close();
                }
                finishBind(request, new IllegalStateException("接收线程已结束"));
                // 主动停止已经把 currentStart 清掉。这里仍是当前轮，说明线程自己退出，订阅还在就要重绑。
                if (currentStart == request) {
                    currentStart = null;
                    deliveryGeneration++;
                    restart = activeSubscriptionCount > 0;
                }
            }
            if (restart) {
                scheduleRestart();
            }
        }
    }

    /**
     * 订阅还在时延迟重开接收线程。延迟结束前若已停止或已有新一轮，则不再启动。
     */
    private void scheduleRestart() {
        SJLogUtils.d("UDP 接收中断，准备重新绑定", "", TAG, TAG1, "", "");
        restartExecutor.schedule(() -> {
            synchronized (lock) {
                if (activeSubscriptionCount <= 0 || currentStart != null) {
                    return;
                }
                try {
                    beginStart();
                } catch (RuntimeException e) {
                    SJLogUtils.e("UDP 重新绑定失败", e.toString(), TAG, TAG1, "", "");
                }
            }
        }, RESTART_DELAY_MS, TimeUnit.MILLISECONDS);
    }

    /**
     * 在 bind 前打开端口复用，并登记套接字。停止发生在绑定完成前时返回 false。
     */
    private boolean bindSocket(UDPBroadcastStartRequest request, DatagramSocket receiverSocket) throws Exception {
        synchronized (lock) {
            if (currentStart != request) {
                return false;
            }
            // 绑定前就登记套接字，停止时不必等 bind 返回，关闭即可取消。
            request.socket = receiverSocket;
        }
        receiverSocket.setReuseAddress(true);
        receiverSocket.setBroadcast(true);
        receiverSocket.bind(new InetSocketAddress(PORT));
        synchronized (lock) {
            if (currentStart != request || receiverSocket.isClosed()) {
                return false;
            }
            finishBind(request, null);
        }
        return true;
    }

    /**
     * 持续读取广播。单次收包失败只记日志，套接字关闭或线程中断才退出。
     */
    private void readPackets(UDPBroadcastStartRequest request, DatagramSocket receiverSocket) {
        Thread currentThread = Thread.currentThread();
        byte[] buffer = new byte[BUFFER_SIZE];
        while (!receiverSocket.isClosed() && !currentThread.isInterrupted()) {
            DatagramPacket packet = new DatagramPacket(buffer, buffer.length);
            try {
                receiverSocket.receive(packet);
                final long generation;
                synchronized (lock) {
                    // 旧线程不能处理新一轮的广播。
                    if (currentStart != request || receiverSocket.isClosed() || currentThread.isInterrupted()) {
                        break;
                    }
                    generation = deliveryGeneration;
                }
                String message = new String(packet.getData(), 0, packet.getLength(), StandardCharsets.UTF_8);
                deliver(message, generation);
            } catch (Exception e) {
                if (receiverSocket.isClosed() || currentThread.isInterrupted()) {
                    break;
                }
                SJLogUtils.e("接收 UDP 广播失败", e.toString(), TAG, TAG1, "", "");
            }
        }
    }

    /**
     * 只放行一次绑定等待，并保留最先出现的成功或失败。
     */
    private void finishBind(UDPBroadcastStartRequest request, Exception error) {
        synchronized (lock) {
            if (request.bindLatch.getCount() == 0) {
                return;
            }
            request.bindError = error;
            request.bindLatch.countDown();
        }
    }

    /**
     * 只停止仍然是当前轮次的那一次启动。
     */
    private void stopRequest(UDPBroadcastStartRequest request) {
        synchronized (lock) {
            if (request == null || currentStart != request) {
                return;
            }
            currentStart = null;
            deliveryGeneration++;
            if (request.socket != null) {
                request.socket.close();
            }
            if (request.receiverThread != null) {
                request.receiverThread.interrupt();
            }
            finishBind(request, new IllegalStateException("接收线程已停止"));
        }
    }

    /**
     * 只把仍属于这一轮的 AirTransferServer 广播通知给 Flutter。
     */
    private void deliver(String message, long generation) {
        if (!isCurrentDelivery(generation)) {
            return;
        }
        Map<String, Object> server = parseServer(message);
        if (server == null) {
            return;
        }
        InMainThread.run(() -> {
            if (isCurrentDelivery(generation)) {
                SJNotificationUtils.sendNotificationToFlutter(SERVER_NAME, server);
            }
        });
    }

    /**
     * 这一轮接收还没被停止或替换。
     */
    private boolean isCurrentDelivery(long generation) {
        synchronized (lock) {
            return currentStart != null && deliveryGeneration == generation;
        }
    }

    /**
     * 过滤空白、非对象和超深 JSON。解析失败时返回 null，不中断后续收包。
     */
    private static Map<String, Object> parseServer(String message) {
        if (message == null) {
            return null;
        }
        String text = message.trim();
        if (!text.startsWith("{") || !text.endsWith("}")) {
            return null;
        }
        try {
            if (!isJsonDepthSafe(text)) {
                return null;
            }
            TypeToken<Map<String, Object>> token = new TypeToken<>() {
            };
            Map<String, Object> map = gson.fromJson(text, token.getType());
            if (!SERVER_NAME.equals(SJMapParser.getString(map, "name", ""))) {
                return null;
            }
            return map;
        } catch (IOException | JsonParseException e) {
            SJLogUtils.e("解析 AirTransfer 广播失败", e.toString(), TAG, TAG1, "", "");
            return null;
        }
    }

    /**
     * 非递归检查 JSON 嵌套。根对象计为第一层，并忽略字符串、转义和注释里的括号。
     *
     * @return 结构完整且深度未超过上限时返回 true。
     */
    private static boolean isJsonDepthSafe(String text) throws IOException {
        try (JsonReader reader = new JsonReader(new StringReader(text))) {
            reader.setLenient(true);
            int depth = 0;
            while (true) {
                JsonToken token = reader.peek();
                switch (token) {
                    case BEGIN_OBJECT:
                    case BEGIN_ARRAY:
                        if (++depth > MAX_JSON_DEPTH) {
                            return false;
                        }
                        if (token == JsonToken.BEGIN_OBJECT) {
                            reader.beginObject();
                        } else {
                            reader.beginArray();
                        }
                        break;
                    case END_OBJECT:
                        reader.endObject();
                        depth--;
                        break;
                    case END_ARRAY:
                        reader.endArray();
                        depth--;
                        break;
                    case NAME:
                        reader.nextName();
                        break;
                    case STRING:
                    case NUMBER:
                    case BOOLEAN:
                    case NULL:
                        reader.skipValue();
                        break;
                    case END_DOCUMENT:
                        return true;
                    default:
                        throw new IOException("不支持的 JSON 标记：" + token);
                }
            }
        }
    }
}
