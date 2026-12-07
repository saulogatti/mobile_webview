// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.webview.web_message;

import android.util.Log;
import android.webkit.ValueCallback;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebMessageCompat;
import androidx.webkit.WebMessagePortCompat;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.WebMessageChannelApi;
import com.pichillilorenzo.flutter_inappwebview_android.plugin_scripts_js.JavaScriptBridgeJS;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebMessageCompatExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebMessagePortCompatExt;
import com.pichillilorenzo.flutter_inappwebview_android.webview.InAppWebViewInterface;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebMessagePort;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

public class WebMessageChannel implements Disposable, WebMessageChannelApi.WebMessageChannelHostApi {
  protected static final String LOG_TAG = "WebMessageChannel";

  @NonNull
  public String id;
  public final List<WebMessagePortCompat> compatPorts;
  public final List<WebMessagePort> ports;
  @Nullable
  public InAppWebViewInterface webView;
  @Nullable
  private BinaryMessenger messenger;
  @Nullable
  private WebMessageChannelApi.WebMessageChannelFlutterApi flutterApi;

  public WebMessageChannel(@NonNull String id, @NonNull InAppWebViewInterface webView) {
    this.id = id;
    this.messenger = webView.getPlugin().messenger;
    this.flutterApi = new WebMessageChannelApi.WebMessageChannelFlutterApi(this.messenger, id);
    if (webView instanceof InAppWebView) {
      this.compatPorts = new ArrayList<>(Arrays.asList(WebViewCompat.createWebMessageChannel((InAppWebView) webView)));
      this.ports = new ArrayList<>();
    } else {
      this.ports = Arrays.asList(new WebMessagePort("port1", this), new WebMessagePort("port2", this));
      this.compatPorts = new ArrayList<>();
    }
    this.webView = webView;
    WebMessageChannelApi.WebMessageChannelHostApi.setUp(this.messenger, id, this);
  }

  public void initJsInstance(InAppWebViewInterface webView, final ValueCallback<WebMessageChannel> callback) {
    if (webView != null) {
      final WebMessageChannel webMessageChannel = this;
      webView.evaluateJavascript("(function() {" +
              JavaScriptBridgeJS.WEB_MESSAGE_CHANNELS_VARIABLE_NAME() + "['" + webMessageChannel.id + "'] = new MessageChannel();" +
              "})();", null, new ValueCallback<String>() {
        @Override
        public void onReceiveValue(String value) {
          callback.onReceiveValue(webMessageChannel);
        }
      });
    } else {
      callback.onReceiveValue(this);
    }
  }

  @Override
  public void setWebMessageCallback(@NonNull Long index) {
    try {
      if (!(webView instanceof InAppWebView)) {
        return;
      }
      setWebMessageCallbackForInAppWebView(index.intValue());
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void postMessage(@NonNull Long index, @NonNull WebMessageChannelApi.WebMessageChannelMessage message) {
    try {
      if (!(webView instanceof InAppWebView)) {
        return;
      }
      postMessageForInAppWebView(index.intValue(), messageFromApi(message));
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void close(@NonNull Long index) {
    try {
      if (!(webView instanceof InAppWebView)) {
        return;
      }
      closeForInAppWebView(index.intValue());
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  private void setWebMessageCallbackForInAppWebView(final int index) {
    if (webView != null && compatPorts.size() > 0 &&
            WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_PORT_SET_MESSAGE_CALLBACK)) {
      final WebMessagePortCompat webMessagePort = compatPorts.get(index);
      final WebMessageChannel webMessageChannel = this;
      try {
        webMessagePort.setWebMessageCallback(new WebMessagePortCompat.WebMessageCallbackCompat() {
          @Override
          public void onMessage(@NonNull WebMessagePortCompat port, @Nullable WebMessageCompat message) {
            super.onMessage(port, message);
            webMessageChannel.onMessage(index, message != null ? WebMessageCompatExt.fromMapWebMessageCompat(message) : null);
          }
        });
      } catch (Exception e) {
        throw new WebMessageChannelApi.FlutterError(LOG_TAG, e.getMessage(), null);
      }
    }
  }

  private void postMessageForInAppWebView(final int index, @NonNull WebMessageCompatExt message) {
    if (webView != null && compatPorts.size() > 0 &&
            WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_PORT_POST_MESSAGE)) {
      WebMessagePortCompat port = compatPorts.get(index);
      List<WebMessagePortCompat> webMessagePorts = new ArrayList<>();
      List<WebMessagePortCompatExt> portsExt = message.getPorts();
      if (portsExt != null) {
        for (WebMessagePortCompatExt portExt : portsExt) {
          WebMessageChannel webMessageChannel = webView.getWebMessageChannels().get(portExt.getWebMessageChannelId());
          if (webMessageChannel != null) {
            webMessagePorts.add(webMessageChannel.compatPorts.get(portExt.getIndex()));
          }
        }
      }
      Object data = message.getData();
      try {
        if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_ARRAY_BUFFER) && data != null &&
                message.getType() == WebMessageCompat.TYPE_ARRAY_BUFFER) {
          port.postMessage(new WebMessageCompat((byte[]) data, webMessagePorts.toArray(new WebMessagePortCompat[0])));
        } else {
          port.postMessage(new WebMessageCompat(data != null ? data.toString() : null, webMessagePorts.toArray(new WebMessagePortCompat[0])));
        }
      } catch (Exception e) {
        throw new WebMessageChannelApi.FlutterError(LOG_TAG, e.getMessage(), null);
      }
    }
  }

  private void closeForInAppWebView(final int index) {
    if (webView != null && compatPorts.size() > 0 &&
            WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_PORT_CLOSE)) {
      WebMessagePortCompat port = compatPorts.get(index);
      try {
        port.close();
      } catch (Exception e) {
        throw new WebMessageChannelApi.FlutterError(LOG_TAG, e.getMessage(), null);
      }
    }
  }

  @NonNull
  private static WebMessageCompatExt messageFromApi(@NonNull WebMessageChannelApi.WebMessageChannelMessage message) {
    final int type = message.getType().intValue();
    // Same payload the old map carried: the bytes for an array buffer, else the string.
    final Object data = message.getArrayBuffer() != null ? message.getArrayBuffer() : message.getData();
    List<WebMessagePortCompatExt> portsExt = null;
    if (!message.getPorts().isEmpty()) {
      portsExt = new ArrayList<>();
      for (WebMessageChannelApi.WebMessageChannelPortRef portRef : message.getPorts()) {
        portsExt.add(new WebMessagePortCompatExt(portRef.getIndex().intValue(), portRef.getWebMessageChannelId()));
      }
    }
    return new WebMessageCompatExt(data, type, portsExt);
  }

  @NonNull
  private static WebMessageChannelApi.WebMessageChannelMessage messageToApi(@NonNull WebMessageCompatExt message) {
    final Object data = message.getData();
    final WebMessageChannelApi.WebMessageChannelMessage.Builder builder =
            new WebMessageChannelApi.WebMessageChannelMessage.Builder()
                    .setType((long) message.getType())
                    .setPorts(new ArrayList<>());
    if (data instanceof byte[]) {
      builder.setArrayBuffer((byte[]) data);
    } else if (data != null) {
      builder.setData(data.toString());
    }
    return builder.build();
  }

  public void onMessage(int index, @Nullable WebMessageCompatExt message) {
    if (flutterApi == null) return;
    flutterApi.onMessage((long) index, message != null ? messageToApi(message) : null,
            new WebMessageChannelApi.VoidResult() {
              @Override
              public void success() {
              }

              @Override
              public void error(@NonNull Throwable error) {
                Log.e(LOG_TAG, "onMessage failed", error);
              }
            });
  }

  public Map<String, Object> toMap() {
    Map<String, Object> webMessageChannelMap = new HashMap<>();
    webMessageChannelMap.put("id", id);
    return webMessageChannelMap;
  }

  public void dispose() {
    if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_PORT_CLOSE)) {
      for (WebMessagePortCompat port : compatPorts) {
        try {
          port.close();
        } catch (Exception ignored) {}
      }
    }
    if (messenger != null) {
      WebMessageChannelApi.WebMessageChannelHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
    compatPorts.clear();
    webView = null;
  }

  @NonNull
  private static WebMessageChannelApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof WebMessageChannelApi.FlutterError) {
      return (WebMessageChannelApi.FlutterError) e;
    }
    return new WebMessageChannelApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
