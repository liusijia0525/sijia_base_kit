package com.sijia.flutter.sijia_base_kit.plugin.file_storage;

/**
 * 模块配置
 */
public class SJFileStorageModuleConfig {
    public static final String WORK_DIR = "sijia";
    public static final String Temp_DIR = "sijia/cache";
    private final String mFolderName;
    private final long mFolderMaxSize;
    private final long mFileExpirationTime;

    public SJFileStorageModuleConfig(String name, long folderMaxSize, long fileExpirationTime) {
        // 目录名称
        if (name == null || name.isEmpty()) {
            this.mFolderName = Temp_DIR;
        } else {
            this.mFolderName = name;
        }

        // 目录最大存储
        if (folderMaxSize < 0) {
            this.mFolderMaxSize = 200 * 1024 * 1024; // 200M
        } else {
            this.mFolderMaxSize = folderMaxSize;
        }

        // 目录文件过期时间
        if (fileExpirationTime < 0) {
            this.mFileExpirationTime = 0; // Long.MAX_VALUE
        } else {
            this.mFileExpirationTime = fileExpirationTime;
        }
    }

    public String getFolderName() {
        return mFolderName;
    }

    public long getFolderMaxSize() {
        return mFolderMaxSize;
    }

    public long getFileExpirationTime() {
        return mFileExpirationTime;
    }
}
