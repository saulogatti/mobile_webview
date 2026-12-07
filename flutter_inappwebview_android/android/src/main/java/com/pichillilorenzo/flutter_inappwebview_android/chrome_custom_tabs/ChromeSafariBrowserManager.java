// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.chrome_custom_tabs;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.browser.customtabs.CustomTabsClient;
import androidx.browser.customtabs.CustomTabsIntent;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.Util;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.ChromeSafariBrowserApi;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PigeonValues;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import io.flutter.plugin.common.BinaryMessenger;

public class ChromeSafariBrowserManager implements Disposable, ChromeSafariBrowserApi.ChromeSafariBrowserManagerHostApi {
  protected static final String LOG_TAG = "ChromeBrowserManager";

  @Nullable
  public InAppWebViewFlutterPlugin plugin;
  @Nullable
  private BinaryMessenger messenger;
  public String id;
  public static final Map<String, ChromeSafariBrowserManager> shared = new HashMap<>();
  public final Map<String, ChromeCustomTabsActivity> browsers = new HashMap<>();

  public ChromeSafariBrowserManager(final InAppWebViewFlutterPlugin plugin) {
    this.id = UUID.randomUUID().toString();
    this.plugin = plugin;
    this.messenger = plugin.messenger;
    shared.put(this.id, this);
    ChromeSafariBrowserApi.ChromeSafariBrowserManagerHostApi.setUp(this.messenger, this);
  }

  @NonNull
  @Override
  public Boolean open(@NonNull String id, @Nullable String url, @Nullable Map<String, String> headers,
                      @Nullable List<String> otherLikelyURLs, @Nullable String referrer,
                      @NonNull Map<String, Object> settings,
                      @Nullable ChromeSafariBrowserApi.AndroidChromeActionButton actionButton,
                      @Nullable ChromeSafariBrowserApi.AndroidChromeSecondaryToolbar secondaryToolbar,
                      @NonNull List<ChromeSafariBrowserApi.AndroidChromeMenuItem> menuItemList) {
    try {
      if (plugin != null && plugin.activity != null) {
        // The activity receives these as Serializable extras and parses them with
        // CustomTabsActionButton/CustomTabsSecondaryToolbar/CustomTabsMenuItem.fromMap, which
        // cast ids to Integer: the typed Long ids are converted here.
        List<Map<String, Object>> menuItems = new ArrayList<>(menuItemList.size());
        for (ChromeSafariBrowserApi.AndroidChromeMenuItem menuItem : menuItemList) {
          Map<String, Object> menuItemMap = new HashMap<>();
          menuItemMap.put("id", menuItem.getId().intValue());
          menuItemMap.put("label", menuItem.getLabel());
          menuItems.add(menuItemMap);
        }
        // The settings parser casts ints to Integer; Pigeon sends them as Long.
        return open(plugin.activity, id, url,
                headers != null ? new HashMap<>(headers) : null,
                referrer,
                otherLikelyURLs != null ? new ArrayList<>(otherLikelyURLs) : null,
                PigeonValues.restoreMap(settings),
                actionButton != null ? actionButtonToMap(actionButton) : null,
                secondaryToolbar != null ? secondaryToolbarToMap(secondaryToolbar) : null,
                menuItems);
      }
      return false;
    } catch (ChromeSafariBrowserApi.FlutterError e) {
      throw e;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isAvailable() {
    try {
      if (plugin != null && plugin.activity != null) {
        return CustomTabActivityHelper.isAvailable(plugin.activity);
      }
      return false;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Long getMaxToolbarItems() {
    try {
      return (long) CustomTabsIntent.getMaxToolbarItems();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public String getPackageName(@Nullable List<String> packages, @NonNull Boolean ignoreDefault) {
    try {
      if (plugin != null && plugin.activity != null) {
        return CustomTabsClient.getPackageName(plugin.activity, packages, ignoreDefault);
      }
      return null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public boolean open(Activity activity, String viewId, @Nullable String url, @Nullable HashMap<String, String> headers,
                      @Nullable String referrer, @Nullable ArrayList<String> otherLikelyURLs,
                      HashMap<String, Object> settings, @Nullable HashMap<String, Object> actionButton,
                      @Nullable HashMap<String, Object> secondaryToolbar,
                      List<Map<String, Object>> menuItemList) {

    Intent intent = null;
    Bundle extras = new Bundle();
    extras.putString("url", url);
    extras.putString("id", viewId);
    extras.putString("managerId", this.id);
    extras.putSerializable("headers", headers);
    extras.putString("referrer", referrer);
    extras.putSerializable("otherLikelyURLs", otherLikelyURLs);
    extras.putSerializable("settings", settings);
    extras.putSerializable("actionButton", (Serializable) actionButton);
    extras.putSerializable("secondaryToolbar", (Serializable) secondaryToolbar);
    extras.putSerializable("menuItemList", (Serializable) menuItemList);

    Boolean isSingleInstance = Util.<Boolean>getOrDefault(settings, "isSingleInstance", false);
    Boolean isTrustedWebActivity = Util.<Boolean>getOrDefault(settings, "isTrustedWebActivity", false);
    if (CustomTabActivityHelper.isAvailable(activity)) {
      intent = new Intent(activity, !isSingleInstance ?
              (!isTrustedWebActivity ? ChromeCustomTabsActivity.class : TrustedWebActivity.class) :
              (!isTrustedWebActivity ? ChromeCustomTabsActivitySingleInstance.class : TrustedWebActivitySingleInstance.class));
      intent.putExtras(extras);
      Boolean noHistory = Util.<Boolean>getOrDefault(settings, "noHistory", false);
      if (noHistory) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NO_HISTORY);
      }
      activity.startActivity(intent);
      return true;
    }

    throw new ChromeSafariBrowserApi.FlutterError(LOG_TAG, "ChromeCustomTabs is not available!", null);
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      ChromeSafariBrowserApi.ChromeSafariBrowserManagerHostApi.setUp(messenger, null);
      messenger = null;
    }
    Collection<ChromeCustomTabsActivity> browserList = browsers.values();
    for (ChromeCustomTabsActivity browser : browserList) {
      if (browser != null) {
        browser.close();
        browser.dispose();
      }
    }
    browsers.clear();
    shared.remove(this.id);
    plugin = null;
  }

  @NonNull
  private static HashMap<String, Object> actionButtonToMap(
          @NonNull ChromeSafariBrowserApi.AndroidChromeActionButton actionButton) {
    HashMap<String, Object> map = new HashMap<>();
    map.put("id", actionButton.getId().intValue());
    map.put("icon", actionButton.getIcon());
    map.put("description", actionButton.getDescription());
    map.put("shouldTint", actionButton.getShouldTint());
    return map;
  }

  @NonNull
  private static HashMap<String, Object> resourceToMap(
          @NonNull ChromeSafariBrowserApi.AndroidChromeResource resource) {
    HashMap<String, Object> map = new HashMap<>();
    map.put("name", resource.getName());
    map.put("defType", resource.getDefType());
    map.put("defPackage", resource.getDefPackage());
    return map;
  }

  @NonNull
  private static HashMap<String, Object> secondaryToolbarToMap(
          @NonNull ChromeSafariBrowserApi.AndroidChromeSecondaryToolbar secondaryToolbar) {
    HashMap<String, Object> map = new HashMap<>();
    map.put("layout", resourceToMap(secondaryToolbar.getLayout()));
    ArrayList<Object> clickableIDs = new ArrayList<>();
    for (ChromeSafariBrowserApi.AndroidChromeResource clickableID : secondaryToolbar.getClickableIDs()) {
      HashMap<String, Object> clickableIDMap = new HashMap<>();
      clickableIDMap.put("id", resourceToMap(clickableID));
      clickableIDs.add(clickableIDMap);
    }
    map.put("clickableIDs", clickableIDs);
    return map;
  }

  @NonNull
  private static ChromeSafariBrowserApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof ChromeSafariBrowserApi.FlutterError) {
      return (ChromeSafariBrowserApi.FlutterError) e;
    }
    return new ChromeSafariBrowserApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
