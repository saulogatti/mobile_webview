// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.chrome_custom_tabs;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.browser.customtabs.CustomTabsService;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.ChromeSafariBrowserApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.AndroidResource;
import com.pichillilorenzo.flutter_inappwebview_android.types.CustomTabsSecondaryToolbar;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

/**
 * Typed Pigeon channel of a {@link ChromeCustomTabsActivity}: it handles the browser commands and
 * sends the browser events. Both sides use the browser id as the channel suffix.
 */
public class ChromeCustomTabsChannelDelegate implements Disposable, ChromeSafariBrowserApi.ChromeSafariBrowserHostApi {
  protected static final String LOG_TAG = "ChromeCustomTabsChannel";

  @Nullable
  private ChromeCustomTabsActivity chromeCustomTabsActivity;
  @Nullable
  private BinaryMessenger messenger;
  @NonNull
  private final String id;
  @Nullable
  private ChromeSafariBrowserApi.ChromeSafariBrowserFlutterApi flutterApi;

  public ChromeCustomTabsChannelDelegate(@NonNull ChromeCustomTabsActivity chromeCustomTabsActivity,
                                         @NonNull BinaryMessenger messenger, @NonNull String id) {
    this.chromeCustomTabsActivity = chromeCustomTabsActivity;
    this.messenger = messenger;
    this.id = id;
    this.flutterApi = new ChromeSafariBrowserApi.ChromeSafariBrowserFlutterApi(messenger, id);
    ChromeSafariBrowserApi.ChromeSafariBrowserHostApi.setUp(messenger, id, this);
  }

  @NonNull
  @Override
  public Boolean launchUrl(@NonNull String url, @Nullable Map<String, String> headers, @Nullable String referrer,
                           @Nullable List<String> otherLikelyURLs) {
    try {
      if (chromeCustomTabsActivity != null) {
        chromeCustomTabsActivity.launchUrl(url, headers, referrer, otherLikelyURLs);
        return true;
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean mayLaunchUrl(@Nullable String url, @Nullable List<String> otherLikelyURLs) {
    try {
      if (chromeCustomTabsActivity != null) {
        return chromeCustomTabsActivity.mayLaunchUrl(url, otherLikelyURLs);
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean updateActionButton(@NonNull byte[] icon, @NonNull String description) {
    try {
      if (chromeCustomTabsActivity != null) {
        chromeCustomTabsActivity.updateActionButton(icon, description);
        return true;
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean updateSecondaryToolbar(@NonNull ChromeSafariBrowserApi.AndroidChromeSecondaryToolbar secondaryToolbar) {
    try {
      if (chromeCustomTabsActivity != null) {
        List<AndroidResource> clickableIDs = new ArrayList<>();
        for (ChromeSafariBrowserApi.AndroidChromeResource clickableID : secondaryToolbar.getClickableIDs()) {
          clickableIDs.add(toAndroidResource(clickableID));
        }
        CustomTabsSecondaryToolbar toolbar = new CustomTabsSecondaryToolbar(
                toAndroidResource(secondaryToolbar.getLayout()), clickableIDs);
        chromeCustomTabsActivity.updateSecondaryToolbar(toolbar);
        return true;
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean validateRelationship(@NonNull Long relation, @NonNull String origin) {
    try {
      if (chromeCustomTabsActivity != null && chromeCustomTabsActivity.customTabsSession != null) {
        return chromeCustomTabsActivity.customTabsSession.validateRelationship(relation.intValue(), Uri.parse(origin), null);
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean requestPostMessageChannel(@NonNull String sourceOrigin, @Nullable String targetOrigin) {
    try {
      if (chromeCustomTabsActivity != null && chromeCustomTabsActivity.customTabsSession != null) {
        return chromeCustomTabsActivity.customTabsSession.requestPostMessageChannel(Uri.parse(sourceOrigin),
                targetOrigin != null ? Uri.parse(targetOrigin) : null, new Bundle());
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Long postMessage(@NonNull String message) {
    try {
      if (chromeCustomTabsActivity != null && chromeCustomTabsActivity.customTabsSession != null) {
        return (long) chromeCustomTabsActivity.customTabsSession.postMessage(message, new Bundle());
      }
      return (long) CustomTabsService.RESULT_FAILURE_MESSAGING_ERROR;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isEngagementSignalsApiAvailable() {
    if (chromeCustomTabsActivity != null && chromeCustomTabsActivity.customTabsSession != null) {
      try {
        return chromeCustomTabsActivity.customTabsSession.isEngagementSignalsApiAvailable(new Bundle());
      } catch (Throwable e) {
        return false;
      }
    }
    return false;
  }

  @NonNull
  @Override
  public Boolean close() {
    try {
      if (chromeCustomTabsActivity != null) {
        chromeCustomTabsActivity.onStop();
        chromeCustomTabsActivity.onDestroy();
        chromeCustomTabsActivity.close();

        if (chromeCustomTabsActivity.manager != null && chromeCustomTabsActivity.manager.plugin != null &&
                chromeCustomTabsActivity.manager.plugin.activity != null) {
          Activity activity = chromeCustomTabsActivity.manager.plugin.activity;
          // https://stackoverflow.com/a/41596629/4637638
          Intent myIntent = new Intent(activity, activity.getClass());
          myIntent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP);
          myIntent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
          activity.startActivity(myIntent);
        }
        chromeCustomTabsActivity.dispose();
        return true;
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void onServiceConnected() {
    if (flutterApi == null) return;
    flutterApi.onServiceConnected(voidResult("onServiceConnected"));
  }

  public void onOpened() {
    if (flutterApi == null) return;
    flutterApi.onOpened(voidResult("onOpened"));
  }

  public void onCompletedInitialLoad() {
    if (flutterApi == null) return;
    flutterApi.onCompletedInitialLoad(voidResult("onCompletedInitialLoad"));
  }

  public void onNavigationEvent(int navigationEvent) {
    if (flutterApi == null) return;
    flutterApi.onNavigationEvent((long) navigationEvent, voidResult("onNavigationEvent"));
  }

  public void onClosed() {
    if (flutterApi == null) return;
    flutterApi.onClosed(voidResult("onClosed"));
  }

  public void onItemActionPerform(int id, String url, String title) {
    if (flutterApi == null) return;
    flutterApi.onItemActionPerform((long) id, url, title, voidResult("onItemActionPerform"));
  }

  public void onSecondaryItemActionPerform(String name, String url) {
    if (flutterApi == null) return;
    flutterApi.onSecondaryItemActionPerform(name, url, voidResult("onSecondaryItemActionPerform"));
  }

  public void onRelationshipValidationResult(int relation, @NonNull Uri requestedOrigin, boolean result) {
    if (flutterApi == null) return;
    flutterApi.onRelationshipValidationResult((long) relation, requestedOrigin.toString(), result,
            voidResult("onRelationshipValidationResult"));
  }

  public void onMessageChannelReady() {
    if (flutterApi == null) return;
    flutterApi.onMessageChannelReady(voidResult("onMessageChannelReady"));
  }

  public void onPostMessage(@NonNull String message) {
    if (flutterApi == null) return;
    flutterApi.onPostMessage(message, voidResult("onPostMessage"));
  }

  public void onVerticalScrollEvent(boolean isDirectionUp) {
    if (flutterApi == null) return;
    flutterApi.onVerticalScrollEvent(isDirectionUp, voidResult("onVerticalScrollEvent"));
  }

  public void onGreatestScrollPercentageIncreased(int scrollPercentage) {
    if (flutterApi == null) return;
    flutterApi.onGreatestScrollPercentageIncreased((long) scrollPercentage,
            voidResult("onGreatestScrollPercentageIncreased"));
  }

  public void onSessionEnded(boolean didUserInteract) {
    if (flutterApi == null) return;
    flutterApi.onSessionEnded(didUserInteract, voidResult("onSessionEnded"));
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      ChromeSafariBrowserApi.ChromeSafariBrowserHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    chromeCustomTabsActivity = null;
  }

  @NonNull
  private static AndroidResource toAndroidResource(@NonNull ChromeSafariBrowserApi.AndroidChromeResource resource) {
    return new AndroidResource(resource.getName(), resource.getDefType(), resource.getDefPackage());
  }

  @NonNull
  private static ChromeSafariBrowserApi.VoidResult voidResult(@NonNull final String event) {
    return new ChromeSafariBrowserApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, event + " failed", error);
      }
    };
  }

  @NonNull
  private static ChromeSafariBrowserApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof ChromeSafariBrowserApi.FlutterError) {
      return (ChromeSafariBrowserApi.FlutterError) e;
    }
    return new ChromeSafariBrowserApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
