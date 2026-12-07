// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.proxy;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.ProxyConfig;
import androidx.webkit.ProxyController;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.ProxyControllerApi;

import java.util.concurrent.Executor;

public class ProxyManager implements ProxyControllerApi.ProxyControllerHostApi {
  protected static final String LOG_TAG = "ProxyManager";

  @Nullable
  public static ProxyController proxyController;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public ProxyManager(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    ProxyControllerApi.ProxyControllerHostApi.setUp(plugin.messenger, this);
  }

  public static void init() {
    if (proxyController == null &&
            WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
      proxyController = ProxyController.getInstance();
    }
  }

  @Override
  public void setProxyOverride(@NonNull ProxyControllerApi.ProxyOverrideSettings settings,
                               @NonNull final ProxyControllerApi.VoidResult result) {
    init();
    if (proxyController == null) {
      result.success();
      return;
    }

    try {
      ProxyConfig.Builder proxyConfigBuilder = new ProxyConfig.Builder();
      for (String bypassRule : settings.getBypassRules()) {
        proxyConfigBuilder.addBypassRule(bypassRule);
      }
      for (String direct : settings.getDirects()) {
        proxyConfigBuilder.addDirect(direct);
      }
      for (ProxyControllerApi.ProxyOverrideRule proxyRule : settings.getProxyRules()) {
        if (proxyRule.getSchemeFilter() != null) {
          proxyConfigBuilder.addProxyRule(proxyRule.getUrl(), proxyRule.getSchemeFilter());
        } else {
          proxyConfigBuilder.addProxyRule(proxyRule.getUrl());
        }
      }
      if (settings.getBypassSimpleHostnames() != null && settings.getBypassSimpleHostnames()) {
        proxyConfigBuilder.bypassSimpleHostnames();
      }
      if (settings.getRemoveImplicitRules() != null && settings.getRemoveImplicitRules()) {
        proxyConfigBuilder.removeImplicitRules();
      }
      if (settings.getReverseBypassEnabled() != null && WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE_REVERSE_BYPASS)) {
        proxyConfigBuilder.setReverseBypassEnabled(settings.getReverseBypassEnabled());
      }
      proxyController.setProxyOverride(proxyConfigBuilder.build(), new Executor() {
        @Override
        public void execute(Runnable command) {
          command.run();
        }
      }, new Runnable() {
        @Override
        public void run() {
          result.success();
        }
      });
    } catch (RuntimeException e) {
      result.error(new ProxyControllerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void clearProxyOverride(@NonNull final ProxyControllerApi.VoidResult result) {
    init();
    if (proxyController == null) {
      result.success();
      return;
    }

    try {
      proxyController.clearProxyOverride(new Executor() {
        @Override
        public void execute(Runnable command) {
          command.run();
        }
      }, new Runnable() {
        @Override
        public void run() {
          result.success();
        }
      });
    } catch (RuntimeException e) {
      result.error(new ProxyControllerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  public void dispose() {
    if (plugin != null) {
      ProxyControllerApi.ProxyControllerHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
