// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.in_app_browser;

import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.InAppBrowserApi;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PigeonValues;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.InAppBrowserMenuItem;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

/**
 * Typed Pigeon channel of an {@link InAppBrowserActivity}: it handles the browser commands
 * (the embedded WebView keeps its own channel delegate) and sends the browser events.
 * Both sides use the browser id as the channel suffix.
 */
public class InAppBrowserChannelDelegate implements Disposable, InAppBrowserApi.InAppBrowserHostApi {
  protected static final String LOG_TAG = "InAppBrowserChannel";

  @Nullable
  private InAppBrowserActivity activity;
  @Nullable
  private BinaryMessenger messenger;
  @NonNull
  private final String id;
  @Nullable
  private InAppBrowserApi.InAppBrowserFlutterApi flutterApi;

  public InAppBrowserChannelDelegate(@NonNull InAppBrowserActivity activity, @NonNull BinaryMessenger messenger,
                                     @NonNull String id) {
    this.activity = activity;
    this.messenger = messenger;
    this.id = id;
    this.flutterApi = new InAppBrowserApi.InAppBrowserFlutterApi(messenger, id);
    InAppBrowserApi.InAppBrowserHostApi.setUp(messenger, id, this);
  }

  @Override
  public void show() {
    try {
      if (activity != null) {
        activity.show();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void hide() {
    try {
      if (activity != null) {
        activity.hide();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isHidden() {
    try {
      return activity != null && activity.isHidden;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void close() {
    try {
      if (activity != null) {
        activity.close();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setSettings(@NonNull Map<String, Object> settings) {
    try {
      if (activity != null && activity.webView != null) {
        InAppBrowserSettings inAppBrowserSettings = new InAppBrowserSettings();
        HashMap<String, Object> inAppBrowserSettingsMap = PigeonValues.restoreMap(settings);
        inAppBrowserSettings.parse(inAppBrowserSettingsMap);
        activity.setSettings(inAppBrowserSettings, inAppBrowserSettingsMap);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Map<String, Object> getSettings() {
    try {
      return activity != null && activity.webView != null ? activity.getCustomSettingsMap() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void onBrowserCreated() {
    if (flutterApi == null) return;
    flutterApi.onBrowserCreated(new InAppBrowserApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onBrowserCreated failed", error);
      }
    });
  }

  public void onMenuItemClicked(InAppBrowserMenuItem menuItem) {
    if (flutterApi == null) return;
    flutterApi.onMenuItemClicked((long) menuItem.getId(), new InAppBrowserApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onMenuItemClicked failed", error);
      }
    });
  }

  public void onExit() {
    if (flutterApi == null) return;
    flutterApi.onExit(new InAppBrowserApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onExit failed", error);
      }
    });
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      InAppBrowserApi.InAppBrowserHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    activity = null;
  }

  @NonNull
  private static InAppBrowserApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof InAppBrowserApi.FlutterError) {
      return (InAppBrowserApi.FlutterError) e;
    }
    return new InAppBrowserApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
