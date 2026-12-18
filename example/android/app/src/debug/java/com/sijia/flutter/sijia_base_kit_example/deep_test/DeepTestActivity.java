package com.sijia.flutter.sijia_base_kit_example.deep_test;

import android.os.Bundle;

import androidx.annotation.Nullable;

import com.sijia.flutter.sijia_base_kit_example.MainActivity;

import io.flutter.embedding.engine.FlutterEngine;

public final class DeepTestActivity extends MainActivity {
    private DeepTestHost host;

    @Override
    protected void onCreate(@Nullable Bundle state) {
        super.onCreate(state);
        FlutterEngine engine = getFlutterEngine();
        if (engine == null) {
            throw new IllegalStateException("Deep test requires the activity's Flutter engine");
        }
        host = new DeepTestHost(this, engine);
    }

    @Override
    protected void onResume() {
        super.onResume();
        host.onForeground();
    }

    @Override
    protected void onStop() {
        super.onStop();
        host.onBackground();
    }

    @Override
    protected void onDestroy() {
        try {
            if (host != null) {
                host.close();
            }
        } finally {
            super.onDestroy();
        }
    }
}
