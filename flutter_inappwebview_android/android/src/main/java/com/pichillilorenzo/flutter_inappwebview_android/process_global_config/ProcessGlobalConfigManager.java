// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.process_global_config;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.ProcessGlobalConfig;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.ProcessGlobalConfigApi;

import java.util.Map;

public class ProcessGlobalConfigManager implements ProcessGlobalConfigApi.ProcessGlobalConfigHostApi {
  protected static final String LOG_TAG = "ProcessGlobalConfigM";

  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public ProcessGlobalConfigManager(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    ProcessGlobalConfigApi.ProcessGlobalConfigHostApi.setUp(plugin.messenger, this);
  }

  @Override
  public void apply(@NonNull Map<String, Object> settings,
                    @NonNull ProcessGlobalConfigApi.Result<Boolean> result) {
    try {
      if (plugin != null && plugin.activity != null) {
        ProcessGlobalConfigSettings processGlobalConfigSettings = (new ProcessGlobalConfigSettings())
                .parse(settings);
        try {
          ProcessGlobalConfig.apply(processGlobalConfigSettings.toProcessGlobalConfig(plugin.activity));
          result.success(true);
        } catch (Exception e) {
          result.error(new ProcessGlobalConfigApi.FlutterError(LOG_TAG, "", e.toString()));
        }
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(new ProcessGlobalConfigApi.FlutterError("error", e.getMessage(), null));
    }
  }

  public void dispose() {
    if (plugin != null) {
      ProcessGlobalConfigApi.ProcessGlobalConfigHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
