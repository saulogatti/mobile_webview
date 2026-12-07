// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.pull_to_refresh;

import android.content.Context;
import android.graphics.Color;
import android.util.AttributeSet;
import android.view.View;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;

public class PullToRefreshLayout extends SwipeRefreshLayout implements Disposable {
  static final String LOG_TAG = "PullToRefreshLayout";

  @Nullable
  public PullToRefreshController controller;
  public PullToRefreshSettings settings = new PullToRefreshSettings();

  public PullToRefreshLayout(@NonNull Context context, @NonNull InAppWebViewFlutterPlugin plugin,
                             @NonNull Object id, @NonNull PullToRefreshSettings settings) {
    super(context);
    this.settings = settings;
    this.controller = new PullToRefreshController(this, plugin, id);
  }

  public PullToRefreshLayout(@NonNull Context context) {
    super(context);
  }

  public PullToRefreshLayout(@NonNull Context context, @Nullable AttributeSet attrs) {
    super(context, attrs);
  }

  public void prepare() {
    setFocusable(true);

    final PullToRefreshLayout self = this;

    setEnabled(settings.enabled);
    setOnChildScrollUpCallback(new OnChildScrollUpCallback() {
      @Override
      public boolean canChildScrollUp(@NonNull SwipeRefreshLayout parent, @Nullable View child) {
        if (child instanceof InAppWebView) {
          InAppWebView inAppWebView = (InAppWebView) child;
          return (inAppWebView.canScrollVertically() && inAppWebView.getScrollY() > 0) ||
                 (!inAppWebView.canScrollVertically() && inAppWebView.getScrollY() == 0);
        }
        return true;
      }
    });
    setOnRefreshListener(new SwipeRefreshLayout.OnRefreshListener() {
      @Override
      public void onRefresh() {
        if (controller == null) {
          self.setRefreshing(false);
          return;
        }
        controller.onRefresh();
      }
    });
    if (settings.color != null)
      setColorSchemeColors(Color.parseColor(settings.color));
    if (settings.backgroundColor != null)
      setProgressBackgroundColorSchemeColor(Color.parseColor(settings.backgroundColor));
    if (settings.distanceToTriggerSync != null)
      setDistanceToTriggerSync(settings.distanceToTriggerSync);
    if (settings.slingshotDistance != null)
      setSlingshotDistance(settings.slingshotDistance);
    if (settings.size != null)
      setSize(settings.size);
  }

  public void dispose() {
    if (controller != null) {
      controller.dispose();
      controller = null;
    }
    removeAllViews();
  }
}
