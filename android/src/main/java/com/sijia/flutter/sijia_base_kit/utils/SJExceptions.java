package com.sijia.flutter.sijia_base_kit.utils;

import androidx.annotation.Nullable;

public final class SJExceptions {
    @Nullable
    public static RuntimeException step(@Nullable RuntimeException failure, Runnable action) {
        try {
            action.run();
        } catch (RuntimeException error) {
            if (failure == null) {
                return error;
            }
            if (failure != error) {
                failure.addSuppressed(error);
            }
        }
        return failure;
    }
}
