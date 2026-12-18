package com.sijia.flutter.sijia_base_kit.plugin.file_path;

import android.content.Context;
import android.content.pm.PackageManager;
import android.content.res.AssetFileDescriptor;
import android.util.Log;

import java.io.File;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

import io.flutter.FlutterInjector;
import io.flutter.embedding.engine.loader.FlutterLoader;

/**
 * 查找 Flutter 资源在本地的路径。资源位于 APK 内时复制到缓存目录后再返回绝对路径。
 */
public class SJFlutterAssetPath {
    private static final String TAG = "AndroidAssetPath";
    private static final String ASSET_CACHE_DIR = "sijia/asset_lookup";
    private static final long ASSET_MISSING = -2;

    private final Context context;

    public SJFlutterAssetPath(Context context) {
        this.context = context;
    }

    /**
     * 资源不存在时返回空字符串。
     */
    public String lookupPathForAsset(String flutterAssetPath, String packageName) {
        if (flutterAssetPath == null || flutterAssetPath.isEmpty() || context == null) {
            return "";
        }
        final String key = assetLookupKey(flutterAssetPath, packageName);
        if (key.isEmpty() || !isSafeRelativePath(key)) {
            return "";
        }

        final long assetLength = assetLength(key);
        if (assetLength == ASSET_MISSING) {
            return "";
        }
        final File target = assetCacheFile(key);
        if (target == null) {
            return "";
        }
        if (target.isFile() && (assetLength < 0 || target.length() == assetLength)) {
            return target.getAbsolutePath();
        }
        if (!copyAsset(key, target)) {
            return "";
        }
        if (assetLength >= 0 && target.length() != assetLength) {
            target.delete();
            return "";
        }
        return target.getAbsolutePath();
    }

    private String assetLookupKey(String flutterAssetPath, String packageName) {
        final FlutterLoader loader = FlutterInjector.instance().flutterLoader();
        if (packageName != null && !packageName.isEmpty()) {
            return loader.getLookupKeyForAsset(flutterAssetPath, packageName);
        }
        return loader.getLookupKeyForAsset(flutterAssetPath);
    }

    /**
     * @return 资源字节数。压缩资源无法取得长度时返回 -1，资源不存在时返回 {@link #ASSET_MISSING}。
     */
    private long assetLength(String key) {
        try (AssetFileDescriptor descriptor = context.getAssets().openFd(key)) {
            return descriptor.getLength();
        } catch (IOException exception) {
            if (isCompressedAsset(exception)) {
                return AssetFileDescriptor.UNKNOWN_LENGTH;
            }
            if (!(exception instanceof FileNotFoundException)) {
                Log.w(TAG, "lookupPathForAsset open failed, key=" + key, exception);
            }
            return ASSET_MISSING;
        }
    }

    private boolean isCompressedAsset(IOException exception) {
        final String message = exception.getMessage();
        return message != null && message.contains("compressed");
    }

    private boolean isSafeRelativePath(String key) {
        if (key.startsWith("/") || key.indexOf('\\') >= 0) {
            return false;
        }
        final String[] segments = key.split("/");
        for (String segment : segments) {
            if (segment.isEmpty() || ".".equals(segment) || "..".equals(segment)) {
                return false;
            }
        }
        return true;
    }

    private File assetCacheFile(String key) {
        final long updatedAt;
        try {
            updatedAt = context.getPackageManager().getPackageInfo(context.getPackageName(), 0).lastUpdateTime;
        } catch (PackageManager.NameNotFoundException exception) {
            return null;
        }
        final File root = new File(context.getCacheDir(), ASSET_CACHE_DIR + "/" + updatedAt);
        final File target = new File(root, key);
        try {
            final String rootPath = root.getCanonicalPath();
            final String targetPath = target.getCanonicalPath();
            if (!targetPath.startsWith(rootPath + File.separator)) {
                return null;
            }
            return target;
        } catch (IOException exception) {
            return null;
        }
    }

    private boolean copyAsset(String key, File target) {
        final File parent = target.getParentFile();
        if (parent != null && !parent.exists() && !parent.mkdirs()) {
            return false;
        }
        final File temp = new File(target.getAbsolutePath() + ".tmp");
        try (InputStream input = context.getAssets().open(key);
             OutputStream output = new FileOutputStream(temp)) {
            final byte[] buffer = new byte[8192];
            int count;
            while ((count = input.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
        } catch (IOException exception) {
            temp.delete();
            Log.w(TAG, "lookupPathForAsset copy failed, key=" + key, exception);
            return false;
        }
        if (target.exists() && !target.delete()) {
            temp.delete();
            return false;
        }
        if (!temp.renameTo(target)) {
            temp.delete();
            return false;
        }
        return true;
    }
}
