// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.tracing;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.TracingConfig;
import androidx.webkit.TracingController;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.TracingControllerApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;

import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.util.Map;
import java.util.concurrent.Executors;

public class TracingControllerManager implements Disposable, TracingControllerApi.TracingControllerHostApi {
  protected static final String LOG_TAG = "TracingControllerMan";

  @Nullable
  public static TracingController tracingController;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public TracingControllerManager(final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    TracingControllerApi.TracingControllerHostApi.setUp(plugin.messenger, this);
  }

  public static void init() {
    if (tracingController == null &&
            WebViewFeature.isFeatureSupported(WebViewFeature.TRACING_CONTROLLER_BASIC_USAGE)) {
      tracingController = TracingController.getInstance();
    }
  }

  public static TracingConfig buildTracingConfig(TracingSettings settings) {
    TracingConfig.Builder builder = new TracingConfig.Builder();
    for (Object category : settings.categories) {
      if (category instanceof String) {
        builder.addCategories((String) category);
      }
      if (category instanceof Number) {
        builder.addCategories(((Number) category).intValue());
      }
    }
    if (settings.tracingMode != null) {
      builder.setTracingMode(settings.tracingMode);
    }
    return builder.build();
  }

  @NonNull
  @Override
  public Boolean isTracing() {
    try {
      init();
      TracingController controller = tracingController;
      if (controller != null) {
        return controller.isTracing();
      }
      return false;
    } catch (RuntimeException e) {
      throw new TracingControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @NonNull
  @Override
  public Boolean start(@NonNull Map<String, Object> settings) {
    try {
      init();
      TracingController controller = tracingController;
      if (controller != null && WebViewFeature.isFeatureSupported(WebViewFeature.TRACING_CONTROLLER_BASIC_USAGE)) {
        TracingSettings tracingSettings = new TracingSettings();
        tracingSettings.parse(settings);
        TracingConfig config = buildTracingConfig(tracingSettings);
        controller.start(config);
        return true;
      }
      return false;
    } catch (RuntimeException e) {
      throw new TracingControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @NonNull
  @Override
  public Boolean stop(@Nullable String filePath) {
    try {
      init();
      TracingController controller = tracingController;
      if (controller != null && WebViewFeature.isFeatureSupported(WebViewFeature.TRACING_CONTROLLER_BASIC_USAGE)) {
        try {
          return controller.stop(
                  filePath != null ? new FileOutputStream(filePath) : null,
                  Executors.newSingleThreadExecutor());
        } catch (FileNotFoundException e) {
          e.printStackTrace();
          return false;
        }
      }
      return false;
    } catch (RuntimeException e) {
      throw new TracingControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void dispose() {
    if (plugin != null) {
      TracingControllerApi.TracingControllerHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
