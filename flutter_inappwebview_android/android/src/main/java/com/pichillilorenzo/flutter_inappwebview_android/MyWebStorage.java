// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android;

import android.webkit.ValueCallback;
import android.webkit.WebStorage;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.WebStorageManagerApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

public class MyWebStorage implements Disposable, WebStorageManagerApi.WebStorageManagerHostApi {
  protected static final String LOG_TAG = "MyWebStorage";

  @Nullable
  public static WebStorage webStorageManager;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public MyWebStorage(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    WebStorageManagerApi.WebStorageManagerHostApi.setUp(plugin.messenger, this);
  }

  public static void init() {
    if (webStorageManager == null) {
      webStorageManager = WebStorage.getInstance();
    }
  }

  @Override
  public void getOrigins(@NonNull final WebStorageManagerApi.Result<List<WebStorageManagerApi.WebStorageOriginData>> result) {
    try {
      init();
      if (webStorageManager == null) {
        result.success(new ArrayList<>());
        return;
      }
      webStorageManager.getOrigins(new ValueCallback<Map>() {
        @Override
        public void onReceiveValue(Map value) {
          try {
            List<WebStorageManagerApi.WebStorageOriginData> origins = new ArrayList<>();
            for (Object key : value.keySet()) {
              WebStorage.Origin originObj = (WebStorage.Origin) value.get(key);

              origins.add(new WebStorageManagerApi.WebStorageOriginData.Builder()
                      .setOrigin(originObj.getOrigin())
                      .setQuota(originObj.getQuota())
                      .setUsage(originObj.getUsage())
                      .build());
            }
            result.success(origins);
          } catch (RuntimeException e) {
            result.error(new WebStorageManagerApi.FlutterError("error", e.getMessage(), null));
          }
        }
      });
    } catch (RuntimeException e) {
      result.error(new WebStorageManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void deleteAllData() {
    try {
      init();
      if (webStorageManager != null) {
        webStorageManager.deleteAllData();
      }
    } catch (RuntimeException e) {
      throw new WebStorageManagerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void deleteOrigin(@NonNull String origin) {
    try {
      init();
      if (webStorageManager != null) {
        webStorageManager.deleteOrigin(origin);
      }
    } catch (RuntimeException e) {
      throw new WebStorageManagerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void getQuotaForOrigin(@NonNull String origin,
                                @NonNull final WebStorageManagerApi.NullableResult<Long> result) {
    try {
      init();
      if (webStorageManager == null) {
        result.success(0L);
        return;
      }
      webStorageManager.getQuotaForOrigin(origin, new ValueCallback<Long>() {
        @Override
        public void onReceiveValue(Long value) {
          result.success(value);
        }
      });
    } catch (RuntimeException e) {
      result.error(new WebStorageManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void getUsageForOrigin(@NonNull String origin,
                                @NonNull final WebStorageManagerApi.NullableResult<Long> result) {
    try {
      init();
      if (webStorageManager == null) {
        result.success(0L);
        return;
      }
      webStorageManager.getUsageForOrigin(origin, new ValueCallback<Long>() {
        @Override
        public void onReceiveValue(Long value) {
          result.success(value);
        }
      });
    } catch (RuntimeException e) {
      result.error(new WebStorageManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void dispose() {
    if (plugin != null) {
      WebStorageManagerApi.WebStorageManagerHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
