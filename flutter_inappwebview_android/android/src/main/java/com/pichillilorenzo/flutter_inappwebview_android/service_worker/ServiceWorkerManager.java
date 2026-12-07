// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.service_worker;

import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.RequiresApi;
import androidx.webkit.ServiceWorkerClientCompat;
import androidx.webkit.ServiceWorkerControllerCompat;
import androidx.webkit.ServiceWorkerWebSettingsCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.ServiceWorkerControllerApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebResourceRequestExt;

import java.io.ByteArrayInputStream;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.atomic.AtomicReference;

@RequiresApi(api = Build.VERSION_CODES.N)
public class ServiceWorkerManager implements Disposable, ServiceWorkerControllerApi.ServiceWorkerControllerHostApi {
  protected static final String LOG_TAG = "ServiceWorkerManager";

  @Nullable
  public ServiceWorkerControllerApi.ServiceWorkerControllerFlutterApi flutterApi;
  @Nullable
  public static ServiceWorkerControllerCompat serviceWorkerController;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public ServiceWorkerManager(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    this.flutterApi = new ServiceWorkerControllerApi.ServiceWorkerControllerFlutterApi(plugin.messenger);
    ServiceWorkerControllerApi.ServiceWorkerControllerHostApi.setUp(plugin.messenger, this);
  }

  public static void init() {
    if (serviceWorkerController == null &&
            WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_BASIC_USAGE)) {
      serviceWorkerController = ServiceWorkerControllerCompat.getInstance();
    }
  }

  @Nullable
  private static ServiceWorkerWebSettingsCompat webSettings() {
    init();
    ServiceWorkerControllerCompat controller = serviceWorkerController;
    return (controller != null) ? controller.getServiceWorkerWebSettings() : null;
  }

  @NonNull
  @Override
  public Boolean setServiceWorkerClient(@NonNull Boolean isNull) {
    try {
      init();
      setClient(isNull);
      return true;
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @NonNull
  @Override
  public Boolean getAllowContentAccess() {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_CONTENT_ACCESS)) {
        return settings.getAllowContentAccess();
      }
      return false;
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @NonNull
  @Override
  public Boolean getAllowFileAccess() {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_FILE_ACCESS)) {
        return settings.getAllowFileAccess();
      }
      return false;
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @NonNull
  @Override
  public Boolean getBlockNetworkLoads() {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_BLOCK_NETWORK_LOADS)) {
        return settings.getBlockNetworkLoads();
      }
      return false;
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Nullable
  @Override
  public Long getCacheMode() {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_CACHE_MODE)) {
        return (long) settings.getCacheMode();
      }
      return null;
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void setAllowContentAccess(@NonNull Boolean allow) {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_CONTENT_ACCESS)) {
        settings.setAllowContentAccess(allow);
      }
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void setAllowFileAccess(@NonNull Boolean allow) {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_FILE_ACCESS)) {
        settings.setAllowFileAccess(allow);
      }
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void setBlockNetworkLoads(@NonNull Boolean flag) {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_BLOCK_NETWORK_LOADS)) {
        settings.setBlockNetworkLoads(flag);
      }
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void setCacheMode(@NonNull Long mode) {
    try {
      ServiceWorkerWebSettingsCompat settings = webSettings();
      if (settings != null && WebViewFeature.isFeatureSupported(WebViewFeature.SERVICE_WORKER_CACHE_MODE)) {
        settings.setCacheMode(mode.intValue());
      }
    } catch (RuntimeException e) {
      throw new ServiceWorkerControllerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  private void setClient(boolean isNull) {
    if (serviceWorkerController != null) {
      // set ServiceWorkerClient as null makes the app crashes, so just set a dummy ServiceWorkerClientCompat.
      // https://github.com/pichillilorenzo/flutter_inappwebview/issues/1151
      serviceWorkerController.setServiceWorkerClient(isNull ? dummyServiceWorkerClientCompat() : new ServiceWorkerClientCompat() {
        @Nullable
        @Override
        public WebResourceResponse shouldInterceptRequest(@NonNull WebResourceRequest request) {
          WebResourceRequestExt requestExt = WebResourceRequestExt.fromWebResourceRequest(request);

          ServiceWorkerControllerApi.ServiceWorkerResponse response = null;
          try {
            response = waitForResponse(requestExt);
          } catch (InterruptedException e) {
            Log.e(LOG_TAG, "", e);
            return null;
          }

          if (response != null) {
            String contentType = response.getContentType();
            String contentEncoding = response.getContentEncoding();
            byte[] data = response.getData();
            java.util.Map<String, String> responseHeaders = response.getHeaders();
            Long statusCode = response.getStatusCode();
            String reasonPhrase = response.getReasonPhrase();

            ByteArrayInputStream inputStream = (data != null) ? new ByteArrayInputStream(data) : null;

            if (statusCode != null && reasonPhrase != null) {
              return new WebResourceResponse(contentType, contentEncoding, statusCode.intValue(), reasonPhrase, responseHeaders, inputStream);
            } else {
              return new WebResourceResponse(contentType, contentEncoding, inputStream);
            }
          }

          return null;
        }
      });
    }
  }

  /**
   * Asks Dart (on the main thread) and blocks the calling thread until the
   * reply arrives. A Dart error or no Dart side gives {@code null}.
   */
  @Nullable
  private ServiceWorkerControllerApi.ServiceWorkerResponse waitForResponse(@NonNull WebResourceRequestExt requestExt) throws InterruptedException {
    final ServiceWorkerControllerApi.ServiceWorkerControllerFlutterApi api = flutterApi;
    if (api == null) return null;

    final ServiceWorkerControllerApi.ServiceWorkerRequest request = new ServiceWorkerControllerApi.ServiceWorkerRequest.Builder()
            .setUrl(requestExt.getUrl())
            .setHeaders(requestExt.getHeaders())
            .setMethod(requestExt.getMethod())
            .setHasGesture(requestExt.isHasGesture())
            .setIsForMainFrame(requestExt.isForMainFrame())
            .setIsRedirect(requestExt.isRedirect())
            .build();

    final CountDownLatch latch = new CountDownLatch(1);
    final AtomicReference<ServiceWorkerControllerApi.ServiceWorkerResponse> reply = new AtomicReference<>();
    new Handler(Looper.getMainLooper()).post(new Runnable() {
      @Override
      public void run() {
        api.shouldInterceptRequest(request, new ServiceWorkerControllerApi.NullableResult<ServiceWorkerControllerApi.ServiceWorkerResponse>() {
          @Override
          public void success(@Nullable ServiceWorkerControllerApi.ServiceWorkerResponse result) {
            reply.set(result);
            latch.countDown();
          }

          @Override
          public void error(@NonNull Throwable error) {
            latch.countDown();
          }
        });
      }
    });
    latch.await();
    return reply.get();
  }

  private ServiceWorkerClientCompat dummyServiceWorkerClientCompat() {
    return DummyServiceWorkerClientCompat.INSTANCE;
  }

  @Override
  public void dispose() {
    if (plugin != null) {
      ServiceWorkerControllerApi.ServiceWorkerControllerHostApi.setUp(plugin.messenger, null);
    }
    flutterApi = null;
    plugin = null;
  }

  private static final class DummyServiceWorkerClientCompat extends ServiceWorkerClientCompat {
    static final ServiceWorkerClientCompat INSTANCE = new DummyServiceWorkerClientCompat();

    @Nullable
    @Override
    public WebResourceResponse shouldInterceptRequest(@NonNull WebResourceRequest request) {
      return null;
    }
  }
}
