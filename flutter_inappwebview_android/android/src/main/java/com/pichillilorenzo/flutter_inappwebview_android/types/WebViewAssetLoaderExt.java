// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.types;

import android.content.Context;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.webkit.WebResourceResponse;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebViewAssetLoader;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.WebViewAssetLoaderApi;

import java.io.ByteArrayInputStream;
import java.io.File;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.atomic.AtomicReference;

public class WebViewAssetLoaderExt implements Disposable {
  @Nullable
  public WebViewAssetLoader loader;
  @NonNull
  public List<PathHandlerExt> customPathHandlers;

  public WebViewAssetLoaderExt(@Nullable WebViewAssetLoader loader, @NonNull List<PathHandlerExt> customPathHandlers) {
    this.loader = loader;
    this.customPathHandlers = customPathHandlers;
  }

  @Nullable
  public static WebViewAssetLoaderExt fromMap(@Nullable Map<String, Object> map, @NonNull InAppWebViewFlutterPlugin plugin, @NonNull Context context) {
    if (map == null) {
      return null;
    }
    WebViewAssetLoader.Builder builder = new WebViewAssetLoader.Builder();
    String domain = (String) map.get("domain");
    Boolean httpAllowed = (Boolean) map.get("httpAllowed");
    List<Map<String, Object>> pathHandlers = (List<Map<String, Object>>) map.get("pathHandlers");
    List<PathHandlerExt> customPathHandlers = new ArrayList<>();
    if (domain != null && !domain.isEmpty()) {
      builder.setDomain(domain);
    }
    if (httpAllowed != null) {
      builder.setHttpAllowed(httpAllowed);
    }
    if (pathHandlers != null) {
      for (Map<String, Object> pathHandler : pathHandlers) {
        String type = (String) pathHandler.get("type");
        String path = (String) pathHandler.get("path");
        if (type == null || path == null) {
          continue;
        }
        switch (type) {
          case "AssetsPathHandler":
            WebViewAssetLoader.AssetsPathHandler assetsPathHandler =
                    new WebViewAssetLoader.AssetsPathHandler(context);
            builder.addPathHandler(path, assetsPathHandler);
            break;
          case "InternalStoragePathHandler":
            String directory = (String) pathHandler.get("directory");
            if (directory == null) {
              continue;
            }
            File dir = new File(directory);
            WebViewAssetLoader.InternalStoragePathHandler internalStoragePathHandler =
                    new WebViewAssetLoader.InternalStoragePathHandler(context, dir);
            builder.addPathHandler(path, internalStoragePathHandler);
            break;
          case "ResourcesPathHandler":
            WebViewAssetLoader.ResourcesPathHandler resourcesPathHandler = new WebViewAssetLoader.ResourcesPathHandler(context);
            builder.addPathHandler(path, resourcesPathHandler);
            break;
          default:
            String id = (String) pathHandler.get("id");
            if (id == null) {
              continue;
            }
            PathHandlerExt customPathHandler = new PathHandlerExt(id, plugin);
            builder.addPathHandler(path, customPathHandler);
            customPathHandlers.add(customPathHandler);
            break;
        }
      }
    }
    return new WebViewAssetLoaderExt(builder.build(), customPathHandlers);
  }

  @Override
  public void dispose() {
    for (PathHandlerExt pathHandler : customPathHandlers) {
      pathHandler.dispose();
    }
    customPathHandlers.clear();
  }

  public static class PathHandlerExt implements WebViewAssetLoader.PathHandler, Disposable {

    protected static final String LOG_TAG = "PathHandlerExt";

    @NonNull
    public String id;
    @Nullable
    public WebViewAssetLoaderApi.CustomPathHandlerFlutterApi flutterApi;

    public PathHandlerExt(@NonNull String id, @NonNull InAppWebViewFlutterPlugin plugin) {
      this.id = id;
      this.flutterApi = new WebViewAssetLoaderApi.CustomPathHandlerFlutterApi(plugin.messenger, id);
    }

    @Nullable
    @Override
    public WebResourceResponse handle(@NonNull String path) {
      WebViewAssetLoaderApi.CustomPathHandlerResponse response = null;

      try {
        response = waitForResponse(path);
      } catch (InterruptedException e) {
        Log.e(LOG_TAG, "", e);
        return null;
      }

      if (response != null) {
        String contentType = response.getContentType();
        String contentEncoding = response.getContentEncoding();
        byte[] data = response.getData();
        Map<String, String> responseHeaders = response.getHeaders();
        Long statusCode = response.getStatusCode();
        String reasonPhrase = response.getReasonPhrase();

        ByteArrayInputStream inputStream = (data != null) ? new ByteArrayInputStream(data) : null;

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP && statusCode != null && reasonPhrase != null) {
          return new WebResourceResponse(contentType, contentEncoding, statusCode.intValue(), reasonPhrase, responseHeaders, inputStream);
        } else {
          return new WebResourceResponse(contentType, contentEncoding, inputStream);
        }
      }
      return null;
    }

    /**
     * Asks Dart (on the main thread) and blocks the calling thread until the
     * reply arrives. A Dart error or no Dart side gives {@code null}.
     */
    @Nullable
    private WebViewAssetLoaderApi.CustomPathHandlerResponse waitForResponse(@NonNull final String path) throws InterruptedException {
      final WebViewAssetLoaderApi.CustomPathHandlerFlutterApi api = flutterApi;
      if (api == null) return null;

      final CountDownLatch latch = new CountDownLatch(1);
      final AtomicReference<WebViewAssetLoaderApi.CustomPathHandlerResponse> reply = new AtomicReference<>();
      new Handler(Looper.getMainLooper()).post(new Runnable() {
        @Override
        public void run() {
          api.handle(path, new WebViewAssetLoaderApi.NullableResult<WebViewAssetLoaderApi.CustomPathHandlerResponse>() {
            @Override
            public void success(@Nullable WebViewAssetLoaderApi.CustomPathHandlerResponse result) {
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

    @Override
    public void dispose() {
      flutterApi = null;
    }
  }
}
