package com.sijia.flutter.sijia_base_kit.plugin.network.bridge;

import com.sijia.flutter.sijia_base_kit.utils.SJJsonToMap;

import org.json.JSONObject;

import java.util.HashMap;
import java.util.Map;

/**
 * Response DO
 */
public class SJNetworkResponse {
    public String error;
    public Map<?, ?> data;

    /**
     * Error
     */
    public static SJNetworkResponse error(String error) {
        SJNetworkResponse responseDO = new SJNetworkResponse();
        responseDO.error = error;
        return responseDO;
    }

    /**
     * Data
     */
    public static SJNetworkResponse data(Map<?, ?> data) {
        SJNetworkResponse responseDO = new SJNetworkResponse();
        responseDO.data = data;
        return responseDO;
    }

    public static SJNetworkResponse data(String json) {
        SJNetworkResponse responseDO = new SJNetworkResponse();
        try {
            // Gson gson = new Gson();
            // Map map = gson.fromJson(json, HashMap.class);
            responseDO.data = SJJsonToMap.jsonToMap(new JSONObject(json));
        } catch (Exception e) {
            responseDO.error = "Parse json failed";
        }
        return responseDO;
    }

    /**
     * to Map
     */
    public Map<String, Object> toMap() {
        HashMap<String, Object> map = new HashMap<>();
        if (error != null && !error.isEmpty()) {
            map.put("error", error);
        }
        if (data != null && !data.isEmpty()) {
            map.put("data", data);
        }
        return map;
    }
}
