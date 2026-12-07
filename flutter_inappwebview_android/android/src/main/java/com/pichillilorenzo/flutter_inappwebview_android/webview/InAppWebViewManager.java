// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.webview;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.os.Build;
import android.os.Message;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.ValueCallback;
import android.webkit.WebSettings;
import android.webkit.WebView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.InAppWebViewManagerApi;
import com.pichillilorenzo.flutter_inappwebview_android.plugin_scripts_js.JavaScriptBridgeJS;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.FlutterWebView;

import java.util.Collection;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import io.flutter.plugin.common.BinaryMessenger;

public class InAppWebViewManager implements InAppWebViewManagerApi.InAppWebViewManagerHostApi {
  protected static final String LOG_TAG = "InAppWebViewManager";

  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public final Map<String, FlutterWebView> keepAliveWebViews = new HashMap<>();

  public final Map<Integer, Message> windowWebViewMessages = new HashMap<>();
  public int windowAutoincrementId = 0;

  @Nullable
  private BinaryMessenger messenger;

  public InAppWebViewManager(final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    this.messenger = plugin.messenger;
    InAppWebViewManagerApi.InAppWebViewManagerHostApi.setUp(plugin.messenger, this);
  }

  private static InAppWebViewManagerApi.FlutterError toFlutterError(@NonNull RuntimeException e) {
    return new InAppWebViewManagerApi.FlutterError("error", e.getMessage(), null);
  }

  @Override
  public void getDefaultUserAgent(@NonNull InAppWebViewManagerApi.NullableResult<String> result) {
    try {
      if (plugin != null) {
        result.success(WebSettings.getDefaultUserAgent(plugin.applicationContext));
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void clearClientCertPreferences(@NonNull final InAppWebViewManagerApi.Result<Boolean> result) {
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        WebView.clearClientCertPreferences(new Runnable() {
          @Override
          public void run() {
            result.success(true);
          }
        });
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void getSafeBrowsingPrivacyPolicyUrl(@NonNull InAppWebViewManagerApi.NullableResult<String> result) {
    try {
      if (WebViewFeature.isFeatureSupported(WebViewFeature.SAFE_BROWSING_PRIVACY_POLICY_URL)) {
        result.success(WebViewCompat.getSafeBrowsingPrivacyPolicyUrl().toString());
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void setSafeBrowsingAllowlist(@NonNull List<String> hosts,
                                       @NonNull final InAppWebViewManagerApi.Result<Boolean> result) {
    try {
      if (WebViewFeature.isFeatureSupported(WebViewFeature.SAFE_BROWSING_ALLOWLIST)) {
        Set<String> hostsSet = new HashSet<>(hosts);
        WebViewCompat.setSafeBrowsingAllowlist(hostsSet, new ValueCallback<Boolean>() {
          @Override
          public void onReceiveValue(Boolean value) {
            result.success(Boolean.TRUE.equals(value));
          }
        });
      } else if (WebViewFeature.isFeatureSupported(WebViewFeature.SAFE_BROWSING_WHITELIST)) {
        WebViewCompat.setSafeBrowsingWhitelist(hosts, new ValueCallback<Boolean>() {
          @Override
          public void onReceiveValue(Boolean value) {
            result.success(Boolean.TRUE.equals(value));
          }
        });
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void getCurrentWebViewPackage(@NonNull InAppWebViewManagerApi.NullableResult<InAppWebViewManagerApi.AndroidWebViewPackageInfo> result) {
    try {
      Context context = null;
      if (plugin != null) {
        context = plugin.activity;
        if (context == null) {
          context = plugin.applicationContext;
        }
      }
      PackageInfo packageInfo = context != null ? WebViewCompat.getCurrentWebViewPackage(context) : null;
      result.success(packageInfo != null ? convertWebViewPackage(packageInfo) : null);
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void setWebContentsDebuggingEnabled(@NonNull Boolean debuggingEnabled,
                                             @NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
        WebView.setWebContentsDebuggingEnabled(debuggingEnabled);
      }
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void getVariationsHeader(@NonNull InAppWebViewManagerApi.NullableResult<String> result) {
    try {
      if (WebViewFeature.isFeatureSupported(WebViewFeature.GET_VARIATIONS_HEADER)) {
        result.success(WebViewCompat.getVariationsHeader());
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void isMultiProcessEnabled(@NonNull InAppWebViewManagerApi.Result<Boolean> result) {
    try {
      if (WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROCESS)) {
        result.success(WebViewCompat.isMultiProcessEnabled());
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void disableWebView(@NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
        WebView.disableWebView();
      }
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void disposeKeepAlive(@NonNull String keepAliveId, @NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      disposeKeepAlive(keepAliveId);
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void clearAllCache(@NonNull Boolean includeDiskFiles, @NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      if (plugin != null) {
        Context context = plugin.activity;
        if (context == null) {
          context = plugin.applicationContext;
        }
        if (context != null) {
          clearAllCache(context, includeDiskFiles);
        }
      }
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void enableSlowWholeDocumentDraw(@NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        WebView.enableSlowWholeDocumentDraw();
      }
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void setJavaScriptBridgeName(@NonNull String bridgeName, @NonNull InAppWebViewManagerApi.VoidResult result) {
    try {
      JavaScriptBridgeJS.set_JAVASCRIPT_BRIDGE_NAME(bridgeName);
      result.success();
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @Override
  public void getJavaScriptBridgeName(@NonNull InAppWebViewManagerApi.NullableResult<String> result) {
    try {
      result.success(JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME());
    } catch (RuntimeException e) {
      result.error(toFlutterError(e));
    }
  }

  @NonNull
  public InAppWebViewManagerApi.AndroidWebViewPackageInfo convertWebViewPackage(@NonNull PackageInfo webViewPackageInfo) {
    return new InAppWebViewManagerApi.AndroidWebViewPackageInfo.Builder()
            .setVersionName(webViewPackageInfo.versionName)
            .setPackageName(webViewPackageInfo.packageName)
            .build();
  }

  public void disposeKeepAlive(@NonNull String keepAliveId) {
    FlutterWebView flutterWebView = keepAliveWebViews.get(keepAliveId);
    if (flutterWebView != null) {
      flutterWebView.keepAliveId = null;
      // be sure to remove the view from the previous parent.
      View view = flutterWebView.getView();
      if (view != null) {
        ViewGroup parent = (ViewGroup) view.getParent();
        if (parent != null) {
          parent.removeView(view);
        }
      }
      flutterWebView.dispose();
    }
    if (keepAliveWebViews.containsKey(keepAliveId)) {
      keepAliveWebViews.put(keepAliveId, null);
    }
  }

  public void clearAllCache(@NonNull Context context, boolean includeDiskFiles) {
    WebView tempWebView = new WebView(context);
    tempWebView.clearCache(includeDiskFiles);
    tempWebView.destroy();
  }

  public void dispose() {
    if (messenger != null) {
      InAppWebViewManagerApi.InAppWebViewManagerHostApi.setUp(messenger, null);
      messenger = null;
    }
    Collection<FlutterWebView> flutterWebViews = keepAliveWebViews.values();
    for (FlutterWebView flutterWebView : flutterWebViews) {
      if (flutterWebView != null) {
        String keepAliveId = flutterWebView.keepAliveId;
        if (keepAliveId != null) {
          disposeKeepAlive(keepAliveId);
        }
      }
    }
    keepAliveWebViews.clear();
    windowWebViewMessages.clear();
    plugin = null;
  }
}
