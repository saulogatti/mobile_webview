package com.pichillilorenzo.flutter_inappwebview_android.webview;

import android.net.Uri;
import android.os.Build;
import android.util.Log;
import android.webkit.ValueCallback;
import android.webkit.WebView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebMessageCompat;
import androidx.webkit.WebMessagePortCompat;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.Util;
import com.pichillilorenzo.flutter_inappwebview_android.find_interaction.FindInteractionController;
import com.pichillilorenzo.flutter_inappwebview_android.in_app_browser.InAppBrowserActivity;
import com.pichillilorenzo.flutter_inappwebview_android.in_app_browser.InAppBrowserSettings;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.InAppWebViewApi;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PigeonValues;
import com.pichillilorenzo.flutter_inappwebview_android.print_job.PrintJobSettings;
import com.pichillilorenzo.flutter_inappwebview_android.types.BaseCallbackResultImpl;
import com.pichillilorenzo.flutter_inappwebview_android.types.ChannelDelegateImpl;
import com.pichillilorenzo.flutter_inappwebview_android.types.ClientCertChallenge;
import com.pichillilorenzo.flutter_inappwebview_android.types.ClientCertResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.ContentWorld;
import com.pichillilorenzo.flutter_inappwebview_android.types.CreateWindowAction;
import com.pichillilorenzo.flutter_inappwebview_android.types.CustomSchemeResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.DownloadStartRequest;
import com.pichillilorenzo.flutter_inappwebview_android.types.GeolocationPermissionShowPromptResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.HitTestResult;
import com.pichillilorenzo.flutter_inappwebview_android.types.HttpAuthResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.HttpAuthenticationChallenge;
import com.pichillilorenzo.flutter_inappwebview_android.types.InAppWebViewRect;
import com.pichillilorenzo.flutter_inappwebview_android.types.JavaScriptHandlerFunctionData;
import com.pichillilorenzo.flutter_inappwebview_android.types.JsAlertResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.JsBeforeUnloadResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.JsConfirmResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.JsPromptResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.NavigationAction;
import com.pichillilorenzo.flutter_inappwebview_android.types.NavigationActionPolicy;
import com.pichillilorenzo.flutter_inappwebview_android.types.PermissionResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.SafeBrowsingResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.ServerTrustAuthResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.ServerTrustChallenge;
import com.pichillilorenzo.flutter_inappwebview_android.types.ShowFileChooserRequest;
import com.pichillilorenzo.flutter_inappwebview_android.types.ShowFileChooserResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.SslCertificateExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.SyncBaseCallbackResultImpl;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLRequest;
import com.pichillilorenzo.flutter_inappwebview_android.types.UserScript;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebMessageCompatExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebMessagePortCompatExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebResourceErrorExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebResourceRequestExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.WebResourceResponseExt;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebViewSettings;
import com.pichillilorenzo.flutter_inappwebview_android.webview.web_message.WebMessageChannel;
import com.pichillilorenzo.flutter_inappwebview_android.webview.web_message.WebMessageListener;

import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Channel delegate of one WebView. All the commands are handled through
 * {@link InAppWebViewApi.InAppWebViewHostApi}, registered with the same suffix that Dart uses
 * (the old channel name without the {@code com.pichillilorenzo/} prefix, for example
 * {@code flutter_inappwebview_<id>} or {@code flutter_inappbrowser_<id>}). Only the events still
 * use the legacy channel (until slice 4e2), so this class no longer handles method calls.
 */
public class WebViewChannelDelegate extends ChannelDelegateImpl implements InAppWebViewApi.InAppWebViewHostApi {
  static final String LOG_TAG = "WebViewChannelDelegate";
  private static final String CHANNEL_NAME_PREFIX = "com.pichillilorenzo/";

  @Nullable
  private InAppWebView webView;
  @Nullable
  private BinaryMessenger messenger;
  @NonNull
  private final String messageChannelSuffix;

  /** The Pigeon suffix of a WebView channel name: the name without the {@code com.pichillilorenzo/} prefix. */
  @NonNull
  public static String messageChannelSuffix(@NonNull String channelName) {
    return channelName.startsWith(CHANNEL_NAME_PREFIX) ? channelName.substring(CHANNEL_NAME_PREFIX.length()) : channelName;
  }

  public WebViewChannelDelegate(@NonNull InAppWebView webView, @NonNull MethodChannel channel,
                                @NonNull BinaryMessenger messenger, @NonNull String messageChannelSuffix) {
    super(channel);
    this.webView = webView;
    this.messenger = messenger;
    this.messageChannelSuffix = messageChannelSuffix;
    InAppWebViewApi.InAppWebViewHostApi.setUp(messenger, messageChannelSuffix, this);
  }

  /** Commands go through InAppWebViewHostApi; the old channel only sends events. */
  @Override
  public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
    result.notImplemented();
  }

  @Override
  public void loadUrl(@NonNull InAppWebViewApi.AndroidURLRequest urlRequest) {
    try {
      if (webView != null) {
        String url = urlRequest.getUrl();
        if (url == null) {
          url = "about:blank";
        }
        webView.loadUrl(new URLRequest(url, urlRequest.getMethod(), urlRequest.getBody(), urlRequest.getHeaders()));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void postUrl(@NonNull String url, @NonNull byte[] postData) {
    try {
      if (webView != null) {
        webView.postUrl(url, postData);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void loadData(@NonNull String data, @NonNull String mimeType, @NonNull String encoding,
                       @NonNull String baseUrl, @NonNull String historyUrl) {
    try {
      if (webView != null) {
        webView.loadDataWithBaseURL(baseUrl, data, mimeType, encoding, historyUrl);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void loadFile(@NonNull String assetFilePath) {
    try {
      if (webView != null) {
        try {
          webView.loadFile(assetFilePath);
        } catch (IOException e) {
          e.printStackTrace();
          throw new InAppWebViewApi.FlutterError(LOG_TAG, e.getMessage(), null);
        }
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void reload() {
    try {
      if (webView != null) {
        webView.reload();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void goBack() {
    try {
      if (webView != null) {
        webView.goBack();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void goForward() {
    try {
      if (webView != null) {
        webView.goForward();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void goBackOrForward(@NonNull Long steps) {
    try {
      if (webView != null) {
        webView.goBackOrForward(steps.intValue());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean canGoBack() {
    try {
      return (webView != null) && webView.canGoBack();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean canGoForward() {
    try {
      return (webView != null) && webView.canGoForward();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean canGoBackOrForward(@NonNull Long steps) {
    try {
      return (webView != null) && webView.canGoBackOrForward(steps.intValue());
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void stopLoading() {
    try {
      if (webView != null) {
        webView.stopLoading();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isLoading() {
    try {
      return (webView != null) && webView.isLoading();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public String getUrl() {
    try {
      return (webView != null) ? webView.getUrl() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public String getTitle() {
    try {
      return (webView != null) ? webView.getTitle() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Long getProgress() {
    try {
      return (webView != null) ? Long.valueOf(webView.getProgress()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public String getOriginalUrl() {
    try {
      return (webView != null) ? webView.getOriginalUrl() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Map<String, Object> getCopyBackForwardList() {
    try {
      return (webView != null) ? webView.getCopyBackForwardList() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void clearHistory() {
    try {
      if (webView != null) {
        webView.clearHistory();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public byte[] saveState() {
    try {
      return (webView != null) ? webView.saveState() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean restoreState(@Nullable byte[] state) {
    try {
      return (webView != null) && webView.restoreState(state);
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Map<String, Object> getCertificate() {
    try {
      return (webView != null) ? SslCertificateExt.toMap(webView.getCertificate()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void isSecureContext(@NonNull final InAppWebViewApi.Result<Boolean> result) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        webView.isSecureContext(new ValueCallback<Boolean>() {
          @Override
          public void onReceiveValue(Boolean value) {
            result.success(value);
          }
        });
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @Override
  public void clearSslPreferences() {
    try {
      if (webView != null) {
        webView.clearSslPreferences();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void clearFormData() {
    try {
      if (webView != null) {
        webView.clearFormData();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void evaluateJavascript(@NonNull String source, @Nullable Map<String, Object> contentWorld,
                                 @NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null) {
        webView.evaluateJavascript(source, ContentWorld.fromMap(contentWorld), new ValueCallback<String>() {
          @Override
          public void onReceiveValue(String value) {
            result.success(value);
          }
        });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @Override
  public void callAsyncJavaScript(@NonNull String functionBody, @NonNull Map<String, Object> arguments,
                                  @Nullable Map<String, Object> contentWorld,
                                  @NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        webView.callAsyncJavaScript(functionBody, PigeonValues.restoreMap(arguments),
                ContentWorld.fromMap(contentWorld), new ValueCallback<String>() {
                  @Override
                  public void onReceiveValue(String value) {
                    result.success(value);
                  }
                });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @Override
  public void injectJavascriptFileFromUrl(@NonNull String urlFile,
                                          @Nullable Map<String, Object> scriptHtmlTagAttributes) {
    try {
      if (webView != null) {
        webView.injectJavascriptFileFromUrl(urlFile, PigeonValues.restoreNullableMap(scriptHtmlTagAttributes));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void injectCSSCode(@NonNull String source) {
    try {
      if (webView != null) {
        webView.injectCSSCode(source);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void injectCSSFileFromUrl(@NonNull String urlFile,
                                   @Nullable Map<String, Object> cssLinkHtmlTagAttributes) {
    try {
      if (webView != null) {
        webView.injectCSSFileFromUrl(urlFile, PigeonValues.restoreNullableMap(cssLinkHtmlTagAttributes));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void addUserScript(@NonNull Map<String, Object> userScript) {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        webView.getUserContentController().addUserOnlyScript(UserScript.fromMap(PigeonValues.restoreMap(userScript)));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void removeUserScript(@NonNull Map<String, Object> userScript, @NonNull Long index) {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        UserScript script = UserScript.fromMap(PigeonValues.restoreMap(userScript));
        webView.getUserContentController().removeUserOnlyScriptAt(index.intValue(), script.getInjectionTime());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void removeUserScriptsByGroupName(@NonNull String groupName) {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        webView.getUserContentController().removeUserOnlyScriptsByGroupName(groupName);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void removeAllUserScripts() {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        webView.getUserContentController().removeAllUserOnlyScripts();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Map<String, Object> createWebMessageChannel() {
    try {
      if (webView != null && webView instanceof InAppWebView
              && WebViewFeature.isFeatureSupported(WebViewFeature.CREATE_WEB_MESSAGE_CHANNEL)) {
        return webView.createCompatWebMessageChannel().toMap();
      }
      return null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void addWebMessageListener(@NonNull Map<String, Object> webMessageListenerMap) {
    try {
      if (webView != null) {
        WebMessageListener webMessageListener = WebMessageListener.fromMap(webView, webView.getPlugin().messenger,
                PigeonValues.restoreMap(webMessageListenerMap));
        if (webView instanceof InAppWebView && WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) {
          try {
            webView.addWebMessageListener(webMessageListener);
          } catch (Exception e) {
            throw new InAppWebViewApi.FlutterError(LOG_TAG, e.getMessage(), null);
          }
        }
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void postWebMessage(@NonNull Map<String, Object> messageMap, @NonNull String targetOrigin) {
    try {
      if (webView != null && WebViewFeature.isFeatureSupported(WebViewFeature.POST_WEB_MESSAGE)) {
        WebMessageCompatExt message = WebMessageCompatExt.fromMap(PigeonValues.restoreMap(messageMap));
        List<WebMessagePortCompat> compatPorts = new ArrayList<>();
        List<WebMessagePortCompatExt> portsExt = message.getPorts();
        if (portsExt != null) {
          for (WebMessagePortCompatExt portExt : portsExt) {
            WebMessageChannel webMessageChannel = webView.getWebMessageChannels().get(portExt.getWebMessageChannelId());
            if (webMessageChannel != null) {
              if (webView instanceof InAppWebView) {
                compatPorts.add(webMessageChannel.compatPorts.get(portExt.getIndex()));
              }
            }
          }
        }
        Object data = message.getData();
        if (webView instanceof InAppWebView) {
          try {
            if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_ARRAY_BUFFER) && data != null &&
                    message.getType() == WebMessageCompat.TYPE_ARRAY_BUFFER) {
              WebViewCompat.postWebMessage((WebView) webView,
                      new WebMessageCompat((byte[]) data, compatPorts.toArray(new WebMessagePortCompat[0])),
                      Uri.parse(targetOrigin));
            } else {
              WebViewCompat.postWebMessage((WebView) webView,
                      new WebMessageCompat(data != null ? data.toString() : null, compatPorts.toArray(new WebMessagePortCompat[0])),
                      Uri.parse(targetOrigin));
            }
          } catch (Exception e) {
            throw new InAppWebViewApi.FlutterError(LOG_TAG, e.getMessage(), null);
          }
        }
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setContextMenu(@Nullable Map<String, Object> contextMenu) {
    try {
      if (webView != null) {
        webView.setContextMenu(PigeonValues.restoreNullableMap(contextMenu));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public InAppWebViewApi.AndroidRequestFocusNodeHrefResult requestFocusNodeHref() {
    try {
      if (webView == null) {
        return null;
      }
      Map<String, Object> map = webView.requestFocusNodeHref();
      return new InAppWebViewApi.AndroidRequestFocusNodeHrefResult.Builder()
              .setUrl((String) map.get("url"))
              .setTitle((String) map.get("title"))
              .setSrc((String) map.get("src"))
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public InAppWebViewApi.AndroidRequestImageRefResult requestImageRef() {
    try {
      if (webView == null) {
        return null;
      }
      Map<String, Object> map = webView.requestImageRef();
      return new InAppWebViewApi.AndroidRequestImageRefResult.Builder()
              .setUrl((String) map.get("url"))
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public InAppWebViewApi.AndroidHitTestResult getHitTestResult() {
    try {
      if (webView == null) {
        return null;
      }
      // A null native result used to fail with a NullPointerException (code "error"): keep it.
      HitTestResult hitTestResult = HitTestResult.fromWebViewHitTestResult(webView.getHitTestResult());
      return new InAppWebViewApi.AndroidHitTestResult.Builder()
              .setType((long) hitTestResult.getType())
              .setExtra(hitTestResult.getExtra())
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void getSelectedText(@NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
        webView.getSelectedText(new ValueCallback<String>() {
          @Override
          public void onReceiveValue(String value) {
            result.success(value);
          }
        });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  // The old channel turned an uncaught RuntimeException into the code "error".
  @NonNull
  private static InAppWebViewApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof InAppWebViewApi.FlutterError) {
      return (InAppWebViewApi.FlutterError) e;
    }
    Log.e(LOG_TAG, "Failed to handle a WebView command", e);
    return new InAppWebViewApi.FlutterError("error", e.getMessage(), null);
  }

  @Override
  public void scrollTo(@NonNull Long x, @NonNull Long y, @NonNull Boolean animated) {
    try {
      if (webView != null) {
        webView.scrollTo(x.intValue(), y.intValue(), animated);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void scrollBy(@NonNull Long x, @NonNull Long y, @NonNull Boolean animated) {
    try {
      if (webView != null) {
        webView.scrollBy(x.intValue(), y.intValue(), animated);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Long getScrollX() {
    try {
      return (webView != null) ? Long.valueOf(webView.getScrollX()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Long getScrollY() {
    try {
      return (webView != null) ? Long.valueOf(webView.getScrollY()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Long getContentHeight() {
    try {
      return (webView != null) ? Long.valueOf(webView.getContentHeight()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void getContentWidth(@NonNull final InAppWebViewApi.NullableResult<Long> result) {
    try {
      if (webView != null) {
        webView.getContentWidth(new ValueCallback<Integer>() {
          @Override
          public void onReceiveValue(@Nullable Integer contentWidth) {
            result.success(contentWidth != null ? Long.valueOf(contentWidth) : null);
          }
        });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @NonNull
  @Override
  public Boolean canScrollVertically() {
    try {
      return (webView != null) && webView.canScrollVertically();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean canScrollHorizontally() {
    try {
      return (webView != null) && webView.canScrollHorizontally();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void zoomBy(@NonNull Double zoomFactor) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        webView.zoomBy(zoomFactor.floatValue());
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean zoomIn() {
    try {
      return (webView != null) && webView.zoomIn();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean zoomOut() {
    try {
      return (webView != null) && webView.zoomOut();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Double getZoomScale() {
    try {
      return (webView != null) ? Double.valueOf(webView.getZoomScale()) : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean pageUp(@NonNull Boolean top) {
    try {
      return (webView != null) && webView.pageUp(top);
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean pageDown(@NonNull Boolean bottom) {
    try {
      return (webView != null) && webView.pageDown(bottom);
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void pause() {
    try {
      if (webView != null) {
        webView.onPause();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void resume() {
    try {
      if (webView != null) {
        webView.onResume();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void pauseTimers() {
    try {
      if (webView != null) {
        webView.pauseTimers();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void resumeTimers() {
    try {
      if (webView != null) {
        webView.resumeTimers();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void takeScreenshot(@Nullable Map<String, Object> screenshotConfiguration,
                             @NonNull final InAppWebViewApi.NullableResult<byte[]> result) {
    try {
      if (webView != null) {
        webView.takeScreenshot(PigeonValues.restoreNullableMap(screenshotConfiguration), new ValueCallback<byte[]>() {
          @Override
          public void onReceiveValue(byte[] value) {
            result.success(value);
          }
        });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @Nullable
  @Override
  public String printCurrentPage(@Nullable Map<String, Object> settingsMap) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        PrintJobSettings settings = new PrintJobSettings();
        if (settingsMap != null) {
          settings.parse(PigeonValues.restoreMap(settingsMap));
        }
        return webView.printCurrentPage(settings);
      }
      return null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void saveWebArchive(@NonNull String filePath, @NonNull Boolean autoname,
                             @NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null) {
        webView.saveWebArchive(filePath, autoname, new ValueCallback<String>() {
          @Override
          public void onReceiveValue(String value) {
            result.success(value);
          }
        });
      } else {
        result.success(null);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  @Override
  public void clearFocus() {
    try {
      if (webView != null) {
        webView.clearFocus();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean requestFocus(@Nullable Long direction, @Nullable Map<String, Object> previouslyFocusedRectMap) {
    try {
      if (webView == null) {
        return false;
      }
      InAppWebViewRect previouslyFocusedRect = InAppWebViewRect.fromMap(previouslyFocusedRectMap);
      if (direction != null && previouslyFocusedRect != null) {
        return webView.requestFocus(direction.intValue(), previouslyFocusedRect.toRect());
      } else if (direction != null) {
        return webView.requestFocus(direction.intValue());
      }
      return webView.requestFocus();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void showInputMethod() {
    try {
      if (webView != null) {
        webView.showInputMethod();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void hideInputMethod() {
    try {
      if (webView != null) {
        webView.hideInputMethod();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @NonNull
  @Override
  public Boolean isInFullscreen() {
    try {
      return (webView != null) && webView.isInFullscreen();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public Map<String, Object> getSettings() {
    try {
      if (webView != null && webView.getInAppBrowserDelegate() instanceof InAppBrowserActivity) {
        InAppBrowserActivity inAppBrowserActivity = (InAppBrowserActivity) webView.getInAppBrowserDelegate();
        return inAppBrowserActivity.getCustomSettingsMap();
      }
      return (webView != null) ? webView.getCustomSettingsMap() : null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void setSettings(@NonNull Map<String, Object> settings) {
    try {
      if (webView != null && webView.getInAppBrowserDelegate() instanceof InAppBrowserActivity) {
        InAppBrowserActivity inAppBrowserActivity = (InAppBrowserActivity) webView.getInAppBrowserDelegate();
        InAppBrowserSettings inAppBrowserSettings = new InAppBrowserSettings();
        HashMap<String, Object> inAppBrowserSettingsMap = PigeonValues.restoreMap(settings);
        inAppBrowserSettings.parse(inAppBrowserSettingsMap);
        inAppBrowserActivity.setSettings(inAppBrowserSettings, inAppBrowserSettingsMap);
      } else if (webView != null) {
        InAppWebViewSettings inAppWebViewSettings = new InAppWebViewSettings();
        HashMap<String, Object> inAppWebViewSettingsMap = PigeonValues.restoreMap(settings);
        inAppWebViewSettings.parse(inAppWebViewSettingsMap);
        webView.setSettings(inAppWebViewSettings, inAppWebViewSettingsMap);
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void startSafeBrowsing(@NonNull final InAppWebViewApi.Result<Boolean> result) {
    try {
      if (webView != null && WebViewFeature.isFeatureSupported(WebViewFeature.START_SAFE_BROWSING)) {
        WebViewCompat.startSafeBrowsing(webView.getContext(), new ValueCallback<Boolean>() {
          @Override
          public void onReceiveValue(Boolean success) {
            result.success(success);
          }
        });
      } else {
        result.success(false);
      }
    } catch (RuntimeException e) {
      result.error(asFlutterError(e));
    }
  }

  /**
   * @deprecated Use {@link FindInteractionController#onFindResultReceived} instead.
   */
  @Deprecated
  public void onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, boolean isDoneCounting) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("activeMatchOrdinal", activeMatchOrdinal);
    obj.put("numberOfMatches", numberOfMatches);
    obj.put("isDoneCounting", isDoneCounting);
    channel.invokeMethod("onFindResultReceived", obj);
  }

  public void onLongPressHitTestResult(HitTestResult hitTestResult) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    channel.invokeMethod("onLongPressHitTestResult", hitTestResult.toMap());
  }

  public void onScrollChanged(int x, int y) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("x", x);
    obj.put("y", y);
    channel.invokeMethod("onScrollChanged", obj);
  }

  public void onDownloadStarting(DownloadStartRequest downloadStartRequest) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    channel.invokeMethod("onDownloadStarting", downloadStartRequest.toMap());
  }

  public void onCreateContextMenu(HitTestResult hitTestResult) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    channel.invokeMethod("onCreateContextMenu", hitTestResult.toMap());
  }

  public void onOverScrolled(int scrollX, int scrollY, boolean clampedX, boolean clampedY) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("x", scrollX);
    obj.put("y", scrollY);
    obj.put("clampedX", clampedX);
    obj.put("clampedY", clampedY);
    channel.invokeMethod("onOverScrolled", obj);
  }

  public void onContextMenuActionItemClicked(int itemId, String itemTitle) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("id", itemId);
    obj.put("androidId", itemId);
    obj.put("iosId", null);
    obj.put("title", itemTitle);
    channel.invokeMethod("onContextMenuActionItemClicked", obj);
  }

  public void onHideContextMenu() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onHideContextMenu", obj);
  }

  public void onEnterFullscreen() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onEnterFullscreen", obj);
  }

  public void onExitFullscreen() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onExitFullscreen", obj);
  }

  public static class JsAlertCallback extends BaseCallbackResultImpl<JsAlertResponse> {
    @Nullable
    @Override
    public JsAlertResponse decodeResult(@Nullable Object obj) {
      return JsAlertResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onJsAlert(String url, String message, Boolean isMainFrame, @NonNull JsAlertCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("message", message);
    obj.put("isMainFrame", isMainFrame);
    channel.invokeMethod("onJsAlert", obj, callback);
  }

  public static class JsConfirmCallback extends BaseCallbackResultImpl<JsConfirmResponse> {
    @Nullable
    @Override
    public JsConfirmResponse decodeResult(@Nullable Object obj) {
      return JsConfirmResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onJsConfirm(String url, String message, Boolean isMainFrame, @NonNull JsConfirmCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("message", message);
    obj.put("isMainFrame", isMainFrame);
    channel.invokeMethod("onJsConfirm", obj, callback);
  }

  public static class JsPromptCallback extends BaseCallbackResultImpl<JsPromptResponse> {
    @Nullable
    @Override
    public JsPromptResponse decodeResult(@Nullable Object obj) {
      return JsPromptResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onJsPrompt(String url, String message, String defaultValue, Boolean isMainFrame, @NonNull JsPromptCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("message", message);
    obj.put("defaultValue", defaultValue);
    obj.put("isMainFrame", isMainFrame);
    channel.invokeMethod("onJsPrompt", obj, callback);
  }

  public static class JsBeforeUnloadCallback extends BaseCallbackResultImpl<JsBeforeUnloadResponse> {
    @Nullable
    @Override
    public JsBeforeUnloadResponse decodeResult(@Nullable Object obj) {
      return JsBeforeUnloadResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onJsBeforeUnload(String url, String message, @NonNull JsBeforeUnloadCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("message", message);
    channel.invokeMethod("onJsBeforeUnload", obj, callback);
  }

  public static class CreateWindowCallback extends BaseCallbackResultImpl<Boolean> {
    @Nullable
    @Override
    public Boolean decodeResult(@Nullable Object obj) {
      return (obj instanceof Boolean) && (boolean) obj;
    }
  }

  public void onCreateWindow(CreateWindowAction createWindowAction, @NonNull CreateWindowCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("onCreateWindow", createWindowAction.toMap(), callback);
  }

  public void onCloseWindow() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onCloseWindow", obj);
  }

  public static class GeolocationPermissionsShowPromptCallback extends BaseCallbackResultImpl<GeolocationPermissionShowPromptResponse> {
    @Nullable
    @Override
    public GeolocationPermissionShowPromptResponse decodeResult(@Nullable Object obj) {
      return GeolocationPermissionShowPromptResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onGeolocationPermissionsShowPrompt(String origin, @NonNull GeolocationPermissionsShowPromptCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("origin", origin);
    channel.invokeMethod("onGeolocationPermissionsShowPrompt", obj, callback);
  }

  public void onGeolocationPermissionsHidePrompt() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onGeolocationPermissionsHidePrompt", obj);
  }

  public void onConsoleMessage(String message, int messageLevel) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("message", message);
    obj.put("messageLevel", messageLevel);
    channel.invokeMethod("onConsoleMessage", obj);
  }

  public void onProgressChanged(int progress) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("progress", progress);
    channel.invokeMethod("onProgressChanged", obj);
  }

  public void onTitleChanged(String title) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("title", title);
    channel.invokeMethod("onTitleChanged", obj);
  }

  public void onReceivedIcon(byte[] icon) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("icon", icon);
    channel.invokeMethod("onReceivedIcon", obj);
  }

  public void onReceivedTouchIconUrl(String url, boolean precomposed) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("precomposed", precomposed);
    channel.invokeMethod("onReceivedTouchIconUrl", obj);
  }

  public static class PermissionRequestCallback extends BaseCallbackResultImpl<PermissionResponse> {
    @Nullable
    @Override
    public PermissionResponse decodeResult(@Nullable Object obj) {
      return PermissionResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onPermissionRequest(String origin, List<String> resources, Object frame, @NonNull PermissionRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("origin", origin);
    obj.put("resources", resources);
    obj.put("frame", frame);
    channel.invokeMethod("onPermissionRequest", obj, callback);
  }

  public void onPermissionRequestCanceled(String origin, List<String> resources) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("origin", origin);
    obj.put("resources", resources);
    channel.invokeMethod("onPermissionRequestCanceled", obj);
  }

  public static class ShouldOverrideUrlLoadingCallback extends BaseCallbackResultImpl<NavigationActionPolicy> {
    @Nullable
    @Override
    public NavigationActionPolicy decodeResult(@Nullable Object obj) {
      Integer action = obj instanceof Integer ? (Integer) obj : NavigationActionPolicy.CANCEL.rawValue();
      return NavigationActionPolicy.fromValue(action);
    }
  }

  public void shouldOverrideUrlLoading(NavigationAction navigationAction, @NonNull ShouldOverrideUrlLoadingCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("shouldOverrideUrlLoading", navigationAction.toMap(), callback);
  }

  public void onLoadStart(String url) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onLoadStart", obj);
  }

  public void onLoadStop(String url) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onLoadStop", obj);
  }

  public void onUpdateVisitedHistory(String url, boolean isReload) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("isReload", isReload);
    channel.invokeMethod("onUpdateVisitedHistory", obj);
  }

  public void onReceivedError(WebResourceRequestExt request, WebResourceErrorExt error) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("request", request.toMap());
    obj.put("error", error.toMap());
    channel.invokeMethod("onReceivedError", obj);
  }

  public void onReceivedHttpError(WebResourceRequestExt request, WebResourceResponseExt errorResponse) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("request", request.toMap());
    obj.put("errorResponse", errorResponse.toMap());
    channel.invokeMethod("onReceivedHttpError", obj);
  }

  public static class ReceivedHttpAuthRequestCallback extends BaseCallbackResultImpl<HttpAuthResponse> {
    @Nullable
    @Override
    public HttpAuthResponse decodeResult(@Nullable Object obj) {
      return HttpAuthResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onReceivedHttpAuthRequest(HttpAuthenticationChallenge challenge, @NonNull ReceivedHttpAuthRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("onReceivedHttpAuthRequest", challenge.toMap(), callback);
  }

  public static class ReceivedServerTrustAuthRequestCallback extends BaseCallbackResultImpl<ServerTrustAuthResponse> {
    @Nullable
    @Override
    public ServerTrustAuthResponse decodeResult(@Nullable Object obj) {
      return ServerTrustAuthResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onReceivedServerTrustAuthRequest(ServerTrustChallenge challenge, @NonNull ReceivedServerTrustAuthRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("onReceivedServerTrustAuthRequest", challenge.toMap(), callback);
  }

  public static class ReceivedClientCertRequestCallback extends BaseCallbackResultImpl<ClientCertResponse> {
    @Nullable
    @Override
    public ClientCertResponse decodeResult(@Nullable Object obj) {
      return ClientCertResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onReceivedClientCertRequest(ClientCertChallenge challenge, @NonNull ReceivedClientCertRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("onReceivedClientCertRequest", challenge.toMap(), callback);
  }

  public void onZoomScaleChanged(float oldScale, float newScale) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("oldScale", oldScale);
    obj.put("newScale", newScale);
    channel.invokeMethod("onZoomScaleChanged", obj);
  }

  public static class SafeBrowsingHitCallback extends BaseCallbackResultImpl<SafeBrowsingResponse> {
    @Nullable
    @Override
    public SafeBrowsingResponse decodeResult(@Nullable Object obj) {
      return SafeBrowsingResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onSafeBrowsingHit(String url, int threatType, @NonNull SafeBrowsingHitCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("threatType", threatType);
    channel.invokeMethod("onSafeBrowsingHit", obj, callback);
  }

  public static class FormResubmissionCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Integer ? (Integer) obj : null;
    }
  }

  public void onFormResubmission(String url, @NonNull FormResubmissionCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onFormResubmission", obj, callback);
  }

  public void onPageCommitVisible(String url) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onPageCommitVisible", obj);
  }

  public void onRenderProcessGone(boolean didCrash, int rendererPriorityAtExit) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("didCrash", didCrash);
    obj.put("rendererPriorityAtExit", rendererPriorityAtExit);
    channel.invokeMethod("onRenderProcessGone", obj);
  }

  public void onReceivedLoginRequest(String realm, String account, String args) {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    obj.put("realm", realm);
    obj.put("account", account);
    obj.put("args", args);
    channel.invokeMethod("onReceivedLoginRequest", obj);
  }

  public static class LoadResourceWithCustomSchemeCallback extends BaseCallbackResultImpl<CustomSchemeResponse> {
    @Nullable
    @Override
    public CustomSchemeResponse decodeResult(@Nullable Object obj) {
      return CustomSchemeResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onLoadResourceWithCustomScheme(WebResourceRequestExt request, @NonNull LoadResourceWithCustomSchemeCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("request", request.toMap());
    channel.invokeMethod("onLoadResourceWithCustomScheme", obj, callback);
  }

  public static class SyncLoadResourceWithCustomSchemeCallback extends SyncBaseCallbackResultImpl<CustomSchemeResponse> {
    @Nullable
    @Override
    public CustomSchemeResponse decodeResult(@Nullable Object obj) {
      return (new LoadResourceWithCustomSchemeCallback()).decodeResult(obj);
    }
  }

  @Nullable
  public CustomSchemeResponse onLoadResourceWithCustomScheme(WebResourceRequestExt request) throws InterruptedException {
    MethodChannel channel = getChannel();
    if (channel == null) return null;
    final Map<String, Object> obj = new HashMap<>();
    obj.put("request", request.toMap());
    final SyncLoadResourceWithCustomSchemeCallback callback = new SyncLoadResourceWithCustomSchemeCallback();
    return Util.invokeMethodAndWaitResult(channel, "onLoadResourceWithCustomScheme", obj, callback);
  }

  public static class ShouldInterceptRequestCallback extends BaseCallbackResultImpl<WebResourceResponseExt> {
    @Nullable
    @Override
    public WebResourceResponseExt decodeResult(@Nullable Object obj) {
      return WebResourceResponseExt.fromMap((Map<String, Object>) obj);
    }
  }

  public void shouldInterceptRequest(WebResourceRequestExt request, @NonNull ShouldInterceptRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("shouldInterceptRequest", request.toMap(), callback);
  }

  public static class SyncShouldInterceptRequestCallback extends SyncBaseCallbackResultImpl<WebResourceResponseExt> {
    @Nullable
    @Override
    public WebResourceResponseExt decodeResult(@Nullable Object obj) {
      return (new ShouldInterceptRequestCallback()).decodeResult(obj);
    }
  }

  @Nullable
  public WebResourceResponseExt shouldInterceptRequest(WebResourceRequestExt request) throws InterruptedException {
    MethodChannel channel = getChannel();
    if (channel == null) return null;
    final SyncShouldInterceptRequestCallback callback = new SyncShouldInterceptRequestCallback();
    return Util.invokeMethodAndWaitResult(channel, "shouldInterceptRequest", request.toMap(), callback);
  }

  public static class RenderProcessUnresponsiveCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Integer ? (Integer) obj : null;
    }
  }

  public void onRenderProcessUnresponsive(String url, @NonNull RenderProcessUnresponsiveCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onRenderProcessUnresponsive", obj, callback);
  }

  public static class RenderProcessResponsiveCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Integer ? (Integer) obj : null;
    }
  }

  public void onRenderProcessResponsive(String url, @NonNull RenderProcessResponsiveCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    channel.invokeMethod("onRenderProcessResponsive", obj, callback);
  }

  public static class CallJsHandlerCallback extends BaseCallbackResultImpl<Object> {
    @Nullable
    @Override
    public Object decodeResult(@Nullable Object obj) {
      return obj;
    }
  }

  public void onCallJsHandler(String handlerName, JavaScriptHandlerFunctionData data, @NonNull CallJsHandlerCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("handlerName", handlerName);
    obj.put("data", data.toMap());
    channel.invokeMethod("onCallJsHandler", obj, callback);
  }

  public static class PrintRequestCallback extends BaseCallbackResultImpl<Boolean> {
    @Nullable
    @Override
    public Boolean decodeResult(@Nullable Object obj) {
      return (obj instanceof Boolean) && (boolean) obj;
    }
  }

  public void onPrintRequest(String url, String printJobId, @NonNull PrintRequestCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    Map<String, Object> obj = new HashMap<>();
    obj.put("url", url);
    obj.put("printJobId", printJobId);
    channel.invokeMethod("onPrintRequest", obj, callback);
  }

  public void onRequestFocus() {
    MethodChannel channel = getChannel();
    if (channel == null) return;
    Map<String, Object> obj = new HashMap<>();
    channel.invokeMethod("onRequestFocus", obj);
  }

  public static class ShowFileChooserCallback extends BaseCallbackResultImpl<ShowFileChooserResponse> {
    @Nullable
    @Override
    public ShowFileChooserResponse decodeResult(@Nullable Object obj) {
      return ShowFileChooserResponse.fromMap((Map<String, Object>) obj);
    }
  }

  public void onShowFileChooser(ShowFileChooserRequest request, @NonNull ShowFileChooserCallback callback) {
    MethodChannel channel = getChannel();
    if (channel == null) {
      callback.defaultBehaviour(null);
      return;
    }
    channel.invokeMethod("onShowFileChooser", request.toMap(), callback);
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      InAppWebViewApi.InAppWebViewHostApi.setUp(messenger, messageChannelSuffix, null);
      messenger = null;
    }
    super.dispose();
    webView = null;
  }
}
