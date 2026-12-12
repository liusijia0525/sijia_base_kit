package com.sijia.flutter.sijia_base_kit_example;

import android.os.Bundle;

import androidx.annotation.Nullable;

import com.sijia.flutter.sijia_base_kit_example.flutter.FlutterPluginSetup;
import com.sijia.flutter.sijia_base_kit_example.utils.NetworkUtils;

import io.flutter.embedding.android.FlutterActivity;

public class MainActivity extends FlutterActivity {

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        FlutterPluginSetup.init(getApplication());
        // 网络监听初始化
        NetworkUtils.registerNetworkCallback(this.getApplication());
    }
}
