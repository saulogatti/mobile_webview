// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.find_interaction;

import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.FindInteractionApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.FindSession;
import com.pichillilorenzo.flutter_inappwebview_android.webview.InAppWebViewInterface;

import io.flutter.plugin.common.BinaryMessenger;

public class FindInteractionController implements Disposable, FindInteractionApi.FindInteractionHostApi {
  static final String LOG_TAG = "FindInteractionController";

  @Nullable
  public InAppWebViewInterface webView;
  @Nullable
  public FindSession activeFindSession;
  @Nullable
  public FindInteractionSettings settings;
  @Nullable
  public String searchText;
  @NonNull
  private final String id;
  @Nullable
  private BinaryMessenger messenger;
  @Nullable
  private FindInteractionApi.FindInteractionFlutterApi flutterApi;

  public FindInteractionController(@NonNull InAppWebViewInterface webView, @NonNull InAppWebViewFlutterPlugin plugin,
                             @NonNull Object id, @Nullable FindInteractionSettings settings) {
    this.webView = webView;
    this.settings = settings;
    this.id = String.valueOf(id);
    this.messenger = plugin.messenger;
    this.flutterApi = new FindInteractionApi.FindInteractionFlutterApi(plugin.messenger, this.id);
    FindInteractionApi.FindInteractionHostApi.setUp(plugin.messenger, this.id, this);
  }

  public void prepare() {

  }

  @Override
  public void findAll(@Nullable String find) {
    try {
      if (find == null) {
        find = searchText;
      } else {
        // updated searchText
        searchText = find;
      }
      if (webView != null && find != null) {
        webView.findAllAsync(find);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void findNext(@NonNull Boolean forward) {
    try {
      if (webView != null) {
        webView.findNext(forward);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void clearMatches() {
    try {
      if (webView != null) {
        webView.clearMatches();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setSearchText(@Nullable String searchText) {
    this.searchText = searchText;
  }

  @Nullable
  @Override
  public String getSearchText() {
    return searchText;
  }

  @Nullable
  @Override
  public FindInteractionApi.AndroidFindSession getActiveFindSession() {
    try {
      if (activeFindSession == null) {
        return null;
      }
      return new FindInteractionApi.AndroidFindSession.Builder()
              .setResultCount(Long.valueOf(activeFindSession.getResultCount()))
              .setHighlightedResultIndex(Long.valueOf(activeFindSession.getHighlightedResultIndex()))
              .setSearchResultDisplayStyle(Long.valueOf(activeFindSession.getSearchResultDisplayStyle()))
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, boolean isDoneCounting) {
    if (flutterApi == null) return;

    if (isDoneCounting && webView != null) {
      activeFindSession = new FindSession(numberOfMatches, activeMatchOrdinal);
    }

    flutterApi.onFindResultReceived(Long.valueOf(activeMatchOrdinal), Long.valueOf(numberOfMatches),
            isDoneCounting, new FindInteractionApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onFindResultReceived failed", error);
      }
    });
  }

  public void dispose() {
    if (messenger != null) {
      FindInteractionApi.FindInteractionHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    webView = null;
    activeFindSession = null;
    searchText = null;
  }

  @NonNull
  private static FindInteractionApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof FindInteractionApi.FlutterError) {
      return (FindInteractionApi.FlutterError) e;
    }
    return new FindInteractionApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
