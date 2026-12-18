package com.sijia.flutter.sijia_base_kit.plugin.file_storage;

import static com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageModuleConfig.Temp_DIR;
import static com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageModuleConfig.WORK_DIR;

import android.content.Context;
import android.util.Log;

import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;

import java.io.File;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Timer;
import java.util.TimerTask;

public class SJFileStorageManager {

    private static final String TAG = "FileStorageManager";

    /**
     * 计算常量
     */
    public static final long KB = 1024;
    public static final long MB = 1024 * 1024;
    public static final long GB = 1024 * 1024 * 1024;
    public static final long HOUR = 60 * 60;
    public static final long DAY = 24 * HOUR;

    /**
     * 模块配置
     */
    private static final LinkedHashMap<String, SJFileStorageModuleConfig> mModuleConfig = new LinkedHashMap<>();

    /**
     * 定时任务
     */
    private static final Timer mTimer = new Timer();
    private static TimerTask mTimerTask = null;
    private static final Object CLEAN_LOCK = new Object();

    /**
     * 初始化模块配置信息
     */
    public static synchronized void initModuleConfig(final Context context) {
        // 工作目录 (sijia)
        SJFileStorageModuleConfig work = new SJFileStorageModuleConfig(
                WORK_DIR /* sijia */,
                1024 * MB /* 1G */,
                0 /* 不设置超时 */
        );
        SJFileStorageManager.addModuleConfig(context, work);

        // 临时目录 (sijia/cache)
        SJFileStorageModuleConfig temp = new SJFileStorageModuleConfig(
                Temp_DIR /* sijia/cache */,
                500 * MB /* 500M */,
                30 * DAY /* 30天 */
        );
        SJFileStorageManager.addModuleConfig(context, temp);

        // 启动定时任务
        startTimerTask(context);
    }

    /**
     * 添加模块配置信息
     */
    public static synchronized void addModuleConfig(final Context context, final SJFileStorageModuleConfig config) {
        // Check
        if (config == null) {
            return;
        }

        // Directory
        String directory = getModuleDir(context, config.getFolderName(), true);
        if (directory == null || directory.isEmpty()) {
            return;
        }
        SJLogUtils.i("addModuleConfig", directory, TAG, "", "", "");

        // Put
        mModuleConfig.put(config.getFolderName(), config);
    }

    /**
     * 删除文件
     */
    public static synchronized boolean deleteFile(final String path) {
        // Check
        if (path == null || path.isEmpty()) {
            return false;
        }

        // Delete
        File file = new File(path);
        return deleteFile(file);
    }

    public static synchronized boolean deleteFile(final File file) {
        // Check
        if (file == null) {
            return false;
        }

        // Delete
        if (file.exists() && file.isFile()) {
            return file.delete();
        }
        return true;
    }

    /**
     * 删除文件夹
     */
    public static synchronized boolean deleteDir(final String path) {
        // Check
        if (path == null || path.isEmpty()) {
            return false;
        }

        // Delete
        File file = new File(path);
        return deleteDir(file);
    }

    public static synchronized boolean deleteDir(final File dir) {
        // Check
        if (dir == null) {
            return false;
        }

        // dir isn't a directory then return false
        if (!dir.isDirectory()) {
            return false;
        }

        // dir doesn't exist then return true
        if (!dir.exists()) {
            return true;
        }

        // Delete
        File[] files = dir.listFiles();
        if (files != null) {
            for (File file : files) {
                if (file.isFile()) {
                    if (!deleteFile(file)) return false;
                } else if (file.isDirectory()) {
                    if (!deleteDir(file)) return false;
                }
            }
        }
        return dir.delete();
    }

    /**
     * 启动定时任务
     */
    public static synchronized void startTimerTask(final Context context) {
        if (mTimerTask == null) {
            mTimerTask = new TimerTask() {
                @Override
                public void run() {
                    new Thread(new Runnable() {
                        @Override
                        public void run() {
                            clean(context);
                        }
                    }).start();
                }
            };

            // 延迟启动：30秒
            long delay = 30 * 1000;
            // 循环间隔：15分钟
            long period = 15 * 60 * 1000;
            // start
            mTimer.schedule(mTimerTask, delay, period);
        }
    }

    /**
     * 清理文件
     */
    public static void clean(final Context context) {
        // Check
        if (context == null) {
            return;
        }

        // 目录
        String directory = SJFileStorageDir.getStorageDir(context);
        if (directory == null || directory.isEmpty()) {
            return;
        }

        synchronized (CLEAN_LOCK) {
            final List<Map.Entry<String, SJFileStorageModuleConfig>> modules;
            synchronized (SJFileStorageManager.class) {
                modules = new ArrayList<>(mModuleConfig.entrySet());
            }

            Map<String, String> args = new HashMap<>();
            for (Map.Entry<String, SJFileStorageModuleConfig> entry : modules) {
                String module = entry.getKey();
                SJFileStorageModuleConfig config = entry.getValue();
                long size = cleanModule(context, config);
                args.put(module, getSizeDescribed(size));
            }

            SJLogUtils.i("sizeAfterClean", args, TAG, "", "", "");
        }
    }

    /**
     * 按模块清理
     */
    private static long cleanModule(final Context context, final SJFileStorageModuleConfig config) {
        // Check
        if (context == null || config == null) {
            return 0L;
        }

        // 模块目录
        String module = getModuleDir(context, config.getFolderName(), false);
        if (module == null || module.isEmpty()) {
            return 0L;
        }
        File file = new File(module);
        if (file.isFile()) {
            return 0L;
        }

        // 计算大小（文件占用空间统计）
        long moduleSize = getFileSize(file);
        long availableSize = config.getFolderMaxSize() - moduleSize;

        // 清理文件夹
        return cleanFileDirectory(file, availableSize, config.getFileExpirationTime());
    }

    /**
     * 清理文件夹
     */
    private static long cleanFileDirectory(final File dir, long availableSize, long expirationTime) {
        // 所有文件
        List<File> files = getAllFilesForDirectory(dir);
        if (files.isEmpty()) {
            return 0L;
        }

        // 排序
        Collections.sort(files, new Comparator<File>() {
            @Override
            public int compare(File f1, File f2) {
                if (f1.isDirectory() && f2.isFile()) return -1;
                if (f1.isFile() && f2.isDirectory()) return 1;
                // 按时间排序
                return Long.compare(f1.lastModified(), f2.lastModified());
            }
        });

        // 计算大小（占用空间）
        long size = 0L;

        // 删除
        for (File file : files) {
            try {
                // 不存在（已删除）
                if (!file.exists()) {
                    continue;
                }

                // 忽略隐藏文件
                if (file.isHidden() || file.getPath().contains("/.")) {
                    continue;
                }

                // 删除文件
                boolean delete = false;
                if (expirationTime > 0 && System.currentTimeMillis() - file.lastModified() > expirationTime) {
                    // 超期文件
                    delete = true;
                } else if (availableSize < 0) {
                    // 旧文件
                    delete = true;
                }
                if (delete) {
                    // 删除文件
                    long fileSize = file.length();
                    if (deleteFile(file)) {
                        availableSize += fileSize;
                    }
                } else {
                    // 计算大小
                    size += file.length();
                }
            } catch (Exception e) {
                deleteFile(file);
            }
        }
        return size;
    }

    private static List<File> getAllFilesForDirectory(final File dir) {
        // Check
        final List<File> files = new ArrayList<>();
        if (dir == null || !dir.exists() || !dir.isDirectory()) {
            return files;
        }

        // 列表
        File[] list = dir.listFiles();
        if (list == null) {
            return files;
        }
        for (File file : list) {
            // 忽略隐藏文件
            if (file.isHidden() || file.getPath().contains("/.")) {
                continue;
            }

            // 是否是文件夹
            if (file.isDirectory()) {
                // 文件夹
                files.addAll(getAllFilesForDirectory(file));
            } else {
                // 文件
                files.add(file);
            }
        }
        return files;
    }

    /**
     * 模块绝对路径
     */
    public static synchronized String getModuleDir(final Context context, String module) {
        return getModuleDir(context, module, true);
    }

    public static synchronized String getModuleDir(final Context context, String module, boolean isMakeDirs) {
        // Storage dir
        String dir = SJFileStorageDir.getStorageDir(context);
        if (dir == null || dir.isEmpty()) {
            return null;
        }

        // Sub dir
        if (module == null || module.isEmpty()) {
            dir = dir + File.separator + Temp_DIR;
        } else {
            dir = dir + File.separator + module;
        }

        // Make Dir
        if (isMakeDirs) {
            File file = new File(dir);
            if (!file.exists()) {
                if (!file.mkdirs()) {
                    return null;
                }
            }
        }

        return dir;
    }

    /**
     * 生成文件路径
     */
    public static synchronized String generateFilePath(final Context context, String module, String fileName) {
        // Check
        String dir = getModuleDir(context, module);
        if (dir == null || dir.isEmpty()) {
            return null;
        }

        // File Name
        if (fileName == null || fileName.isEmpty()) {
            fileName = "" + System.currentTimeMillis();
        }
        if (fileName.startsWith(".")) {
            fileName = System.currentTimeMillis() + fileName;
        }
        return dir + File.separator + fileName;
    }

    /**
     * 计算文件夹大小
     */
    private static long getFileSize(final File file) {
        // Check
        if (file == null) {
            return 0L;
        }

        // 不存在（已删除）
        if (!file.exists()) {
            return 0L;
        }

        // 隐藏文件/文件夹
        if (file.isHidden() || file.getPath().contains("/.")) {
            return 0L;
        }

        // 文件夹
        if (file.isDirectory()) {
            String[] aa = file.list();

            // 文件列表
            File[] files = file.listFiles();
            if (files == null || files.length == 0) { // 判断权限
                return 0L;
            }

            // 计算大小
            long size = 0L;
            for (File f : files) {
                size += getFileSize(f);
            }
            Log.d(TAG, "getFileSize:: " + file.getAbsolutePath() + ": " + getSizeDescribed(size));
            return size;
        }

        // 文件
        Log.d(TAG, "getFileSize:: " + file.getAbsolutePath() + ": " + getSizeDescribed(file.length()));
        return file.length();
    }

    /**
     * 文件夹大小描述
     */
    private static String getSizeDescribed(long size) {
        if (size < KB) {
            return size + "B";
        } else if (size < MB) {
            double f = (double) size / KB;
            return String.format(Locale.getDefault(), "%.2fK", f);
        } else if (size < GB) {
            double f = (double) size / MB;
            return String.format(Locale.getDefault(), "%.2fM", f);
        } else {
            double f = (double) size / GB;
            return String.format(Locale.getDefault(), "%.2fG", f);
        }
    }

}
