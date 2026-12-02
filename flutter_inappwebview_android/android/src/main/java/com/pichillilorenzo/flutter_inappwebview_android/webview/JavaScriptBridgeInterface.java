package com.pichillilorenzo.flutter_inappwebview_android.webview;

import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.util.Log;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.JavaScriptReplyProxy;

import com.pichillilorenzo.flutter_inappwebview_android.plugin_scripts_js.JavaScriptBridgeJS;
import com.pichillilorenzo.flutter_inappwebview_android.print_job.PrintJobController;
import com.pichillilorenzo.flutter_inappwebview_android.print_job.PrintJobSettings;
import com.pichillilorenzo.flutter_inappwebview_android.types.JavaScriptHandlerFunctionData;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.regex.Pattern;

public class JavaScriptBridgeInterface {
  private static final String LOG_TAG = "JSBridgeInterface";
  private InAppWebView inAppWebView;
  @NonNull
  private final String expectedBridgeSecret;
  private final boolean bridgeForMainFrameOnly;

  public JavaScriptBridgeInterface(InAppWebView inAppWebView, @NonNull String expectedBridgeSecret,
                                   boolean bridgeForMainFrameOnly) {
    this.inAppWebView = inAppWebView;
    this.expectedBridgeSecret = expectedBridgeSecret;
    this.bridgeForMainFrameOnly = bridgeForMainFrameOnly;
  }

  @JavascriptInterface
  public void _hideContextMenu() {
    InAppWebView webView = inAppWebView;
    if (webView != null) {
      new Handler(webView.getWebViewLooper()).post(this::hideContextMenu);
    }
  }

  private void hideContextMenu() {
    if (inAppWebView != null && inAppWebView.floatingContextMenu != null) {
      inAppWebView.hideContextMenu();
    }
  }

  @JavascriptInterface
  public void _callHandler(@Nullable String jsonStringifiedData) {
    InAppWebView webView = inAppWebView;
    if (webView != null && jsonStringifiedData != null) {
      new Handler(webView.getWebViewLooper()).post(() ->
              handleMessage(jsonStringifiedData, null, false, null));
    }
  }

  public void onPostMessage(@Nullable String message, @NonNull Uri sourceOrigin, boolean isMainFrame,
                            @NonNull JavaScriptReplyProxy replyProxy) {
    if (message != null) {
      handleMessage(message, sourceOrigin, isMainFrame, replyProxy);
    }
  }

  private void handleMessage(@NonNull String message, @Nullable Uri sourceOrigin, boolean isMainFrame,
                             @Nullable JavaScriptReplyProxy replyProxy) {
    InAppWebView webView = inAppWebView;
    if (webView == null) {
      return;
    }

    JSONObject data;
    try {
      data = new JSONObject(message);
    } catch (JSONException e) {
      Log.e(LOG_TAG, "Invalid JavaScript bridge message", e);
      return;
    }

    if (!expectedBridgeSecret.equals(data.optString("_bridgeSecret"))) {
      return;
    }

    int callId = data.optInt("_callHandlerID");
    if (sourceOrigin == null && (webView.customSettings.javaScriptHandlersForMainFrameOnly ||
            webView.customSettings.javaScriptHandlersOriginAllowList != null)) {
      // The legacy interface has no trusted metadata for enforcing a handler policy.
      reply(callId, replyProxy, null, "This WebView cannot enforce the JavaScript handler policy");
      return;
    }

    String origin = sourceOrigin != null ? sourceOrigin.toString() : data.optString("origin");
    boolean mainFrame = sourceOrigin != null ? isMainFrame : data.optBoolean("isMainFrame");
    boolean hideContextMenu = replyProxy != null && data.optBoolean("_hideContextMenu");
    if (((bridgeForMainFrameOnly || webView.customSettings.javaScriptHandlersForMainFrameOnly) && !mainFrame) ||
            !isHandlerOriginAllowed(webView, origin)) {
      if (!hideContextMenu) {
        reply(callId, replyProxy, null, "JavaScript handler is not allowed in this frame");
      }
      return;
    }

    if (hideContextMenu) {
      hideContextMenu();
    } else if (!data.isNull("handlerName")) {
      dispatchHandler(data.optString("handlerName"),
              new JavaScriptHandlerFunctionData(origin, data.optString("requestUrl"), mainFrame, data.optString("args")),
              callId, replyProxy);
    }
  }

  private boolean isHandlerOriginAllowed(InAppWebView webView, String origin) {
    if (webView.customSettings.javaScriptHandlersOriginAllowList == null) {
      return true;
    }
    for (Pattern allowedOrigin : webView.customSettings.javaScriptHandlersOriginAllowList) {
      if (allowedOrigin.matcher(origin).matches()) {
        return true;
      }
    }
    return false;
  }

  private void dispatchHandler(String handlerName, JavaScriptHandlerFunctionData data, int callId,
                               @Nullable JavaScriptReplyProxy replyProxy) {
    boolean isInternalHandler = true;
    switch (handlerName) {
      case "onPrintRequest":
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
          PrintJobSettings settings = new PrintJobSettings();
          settings.handledByClient = true;
          final String printJobId = inAppWebView.printCurrentPage(settings);
          if (inAppWebView != null && inAppWebView.channelDelegate != null) {
            inAppWebView.channelDelegate.onPrintRequest(inAppWebView.getUrl(), printJobId, new WebViewChannelDelegate.PrintRequestCallback() {
              @Override
              public boolean nonNullSuccess(@NonNull Boolean handledByClient) {
                return !handledByClient;
              }

              @Override
              public void defaultBehaviour(@Nullable Boolean handledByClient) {
                if (inAppWebView != null && inAppWebView.plugin != null && inAppWebView.plugin.printJobManager != null) {
                  PrintJobController printJobController = inAppWebView.plugin.printJobManager.jobs.get(printJobId);
                  if (printJobController != null) {
                    printJobController.disposeNoCancel();
                  }
                }
              }

              @Override
              public void error(String errorCode, @Nullable String errorMessage, @Nullable Object errorDetails) {
                Log.e(LOG_TAG, errorCode + ", " + ((errorMessage != null) ? errorMessage : ""));
                defaultBehaviour(null);
              }
            });
          }
        }
        break;
      case "callAsyncJavaScript":
        try {
          JSONArray arguments = new JSONArray(data.getArgs());
          JSONObject jsonObject = arguments.getJSONObject(0);
          String resultUuid = jsonObject.getString("resultUuid");
          ValueCallback<String> callAsyncJavaScriptCallback = inAppWebView.callAsyncJavaScriptCallbacks.get(resultUuid);
          if (callAsyncJavaScriptCallback != null) {
            callAsyncJavaScriptCallback.onReceiveValue(jsonObject.toString());
            inAppWebView.callAsyncJavaScriptCallbacks.remove(resultUuid);
          }
        } catch (JSONException e) {
          Log.e(LOG_TAG, "", e);
        }
        break;
      case "evaluateJavaScriptWithContentWorld":
        try {
          JSONArray arguments = new JSONArray(data.getArgs());
          JSONObject jsonObject = arguments.getJSONObject(0);
          String resultUuid = jsonObject.getString("resultUuid");
          ValueCallback<String> evaluateJavaScriptCallback = inAppWebView.evaluateJavaScriptContentWorldCallbacks.get(resultUuid);
          if (evaluateJavaScriptCallback != null) {
            evaluateJavaScriptCallback.onReceiveValue(jsonObject.has("value") ? jsonObject.get("value").toString() : "null");
            inAppWebView.evaluateJavaScriptContentWorldCallbacks.remove(resultUuid);
          }
        } catch (JSONException e) {
          Log.e(LOG_TAG, "", e);
        }
        break;
      default:
        isInternalHandler = false;
        break;
    }

    if (isInternalHandler) {
      reply(callId, replyProxy, null, null);
      return;
    }

    if (inAppWebView.channelDelegate != null) {
      inAppWebView.channelDelegate.onCallJsHandler(handlerName, data, new WebViewChannelDelegate.CallJsHandlerCallback() {
        @Override
        public void defaultBehaviour(@Nullable Object json) {
          reply(callId, replyProxy, json, null);
        }

        @Override
        public void error(String errorCode, @Nullable String errorMessage, @Nullable Object errorDetails) {
          String message = errorCode + (errorMessage != null ? ", " + errorMessage : "");
          Log.e(LOG_TAG, message);
          reply(callId, replyProxy, null, message);
        }
      });
    }
  }

  private void reply(int callId, @Nullable JavaScriptReplyProxy replyProxy, @Nullable Object json,
                     @Nullable String error) {
    InAppWebView webView = inAppWebView;
    if (webView == null) {
      return;
    }
    if (replyProxy != null) {
      String payload = error == null ? ",\"result\":" + json : ",\"error\":" + JSONObject.quote(error);
      replyProxy.postMessage("{\"id\":" + callId + payload + "}");
      return;
    }

    String bridge = "window." + JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME();
    String result = error == null ? ".resolve(" + json + ")" : ".reject(new Error(" + JSONObject.quote(error) + "))";
    String callback = bridge + "[" + callId + "]";
    webView.evaluateJavascript("if (" + bridge + " && " + callback + " != null) { " +
            callback + result + "; delete " + callback + "; }", (ValueCallback<String>) null);
  }

  public void dispose() {
    inAppWebView = null;
  }
}
