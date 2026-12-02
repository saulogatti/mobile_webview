package com.pichillilorenzo.flutter_inappwebview_android.pull_to_refresh;

import android.graphics.Color;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PullToRefreshApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;

import io.flutter.plugin.common.BinaryMessenger;

public class PullToRefreshController implements Disposable, PullToRefreshApi.PullToRefreshHostApi {
  static final String LOG_TAG = "PullToRefreshController";

  @Nullable
  private PullToRefreshLayout pullToRefreshView;
  @NonNull
  private final String id;
  @Nullable
  private BinaryMessenger messenger;
  @Nullable
  private PullToRefreshApi.PullToRefreshFlutterApi flutterApi;

  public PullToRefreshController(@NonNull PullToRefreshLayout pullToRefreshView,
                                 @NonNull InAppWebViewFlutterPlugin plugin, @NonNull Object id) {
    this.pullToRefreshView = pullToRefreshView;
    this.id = String.valueOf(id);
    this.messenger = plugin.messenger;
    this.flutterApi = new PullToRefreshApi.PullToRefreshFlutterApi(plugin.messenger, this.id);
    PullToRefreshApi.PullToRefreshHostApi.setUp(plugin.messenger, this.id, this);
  }

  @Override
  public void setEnabled(@NonNull Boolean enabled) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.settings.enabled = enabled; // used by InAppWebView.onOverScrolled
        pullToRefreshView.setEnabled(enabled);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isEnabled() {
    try {
      return pullToRefreshView != null && pullToRefreshView.isEnabled();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setRefreshing(@NonNull Boolean refreshing) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setRefreshing(refreshing);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isRefreshing() {
    try {
      return pullToRefreshView != null && pullToRefreshView.isRefreshing();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setColor(@NonNull String color) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setColorSchemeColors(Color.parseColor(color));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setBackgroundColor(@NonNull String color) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setProgressBackgroundColorSchemeColor(Color.parseColor(color));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setDistanceToTriggerSync(@NonNull Long distanceToTriggerSync) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setDistanceToTriggerSync(distanceToTriggerSync.intValue());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setSlingshotDistance(@NonNull Long slingshotDistance) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setSlingshotDistance(slingshotDistance.intValue());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Long getDefaultSlingshotDistance() {
    return Long.valueOf(SwipeRefreshLayout.DEFAULT_SLINGSHOT_DISTANCE);
  }

  @Override
  public void setSize(@NonNull Long size) {
    try {
      if (pullToRefreshView != null) {
        pullToRefreshView.setSize(size.intValue());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void onRefresh() {
    if (flutterApi == null) return;
    flutterApi.onRefresh(new PullToRefreshApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onRefresh failed", error);
      }
    });
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      PullToRefreshApi.PullToRefreshHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    pullToRefreshView = null;
  }

  @NonNull
  private static PullToRefreshApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof PullToRefreshApi.FlutterError) {
      return (PullToRefreshApi.FlutterError) e;
    }
    return new PullToRefreshApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
