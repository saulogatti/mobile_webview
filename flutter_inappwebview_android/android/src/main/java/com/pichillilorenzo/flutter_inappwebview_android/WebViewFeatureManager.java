// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.WebViewFeatureApi;

public class WebViewFeatureManager implements WebViewFeatureApi.WebViewFeatureHostApi {
  protected static final String LOG_TAG = "WebViewFeatureManager";

  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public WebViewFeatureManager(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    WebViewFeatureApi.WebViewFeatureHostApi.setUp(plugin.messenger, this);
  }

  @Override
  public void isFeatureSupported(@Nullable String feature,
                                 @NonNull WebViewFeatureApi.Result<Boolean> result) {
    try {
      result.success(WebViewFeature.isFeatureSupported(feature));
    } catch (RuntimeException e) {
      result.error(new WebViewFeatureApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void isStartupFeatureSupported(@Nullable String startupFeature,
                                        @NonNull WebViewFeatureApi.Result<Boolean> result) {
    try {
      if (plugin != null && plugin.activity != null) {
        result.success(WebViewFeature.isStartupFeatureSupported(plugin.activity, startupFeature));
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(new WebViewFeatureApi.FlutterError("error", e.getMessage(), null));
    }
  }

  public void dispose() {
    if (plugin != null) {
      WebViewFeatureApi.WebViewFeatureHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
