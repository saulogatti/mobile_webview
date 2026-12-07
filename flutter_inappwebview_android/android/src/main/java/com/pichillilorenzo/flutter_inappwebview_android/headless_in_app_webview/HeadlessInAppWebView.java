// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.headless_in_app_webview;

import android.app.Activity;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.Util;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.HeadlessInAppWebViewApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.Size2D;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.FlutterWebView;

import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

public class HeadlessInAppWebView implements Disposable, HeadlessInAppWebViewApi.HeadlessInAppWebViewHostApi {
  protected static final String LOG_TAG = "HeadlessInAppWebView";

  @NonNull
  public final String id;
  @Nullable
  private BinaryMessenger messenger;
  @Nullable
  private HeadlessInAppWebViewApi.HeadlessInAppWebViewFlutterApi flutterApi;
  @Nullable
  public FlutterWebView flutterWebView;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public HeadlessInAppWebView(@NonNull final InAppWebViewFlutterPlugin plugin, @NonNull String id, @NonNull FlutterWebView flutterWebView) {
    this.id = id;
    this.plugin = plugin;
    this.flutterWebView = flutterWebView;
    this.messenger = plugin.messenger;
    this.flutterApi = new HeadlessInAppWebViewApi.HeadlessInAppWebViewFlutterApi(plugin.messenger, id);
    HeadlessInAppWebViewApi.HeadlessInAppWebViewHostApi.setUp(plugin.messenger, id, this);
  }

  public void onWebViewCreated() {
    if (flutterApi == null) return;
    flutterApi.onWebViewCreated(new HeadlessInAppWebViewApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onWebViewCreated failed", error);
      }
    });
  }

  @Override
  public void setSize(@NonNull HeadlessInAppWebViewApi.AndroidHeadlessSize size) {
    try {
      setSize(new Size2D(size.getWidth(), size.getHeight()));
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public HeadlessInAppWebViewApi.AndroidHeadlessSize getSize() {
    try {
      Size2D size = getSize2D();
      if (size == null) {
        return null;
      }
      return new HeadlessInAppWebViewApi.AndroidHeadlessSize.Builder()
              .setWidth(size.getWidth())
              .setHeight(size.getHeight())
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void prepare(Map<String, Object> params) {
    if (flutterWebView != null) {
      View view = flutterWebView.getView();
      if (view != null) {
        final Map<String, Object> initialSize = (Map<String, Object>) params.get("initialSize");
        Size2D size = Size2D.fromMap(initialSize);
        if (size == null) {
          size = new Size2D(-1, -1);
        }
        setSize(size);
        view.setVisibility(View.INVISIBLE);
      }
    }
    if (plugin != null && plugin.activity != null) {
      // Add the headless WebView to the view hierarchy.
      // This way is also possible to take screenshots.
      ViewGroup contentView = (ViewGroup) plugin.activity.findViewById(android.R.id.content);
      if (contentView != null) {
        ViewGroup mainView = (ViewGroup) (contentView).getChildAt(0);
        if (mainView != null && flutterWebView != null) {
          View view = flutterWebView.getView();
          if (view != null) {
            mainView.addView(view, 0);
          }
        } 
      }
    }
  }
  
  public void setSize(@NonNull Size2D size) {
    if (flutterWebView != null && flutterWebView.webView != null) {
      View view = flutterWebView.getView();
      if (view != null) {
        float scale = Util.getPixelDensity(view.getContext());
        Size2D fullscreenSize = Util.getFullscreenSize(view.getContext());
        int width = (int) (size.getWidth() == -1 ? fullscreenSize.getWidth() : (size.getWidth() * scale));
        int height = (int) (size.getWidth() == -1 ? fullscreenSize.getHeight() : (size.getHeight() * scale));
        view.setLayoutParams(new FrameLayout.LayoutParams(width, height));
      }
    }
  }

  @Nullable
  public Size2D getSize2D() {
    if (flutterWebView != null && flutterWebView.webView != null) {
      View view = flutterWebView.getView();
      if (view != null) {
        float scale = Util.getPixelDensity(view.getContext());
        Size2D fullscreenSize = Util.getFullscreenSize(view.getContext());
        ViewGroup.LayoutParams layoutParams = view.getLayoutParams();
        return new Size2D(
                fullscreenSize.getWidth() == layoutParams.width ? layoutParams.width : (layoutParams.width / scale),
                fullscreenSize.getHeight() == layoutParams.height ? layoutParams.height : (layoutParams.height / scale)
        );
      }
    }
    return null;
  }

  @Nullable
  public FlutterWebView disposeAndGetFlutterWebView() {
    FlutterWebView newFlutterWebView = flutterWebView;
    if (flutterWebView != null) {
      View view = flutterWebView.getView();
      if (view != null) {
        // restore WebView layout params and visibility
        view.setLayoutParams(new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        view.setVisibility(View.VISIBLE);
        // remove from parent
        ViewGroup parent = (ViewGroup) view.getParent();
        if (parent != null) {
          parent.removeView(view);
        }
      }
      // set to null to avoid to be disposed before calling "dispose()"
      flutterWebView = null;
      dispose();
    }
    return newFlutterWebView;
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      HeadlessInAppWebViewApi.HeadlessInAppWebViewHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    if (plugin != null) {
      HeadlessInAppWebViewManager headlessInAppWebViewManager = plugin.headlessInAppWebViewManager;
      if (headlessInAppWebViewManager != null && headlessInAppWebViewManager.webViews.containsKey(id)) {
        headlessInAppWebViewManager.webViews.put(id, null);
      }
      Activity activity =  plugin.activity;
      if (activity != null) {
        ViewGroup contentView = plugin.activity.findViewById(android.R.id.content);
        if (contentView != null) {
          ViewGroup mainView = (ViewGroup) (contentView).getChildAt(0);
          if (mainView != null && flutterWebView != null) {
            View view = flutterWebView.getView();
            if (view != null) {
              mainView.removeView(flutterWebView.getView());
            }
          }
        }
      }
    }
    if (flutterWebView != null) {
      flutterWebView.dispose();
    }
    flutterWebView = null;
    plugin = null;
  }

  @NonNull
  private static HeadlessInAppWebViewApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof HeadlessInAppWebViewApi.FlutterError) {
      return (HeadlessInAppWebViewApi.FlutterError) e;
    }
    return new HeadlessInAppWebViewApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
