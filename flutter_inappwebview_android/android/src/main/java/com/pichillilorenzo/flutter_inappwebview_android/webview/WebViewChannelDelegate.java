// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.webview;

import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.webkit.ValueCallback;
import android.webkit.WebView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.WebMessageCompat;
import androidx.webkit.WebMessagePortCompat;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.find_interaction.FindInteractionController;
import com.pichillilorenzo.flutter_inappwebview_android.in_app_browser.InAppBrowserActivity;
import com.pichillilorenzo.flutter_inappwebview_android.in_app_browser.InAppBrowserSettings;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.InAppWebViewApi;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PigeonValues;
import com.pichillilorenzo.flutter_inappwebview_android.print_job.PrintJobSettings;
import com.pichillilorenzo.flutter_inappwebview_android.types.BaseCallbackResultImpl;
import com.pichillilorenzo.flutter_inappwebview_android.types.ClientCertChallenge;
import com.pichillilorenzo.flutter_inappwebview_android.types.ClientCertResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.ContentWorld;
import com.pichillilorenzo.flutter_inappwebview_android.types.CreateWindowAction;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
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
import com.pichillilorenzo.flutter_inappwebview_android.types.SslErrorExt;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;
import com.pichillilorenzo.flutter_inappwebview_android.types.SyncBaseCallbackResultImpl;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLRequest;
import com.pichillilorenzo.flutter_inappwebview_android.types.UserScript;
import com.pichillilorenzo.flutter_inappwebview_android.types.UserScriptInjectionTime;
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
import java.security.Principal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

/**
 * Channel delegate of one WebView. All the commands are handled through
 * {@link InAppWebViewApi.InAppWebViewHostApi}, registered with the suffix that Dart uses
 * ({@code flutter_inappwebview_<id>} or {@code flutter_inappbrowser_<id>}). All the events go
 * through {@link InAppWebViewApi.InAppWebViewFlutterApi} with the same suffix; the request
 * interception events block the calling thread until Dart answers.
 */
public class WebViewChannelDelegate implements InAppWebViewApi.InAppWebViewHostApi, Disposable {
  static final String LOG_TAG = "WebViewChannelDelegate";

  @Nullable
  private InAppWebView webView;
  @Nullable
  private BinaryMessenger messenger;
  @NonNull
  private final String messageChannelSuffix;
  @Nullable
  private InAppWebViewApi.InAppWebViewFlutterApi flutterApi;

  /** Logs a failed notification event; none of them waits for a reply. */
  private static final class EventResult implements InAppWebViewApi.VoidResult {
    @NonNull
    private final String event;

    EventResult(@NonNull String event) {
      this.event = event;
    }

    @Override
    public void success() {
    }

    @Override
    public void error(@NonNull Throwable error) {
      // No Dart handler yet (e.g. a popup WebView loading before its controller
      // exists) or already gone: the old channel dropped these silently.
      if (error instanceof InAppWebViewApi.FlutterError
          && "channel-error".equals(((InAppWebViewApi.FlutterError) error).code)) {
        Log.d(LOG_TAG, event + " dropped: no Dart handler");
        return;
      }
      Log.e(LOG_TAG, event + " failed", error);
    }
  }

  /**
   * Hands the typed reply of a Dart event to a legacy callback, whose {@code decodeResult} converts
   * it, and keeps the old channel semantics: a Dart side without a handler ({@code channel-error},
   * what a removed channel handler used to report as {@code notImplemented}) runs the default
   * behaviour, and any other failure goes to {@code error}, as the old channel error reply did.
   */
  private static final class ReplyResult<T> implements InAppWebViewApi.NullableResult<T> {
    @NonNull
    private final BaseCallbackResultImpl<?> callback;

    ReplyResult(@NonNull BaseCallbackResultImpl<?> callback) {
      this.callback = callback;
    }

    @Override
    public void success(@Nullable T result) {
      callback.success(result);
    }

    @Override
    public void error(@NonNull Throwable error) {
      if (error instanceof InAppWebViewApi.FlutterError) {
        InAppWebViewApi.FlutterError flutterError = (InAppWebViewApi.FlutterError) error;
        if ("channel-error".equals(flutterError.code)) {
          callback.notImplemented();
        } else {
          callback.error(flutterError.code, flutterError.getMessage(), flutterError.details);
        }
      } else {
        callback.error("error", error.getMessage(), null);
      }
    }
  }

  @Nullable
  private static Integer toInteger(@Nullable Long value) {
    return value == null ? null : Integer.valueOf(value.intValue());
  }

  @Nullable
  private static Long toLong(@Nullable Object value) {
    return value == null ? null : Long.valueOf(((Number) value).longValue());
  }

  @Nullable
  private static ContentWorld toContentWorld(@Nullable InAppWebViewApi.AndroidContentWorld contentWorld) {
    return contentWorld == null ? null : ContentWorld.world(contentWorld.getName());
  }

  @NonNull
  private static UserScript toUserScript(@NonNull InAppWebViewApi.AndroidUserScript userScript) {
    return new UserScript(
            userScript.getGroupName(),
            userScript.getSource(),
            UserScriptInjectionTime.fromValue(userScript.getInjectionTime().intValue()),
            toContentWorld(userScript.getContentWorld()),
            new HashSet<>(userScript.getAllowedOriginRules()),
            userScript.getForMainFrameOnly());
  }

  /** The legacy map that {@code InAppWebView.injectJavascriptFileFromUrl} reads. */
  @Nullable
  private static Map<String, Object> toMap(@Nullable InAppWebViewApi.AndroidScriptHtmlTagAttributes attributes) {
    if (attributes == null) {
      return null;
    }
    Map<String, Object> map = new HashMap<>();
    map.put("async", attributes.getAsync());
    map.put("crossOrigin", attributes.getCrossOrigin());
    map.put("defer", attributes.getDefer());
    map.put("id", attributes.getId());
    map.put("integrity", attributes.getIntegrity());
    map.put("noModule", attributes.getNoModule());
    map.put("nonce", attributes.getNonce());
    map.put("referrerPolicy", attributes.getReferrerPolicy());
    map.put("type", attributes.getType());
    return map;
  }

  /** The legacy map that {@code InAppWebView.injectCSSFileFromUrl} reads. */
  @Nullable
  private static Map<String, Object> toMap(@Nullable InAppWebViewApi.AndroidCSSLinkHtmlTagAttributes attributes) {
    if (attributes == null) {
      return null;
    }
    Map<String, Object> map = new HashMap<>();
    map.put("alternate", attributes.getAlternate());
    map.put("crossOrigin", attributes.getCrossOrigin());
    map.put("disabled", attributes.getDisabled());
    map.put("id", attributes.getId());
    map.put("integrity", attributes.getIntegrity());
    map.put("media", attributes.getMedia());
    map.put("referrerPolicy", attributes.getReferrerPolicy());
    map.put("title", attributes.getTitle());
    return map;
  }

  /**
   * The legacy map that {@code InAppWebView.contextMenu} holds (the platform view creation params
   * use the same shape): int ids, the settings map that {@code ContextMenuSettings.parse} reads.
   */
  @Nullable
  private static Map<String, Object> toMap(@Nullable InAppWebViewApi.AndroidContextMenu contextMenu) {
    if (contextMenu == null) {
      return null;
    }
    List<Map<String, Object>> menuItems = new ArrayList<>();
    for (InAppWebViewApi.AndroidContextMenuItem item : contextMenu.getMenuItems()) {
      Map<String, Object> itemMap = new HashMap<>();
      itemMap.put("id", Integer.valueOf(item.getId().intValue()));
      itemMap.put("title", item.getTitle());
      itemMap.put("androidId", toInteger(item.getAndroidId()));
      itemMap.put("iosId", item.getIosId());
      menuItems.add(itemMap);
    }
    Map<String, Object> settings = null;
    if (contextMenu.getSettings() != null) {
      settings = new HashMap<>();
      settings.put("hideDefaultSystemContextMenuItems",
              contextMenu.getSettings().getHideDefaultSystemContextMenuItems());
    }
    Map<String, Object> map = new HashMap<>();
    map.put("menuItems", menuItems);
    map.put("settings", settings);
    return map;
  }

  /** The legacy map that {@code InAppWebView.takeScreenshot} reads (int quality, double rect). */
  @Nullable
  private static Map<String, Object> toMap(@Nullable InAppWebViewApi.AndroidScreenshotConfiguration configuration) {
    if (configuration == null) {
      return null;
    }
    Map<String, Object> rect = null;
    if (configuration.getRect() != null) {
      rect = new HashMap<>();
      rect.put("x", configuration.getRect().getX());
      rect.put("y", configuration.getRect().getY());
      rect.put("width", configuration.getRect().getWidth());
      rect.put("height", configuration.getRect().getHeight());
    }
    Map<String, Object> map = new HashMap<>();
    map.put("rect", rect);
    map.put("snapshotWidth", configuration.getSnapshotWidth());
    map.put("compressFormat", configuration.getCompressFormat());
    map.put("quality", Integer.valueOf(configuration.getQuality().intValue()));
    map.put("afterScreenUpdates", configuration.getAfterScreenUpdates());
    return map;
  }

  @Nullable
  private static InAppWebViewApi.AndroidSslCertificateDName toDName(@Nullable Map<String, Object> map) {
    if (map == null) {
      return null;
    }
    return new InAppWebViewApi.AndroidSslCertificateDName.Builder()
            .setCName((String) map.get("CName"))
            .setDName((String) map.get("DName"))
            .setOName((String) map.get("OName"))
            .setUName((String) map.get("UName"))
            .build();
  }

  /** The typed {@code SslCertificate} built from the map of {@code SslCertificateExt.toMap}. */
  @Nullable
  @SuppressWarnings("unchecked")
  private static InAppWebViewApi.AndroidSslCertificate toSslCertificate(@Nullable Map<String, Object> map) {
    if (map == null) {
      return null;
    }
    return new InAppWebViewApi.AndroidSslCertificate.Builder()
            .setIssuedBy(toDName((Map<String, Object>) map.get("issuedBy")))
            .setIssuedTo(toDName((Map<String, Object>) map.get("issuedTo")))
            .setValidNotAfterDate(toLong(map.get("validNotAfterDate")))
            .setValidNotBeforeDate(toLong(map.get("validNotBeforeDate")))
            .setX509Certificate((byte[]) map.get("x509Certificate"))
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidWebResourceRequest toApi(@NonNull WebResourceRequestExt request) {
    return new InAppWebViewApi.AndroidWebResourceRequest.Builder()
            .setUrl(request.getUrl())
            .setHeaders(request.getHeaders())
            .setIsRedirect(request.isRedirect())
            .setHasGesture(request.isHasGesture())
            .setIsForMainFrame(request.isForMainFrame())
            .setMethod(request.getMethod())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidWebResourceResponse toApi(@NonNull WebResourceResponseExt response) {
    return new InAppWebViewApi.AndroidWebResourceResponse.Builder()
            .setContentType(response.getContentType())
            .setContentEncoding(response.getContentEncoding())
            .setStatusCode(toLong(response.getStatusCode()))
            .setReasonPhrase(response.getReasonPhrase())
            .setHeaders(response.getHeaders())
            .setData(response.getData())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidURLRequest toApi(@NonNull URLRequest request) {
    return new InAppWebViewApi.AndroidURLRequest.Builder()
            .setUrl(request.getUrl())
            .setMethod(request.getMethod())
            .setBody(request.getBody())
            .setHeaders(request.getHeaders())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidDownloadStartRequest toApi(@NonNull DownloadStartRequest request) {
    return new InAppWebViewApi.AndroidDownloadStartRequest.Builder()
            .setUrl(request.getUrl())
            .setUserAgent(request.getUserAgent())
            .setContentDisposition(request.getContentDisposition())
            .setMimeType(request.getMimeType())
            .setContentLength(Long.valueOf(request.getContentLength()))
            .setSuggestedFilename(request.getSuggestedFilename())
            .setTextEncodingName(request.getTextEncodingName())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidNavigationAction toApi(@NonNull NavigationAction action) {
    return new InAppWebViewApi.AndroidNavigationAction.Builder()
            .setRequest(toApi(action.getRequest()))
            .setIsForMainFrame(action.isForMainFrame())
            .setHasGesture(action.isHasGesture())
            .setIsRedirect(action.isRedirect())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidCreateWindowAction toApi(@NonNull CreateWindowAction action) {
    return new InAppWebViewApi.AndroidCreateWindowAction.Builder()
            .setRequest(toApi(action.getRequest()))
            .setIsForMainFrame(action.isForMainFrame())
            .setHasGesture(action.isHasGesture())
            .setIsRedirect(action.isRedirect())
            .setWindowId(Long.valueOf(action.getWindowId()))
            .setIsDialog(action.isDialog())
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidURLProtectionSpace toApi(@NonNull URLProtectionSpace protectionSpace) {
    InAppWebViewApi.AndroidSslError sslError = null;
    Map<String, Object> sslErrorMap = SslErrorExt.toMap(protectionSpace.getSslError());
    if (sslErrorMap != null) {
      sslError = new InAppWebViewApi.AndroidSslError.Builder()
              .setCode(toLong(sslErrorMap.get("code")))
              .setMessage((String) sslErrorMap.get("message"))
              .build();
    }
    return new InAppWebViewApi.AndroidURLProtectionSpace.Builder()
            .setHost(protectionSpace.getHost())
            .setProtocol(protectionSpace.getProtocol())
            .setRealm(protectionSpace.getRealm())
            .setPort(toLong(protectionSpace.getPortOrNull()))
            .setSslCertificate(toSslCertificate(SslCertificateExt.toMap(protectionSpace.getSslCertificate())))
            .setSslError(sslError)
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidHttpAuthenticationChallenge toApi(@NonNull HttpAuthenticationChallenge challenge) {
    InAppWebViewApi.AndroidURLCredential proposedCredential = null;
    if (challenge.getProposedCredential() != null) {
      proposedCredential = new InAppWebViewApi.AndroidURLCredential.Builder()
              .setUsername(challenge.getProposedCredential().getUsername())
              .setPassword(challenge.getProposedCredential().getPassword())
              .build();
    }
    return new InAppWebViewApi.AndroidHttpAuthenticationChallenge.Builder()
            .setProtectionSpace(toApi(challenge.getProtectionSpace()))
            .setPreviousFailureCount(Long.valueOf(challenge.getPreviousFailureCount()))
            .setProposedCredential(proposedCredential)
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidServerTrustChallenge toApi(@NonNull ServerTrustChallenge challenge) {
    return new InAppWebViewApi.AndroidServerTrustChallenge.Builder()
            .setProtectionSpace(toApi(challenge.getProtectionSpace()))
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidClientCertChallenge toApi(@NonNull ClientCertChallenge challenge) {
    List<String> principals = null;
    if (challenge.getPrincipals() != null) {
      principals = new ArrayList<>();
      for (Principal principal : challenge.getPrincipals()) {
        principals.add(principal.getName());
      }
    }
    return new InAppWebViewApi.AndroidClientCertChallenge.Builder()
            .setProtectionSpace(toApi(challenge.getProtectionSpace()))
            .setPrincipals(principals)
            .setKeyTypes(challenge.getKeyTypes() != null ? Arrays.asList(challenge.getKeyTypes()) : null)
            .build();
  }

  @NonNull
  private static InAppWebViewApi.AndroidShowFileChooserRequest toApi(@NonNull ShowFileChooserRequest request) {
    return new InAppWebViewApi.AndroidShowFileChooserRequest.Builder()
            .setMode(Long.valueOf(request.getMode()))
            .setAcceptTypes(request.getAcceptTypes())
            .setIsCaptureEnabled(request.isCaptureEnabled())
            .setTitle(request.getTitle())
            .setFilenameHint(request.getFilenameHint())
            .build();
  }

  public WebViewChannelDelegate(@NonNull InAppWebView webView, @NonNull BinaryMessenger messenger,
                                @NonNull String messageChannelSuffix) {
    this.webView = webView;
    this.messenger = messenger;
    this.messageChannelSuffix = messageChannelSuffix;
    InAppWebViewApi.InAppWebViewHostApi.setUp(messenger, messageChannelSuffix, this);
    this.flutterApi = new InAppWebViewApi.InAppWebViewFlutterApi(messenger, messageChannelSuffix);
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
  @SuppressWarnings("unchecked")
  public InAppWebViewApi.AndroidWebHistory getCopyBackForwardList() {
    try {
      if (webView == null) {
        return null;
      }
      Map<String, Object> map = webView.getCopyBackForwardList();
      List<InAppWebViewApi.AndroidWebHistoryItem> items = new ArrayList<>();
      List<Map<String, Object>> itemMaps = (List<Map<String, Object>>) map.get("list");
      if (itemMaps != null) {
        for (Map<String, Object> itemMap : itemMaps) {
          items.add(new InAppWebViewApi.AndroidWebHistoryItem.Builder()
                  .setIndex(toLong(itemMap.get("index")))
                  .setOffset(toLong(itemMap.get("offset")))
                  .setOriginalUrl((String) itemMap.get("originalUrl"))
                  .setTitle((String) itemMap.get("title"))
                  .setUrl((String) itemMap.get("url"))
                  .build());
        }
      }
      return new InAppWebViewApi.AndroidWebHistory.Builder()
              .setList(items)
              .setCurrentIndex(toLong(map.get("currentIndex")))
              .build();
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
  public InAppWebViewApi.AndroidSslCertificate getCertificate() {
    try {
      if (webView == null) {
        return null;
      }
      return toSslCertificate(SslCertificateExt.toMap(webView.getCertificate()));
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
  public void evaluateJavascript(@NonNull String source, @Nullable InAppWebViewApi.AndroidContentWorld contentWorld,
                                 @NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null) {
        webView.evaluateJavascript(source, toContentWorld(contentWorld), new ValueCallback<String>() {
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
                                  @Nullable InAppWebViewApi.AndroidContentWorld contentWorld,
                                  @NonNull final InAppWebViewApi.NullableResult<String> result) {
    try {
      if (webView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
        // The arguments stay an untyped map (the app's own values): restore the ints.
        webView.callAsyncJavaScript(functionBody, PigeonValues.restoreMap(arguments),
                toContentWorld(contentWorld), new ValueCallback<String>() {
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
                                          @Nullable InAppWebViewApi.AndroidScriptHtmlTagAttributes scriptHtmlTagAttributes) {
    try {
      if (webView != null) {
        webView.injectJavascriptFileFromUrl(urlFile, toMap(scriptHtmlTagAttributes));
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
                                   @Nullable InAppWebViewApi.AndroidCSSLinkHtmlTagAttributes cssLinkHtmlTagAttributes) {
    try {
      if (webView != null) {
        webView.injectCSSFileFromUrl(urlFile, toMap(cssLinkHtmlTagAttributes));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void addUserScript(@NonNull InAppWebViewApi.AndroidUserScript userScript) {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        webView.getUserContentController().addUserOnlyScript(toUserScript(userScript));
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void removeUserScript(@NonNull InAppWebViewApi.AndroidUserScript userScript, @NonNull Long index) {
    try {
      if (webView != null && webView.getUserContentController() != null) {
        UserScript script = toUserScript(userScript);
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
  public InAppWebViewApi.AndroidWebMessageChannelInfo createWebMessageChannel() {
    try {
      if (webView != null && webView instanceof InAppWebView
              && WebViewFeature.isFeatureSupported(WebViewFeature.CREATE_WEB_MESSAGE_CHANNEL)) {
        return new InAppWebViewApi.AndroidWebMessageChannelInfo.Builder()
                .setId(webView.createCompatWebMessageChannel().id)
                .build();
      }
      return null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void addWebMessageListener(@NonNull InAppWebViewApi.AndroidWebMessageListenerParams params) {
    try {
      if (webView != null) {
        WebMessageListener webMessageListener = new WebMessageListener(params.getId(), webView,
                webView.getPlugin().messenger, params.getJsObjectName(),
                new HashSet<>(params.getAllowedOriginRules()));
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
  public void postWebMessage(@NonNull InAppWebViewApi.AndroidWebMessage apiMessage, @NonNull String targetOrigin) {
    try {
      if (webView != null && WebViewFeature.isFeatureSupported(WebViewFeature.POST_WEB_MESSAGE)) {
        // The bytes for an array buffer, else the string, like the old map's "data".
        Object messageData = apiMessage.getArrayBuffer() != null ? apiMessage.getArrayBuffer() : apiMessage.getData();
        List<WebMessagePortCompatExt> messagePorts = null;
        if (!apiMessage.getPorts().isEmpty()) {
          messagePorts = new ArrayList<>();
          for (InAppWebViewApi.AndroidWebMessagePortRef portRef : apiMessage.getPorts()) {
            messagePorts.add(new WebMessagePortCompatExt(portRef.getIndex().intValue(), portRef.getWebMessageChannelId()));
          }
        }
        WebMessageCompatExt message = new WebMessageCompatExt(messageData, apiMessage.getType().intValue(), messagePorts);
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
  public void setContextMenu(@Nullable InAppWebViewApi.AndroidContextMenu contextMenu) {
    try {
      if (webView != null) {
        webView.setContextMenu(toMap(contextMenu));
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
  public void takeScreenshot(@Nullable InAppWebViewApi.AndroidScreenshotConfiguration screenshotConfiguration,
                             @NonNull final InAppWebViewApi.NullableResult<byte[]> result) {
    try {
      if (webView != null) {
        webView.takeScreenshot(toMap(screenshotConfiguration), new ValueCallback<byte[]>() {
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
  public Boolean requestFocus(@Nullable Long direction, @Nullable InAppWebViewApi.AndroidRect previouslyFocusedRectData) {
    try {
      if (webView == null) {
        return false;
      }
      InAppWebViewRect previouslyFocusedRect = previouslyFocusedRectData == null ? null
              : new InAppWebViewRect(previouslyFocusedRectData.getHeight(), previouslyFocusedRectData.getWidth(),
              previouslyFocusedRectData.getX(), previouslyFocusedRectData.getY());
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
    if (flutterApi == null) return;
    flutterApi.onFindResultReceived(Long.valueOf(activeMatchOrdinal), Long.valueOf(numberOfMatches),
            isDoneCounting, new EventResult("onFindResultReceived"));
  }

  public void onLongPressHitTestResult(HitTestResult hitTestResult) {
    if (flutterApi == null) return;
    flutterApi.onLongPressHitTestResult(new InAppWebViewApi.AndroidHitTestResult.Builder()
            .setType(Long.valueOf(hitTestResult.getType()))
            .setExtra(hitTestResult.getExtra())
            .build(), new EventResult("onLongPressHitTestResult"));
  }

  public void onScrollChanged(int x, int y) {
    if (flutterApi == null) return;
    flutterApi.onScrollChanged(Long.valueOf(x), Long.valueOf(y), new EventResult("onScrollChanged"));
  }

  public void onDownloadStarting(DownloadStartRequest downloadStartRequest) {
    if (flutterApi == null) return;
    flutterApi.onDownloadStarting(toApi(downloadStartRequest), new EventResult("onDownloadStarting"));
  }

  public void onCreateContextMenu(HitTestResult hitTestResult) {
    if (flutterApi == null) return;
    flutterApi.onCreateContextMenu(new InAppWebViewApi.AndroidHitTestResult.Builder()
            .setType(Long.valueOf(hitTestResult.getType()))
            .setExtra(hitTestResult.getExtra())
            .build(), new EventResult("onCreateContextMenu"));
  }

  public void onOverScrolled(int scrollX, int scrollY, boolean clampedX, boolean clampedY) {
    if (flutterApi == null) return;
    flutterApi.onOverScrolled(Long.valueOf(scrollX), Long.valueOf(scrollY), clampedX, clampedY,
            new EventResult("onOverScrolled"));
  }

  public void onContextMenuActionItemClicked(int itemId, String itemTitle) {
    if (flutterApi == null) return;
    flutterApi.onContextMenuActionItemClicked(Long.valueOf(itemId), Long.valueOf(itemId), itemTitle,
            new EventResult("onContextMenuActionItemClicked"));
  }

  public void onHideContextMenu() {
    if (flutterApi == null) return;
    flutterApi.onHideContextMenu(new EventResult("onHideContextMenu"));
  }

  public void onEnterFullscreen() {
    if (flutterApi == null) return;
    flutterApi.onEnterFullscreen(new EventResult("onEnterFullscreen"));
  }

  public void onExitFullscreen() {
    if (flutterApi == null) return;
    flutterApi.onExitFullscreen(new EventResult("onExitFullscreen"));
  }

  public static class JsAlertCallback extends BaseCallbackResultImpl<JsAlertResponse> {
    @Nullable
    @Override
    public JsAlertResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidJsAlertResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidJsAlertResponse response = (InAppWebViewApi.AndroidJsAlertResponse) obj;
      return new JsAlertResponse(response.getMessage(), response.getConfirmButtonTitle(),
              response.getHandledByClient(), toInteger(response.getAction()));
    }
  }

  public void onJsAlert(String url, String message, Boolean isMainFrame, @NonNull JsAlertCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onJsAlert(url, message, isMainFrame, new ReplyResult<InAppWebViewApi.AndroidJsAlertResponse>(callback));
  }

  public static class JsConfirmCallback extends BaseCallbackResultImpl<JsConfirmResponse> {
    @Nullable
    @Override
    public JsConfirmResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidJsConfirmResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidJsConfirmResponse response = (InAppWebViewApi.AndroidJsConfirmResponse) obj;
      return new JsConfirmResponse(response.getMessage(), response.getConfirmButtonTitle(),
              response.getCancelButtonTitle(), response.getHandledByClient(), toInteger(response.getAction()));
    }
  }

  public void onJsConfirm(String url, String message, Boolean isMainFrame, @NonNull JsConfirmCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onJsConfirm(url, message, isMainFrame, new ReplyResult<InAppWebViewApi.AndroidJsConfirmResponse>(callback));
  }

  public static class JsPromptCallback extends BaseCallbackResultImpl<JsPromptResponse> {
    @Nullable
    @Override
    public JsPromptResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidJsPromptResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidJsPromptResponse response = (InAppWebViewApi.AndroidJsPromptResponse) obj;
      return new JsPromptResponse(response.getMessage(), response.getDefaultValue(),
              response.getConfirmButtonTitle(), response.getCancelButtonTitle(), response.getHandledByClient(),
              response.getValue(), toInteger(response.getAction()));
    }
  }

  public void onJsPrompt(String url, String message, String defaultValue, Boolean isMainFrame, @NonNull JsPromptCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onJsPrompt(url, message, defaultValue, isMainFrame, new ReplyResult<InAppWebViewApi.AndroidJsPromptResponse>(callback));
  }

  public static class JsBeforeUnloadCallback extends BaseCallbackResultImpl<JsBeforeUnloadResponse> {
    @Nullable
    @Override
    public JsBeforeUnloadResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidJsBeforeUnloadResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidJsBeforeUnloadResponse response = (InAppWebViewApi.AndroidJsBeforeUnloadResponse) obj;
      return new JsBeforeUnloadResponse(response.getMessage(), response.getConfirmButtonTitle(),
              response.getCancelButtonTitle(), response.getHandledByClient(), toInteger(response.getAction()));
    }
  }

  public void onJsBeforeUnload(String url, String message, @NonNull JsBeforeUnloadCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onJsBeforeUnload(url, message, new ReplyResult<InAppWebViewApi.AndroidJsBeforeUnloadResponse>(callback));
  }

  public static class CreateWindowCallback extends BaseCallbackResultImpl<Boolean> {
    @Nullable
    @Override
    public Boolean decodeResult(@Nullable Object obj) {
      return (obj instanceof Boolean) && (boolean) obj;
    }
  }

  public void onCreateWindow(CreateWindowAction createWindowAction, @NonNull CreateWindowCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onCreateWindow(toApi(createWindowAction), new ReplyResult<Boolean>(callback));
  }

  public void onCloseWindow() {
    if (flutterApi == null) return;
    flutterApi.onCloseWindow(new EventResult("onCloseWindow"));
  }

  public static class GeolocationPermissionsShowPromptCallback extends BaseCallbackResultImpl<GeolocationPermissionShowPromptResponse> {
    @Nullable
    @Override
    public GeolocationPermissionShowPromptResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidGeolocationPermissionShowPromptResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidGeolocationPermissionShowPromptResponse response =
              (InAppWebViewApi.AndroidGeolocationPermissionShowPromptResponse) obj;
      return new GeolocationPermissionShowPromptResponse(response.getOrigin(), response.getAllow(),
              response.getRetain());
    }
  }

  public void onGeolocationPermissionsShowPrompt(String origin, @NonNull GeolocationPermissionsShowPromptCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onGeolocationPermissionsShowPrompt(origin,
            new ReplyResult<InAppWebViewApi.AndroidGeolocationPermissionShowPromptResponse>(callback));
  }

  public void onGeolocationPermissionsHidePrompt() {
    if (flutterApi == null) return;
    flutterApi.onGeolocationPermissionsHidePrompt(new EventResult("onGeolocationPermissionsHidePrompt"));
  }

  public void onConsoleMessage(String message, int messageLevel) {
    if (flutterApi == null) return;
    flutterApi.onConsoleMessage(message, Long.valueOf(messageLevel), new EventResult("onConsoleMessage"));
  }

  public void onProgressChanged(int progress) {
    if (flutterApi == null) return;
    flutterApi.onProgressChanged(Long.valueOf(progress), new EventResult("onProgressChanged"));
  }

  public void onTitleChanged(String title) {
    if (flutterApi == null) return;
    flutterApi.onTitleChanged(title, new EventResult("onTitleChanged"));
  }

  public void onReceivedIcon(byte[] icon) {
    if (flutterApi == null) return;
    flutterApi.onReceivedIcon(icon, new EventResult("onReceivedIcon"));
  }

  public void onReceivedTouchIconUrl(String url, boolean precomposed) {
    if (flutterApi == null) return;
    flutterApi.onReceivedTouchIconUrl(url, precomposed, new EventResult("onReceivedTouchIconUrl"));
  }

  public static class PermissionRequestCallback extends BaseCallbackResultImpl<PermissionResponse> {
    @Nullable
    @Override
    public PermissionResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidPermissionResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidPermissionResponse response = (InAppWebViewApi.AndroidPermissionResponse) obj;
      return new PermissionResponse(response.getResources(), toInteger(response.getAction()));
    }
  }

  /** Android never sent a frame with this event (the old {@code frame} argument was always null). */
  public void onPermissionRequest(String origin, List<String> resources, @NonNull PermissionRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onPermissionRequest(origin, resources,
            new ReplyResult<InAppWebViewApi.AndroidPermissionResponse>(callback));
  }

  public void onPermissionRequestCanceled(String origin, List<String> resources) {
    if (flutterApi == null) return;
    flutterApi.onPermissionRequestCanceled(origin, resources, new EventResult("onPermissionRequestCanceled"));
  }

  public static class ShouldOverrideUrlLoadingCallback extends BaseCallbackResultImpl<NavigationActionPolicy> {
    @Nullable
    @Override
    public NavigationActionPolicy decodeResult(@Nullable Object obj) {
      Integer action = obj instanceof Long ? Integer.valueOf(((Long) obj).intValue()) : NavigationActionPolicy.CANCEL.rawValue();
      return NavigationActionPolicy.fromValue(action);
    }
  }

  public void shouldOverrideUrlLoading(NavigationAction navigationAction, @NonNull ShouldOverrideUrlLoadingCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.shouldOverrideUrlLoading(toApi(navigationAction), new ReplyResult<Long>(callback));
  }

  public void onLoadStart(String url) {
    if (flutterApi == null) return;
    flutterApi.onLoadStart(url, new EventResult("onLoadStart"));
  }

  public void onLoadStop(String url) {
    if (flutterApi == null) return;
    flutterApi.onLoadStop(url, new EventResult("onLoadStop"));
  }

  public void onUpdateVisitedHistory(String url, boolean isReload) {
    if (flutterApi == null) return;
    flutterApi.onUpdateVisitedHistory(url, isReload, new EventResult("onUpdateVisitedHistory"));
  }

  public void onReceivedError(WebResourceRequestExt request, WebResourceErrorExt error) {
    if (flutterApi == null) return;
    flutterApi.onReceivedError(toApi(request), new InAppWebViewApi.AndroidWebResourceError.Builder()
            .setType(Long.valueOf(error.getType()))
            .setDescription(error.getDescription())
            .build(), new EventResult("onReceivedError"));
  }

  public void onReceivedHttpError(WebResourceRequestExt request, WebResourceResponseExt errorResponse) {
    if (flutterApi == null) return;
    flutterApi.onReceivedHttpError(toApi(request), toApi(errorResponse), new EventResult("onReceivedHttpError"));
  }

  public static class ReceivedHttpAuthRequestCallback extends BaseCallbackResultImpl<HttpAuthResponse> {
    @Nullable
    @Override
    public HttpAuthResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidHttpAuthResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidHttpAuthResponse response = (InAppWebViewApi.AndroidHttpAuthResponse) obj;
      return new HttpAuthResponse(response.getUsername(), response.getPassword(),
              response.getPermanentPersistence(), toInteger(response.getAction()));
    }
  }

  public void onReceivedHttpAuthRequest(HttpAuthenticationChallenge challenge, @NonNull ReceivedHttpAuthRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onReceivedHttpAuthRequest(toApi(challenge),
            new ReplyResult<InAppWebViewApi.AndroidHttpAuthResponse>(callback));
  }

  public static class ReceivedServerTrustAuthRequestCallback extends BaseCallbackResultImpl<ServerTrustAuthResponse> {
    @Nullable
    @Override
    public ServerTrustAuthResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidServerTrustAuthResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidServerTrustAuthResponse response = (InAppWebViewApi.AndroidServerTrustAuthResponse) obj;
      return new ServerTrustAuthResponse(toInteger(response.getAction()));
    }
  }

  public void onReceivedServerTrustAuthRequest(ServerTrustChallenge challenge, @NonNull ReceivedServerTrustAuthRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onReceivedServerTrustAuthRequest(toApi(challenge),
            new ReplyResult<InAppWebViewApi.AndroidServerTrustAuthResponse>(callback));
  }

  public static class ReceivedClientCertRequestCallback extends BaseCallbackResultImpl<ClientCertResponse> {
    @Nullable
    @Override
    public ClientCertResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidClientCertResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidClientCertResponse response = (InAppWebViewApi.AndroidClientCertResponse) obj;
      return new ClientCertResponse(response.getCertificatePath(), response.getCertificatePassword(),
              response.getKeyStoreType(), toInteger(response.getAction()));
    }
  }

  public void onReceivedClientCertRequest(ClientCertChallenge challenge, @NonNull ReceivedClientCertRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onReceivedClientCertRequest(toApi(challenge),
            new ReplyResult<InAppWebViewApi.AndroidClientCertResponse>(callback));
  }

  public void onZoomScaleChanged(float oldScale, float newScale) {
    if (flutterApi == null) return;
    flutterApi.onZoomScaleChanged((double) oldScale, (double) newScale, new EventResult("onZoomScaleChanged"));
  }

  public static class SafeBrowsingHitCallback extends BaseCallbackResultImpl<SafeBrowsingResponse> {
    @Nullable
    @Override
    public SafeBrowsingResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidSafeBrowsingResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidSafeBrowsingResponse response = (InAppWebViewApi.AndroidSafeBrowsingResponse) obj;
      return new SafeBrowsingResponse(response.getReport(), toInteger(response.getAction()));
    }
  }

  public void onSafeBrowsingHit(String url, int threatType, @NonNull SafeBrowsingHitCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onSafeBrowsingHit(url, Long.valueOf(threatType),
            new ReplyResult<InAppWebViewApi.AndroidSafeBrowsingResponse>(callback));
  }

  public static class FormResubmissionCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Long ? toInteger((Long) obj) : null;
    }
  }

  public void onFormResubmission(String url, @NonNull FormResubmissionCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onFormResubmission(url, new ReplyResult<Long>(callback));
  }

  public void onPageCommitVisible(String url) {
    if (flutterApi == null) return;
    flutterApi.onPageCommitVisible(url, new EventResult("onPageCommitVisible"));
  }

  public void onRenderProcessGone(boolean didCrash, int rendererPriorityAtExit) {
    if (flutterApi == null) return;
    flutterApi.onRenderProcessGone(didCrash, Long.valueOf(rendererPriorityAtExit),
            new EventResult("onRenderProcessGone"));
  }

  public void onReceivedLoginRequest(String realm, String account, String args) {
    if (flutterApi == null) return;
    flutterApi.onReceivedLoginRequest(realm, account, args, new EventResult("onReceivedLoginRequest"));
  }

  public static class LoadResourceWithCustomSchemeCallback extends BaseCallbackResultImpl<CustomSchemeResponse> {
    @Nullable
    @Override
    public CustomSchemeResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidCustomSchemeResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidCustomSchemeResponse response = (InAppWebViewApi.AndroidCustomSchemeResponse) obj;
      return new CustomSchemeResponse(response.getData(), response.getContentType(), response.getContentEncoding());
    }
  }

  public void onLoadResourceWithCustomScheme(WebResourceRequestExt request, @NonNull LoadResourceWithCustomSchemeCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onLoadResourceWithCustomScheme(toApi(request),
            new ReplyResult<InAppWebViewApi.AndroidCustomSchemeResponse>(callback));
  }

  public static class SyncLoadResourceWithCustomSchemeCallback extends SyncBaseCallbackResultImpl<CustomSchemeResponse> {
    @Nullable
    @Override
    public CustomSchemeResponse decodeResult(@Nullable Object obj) {
      return (new LoadResourceWithCustomSchemeCallback()).decodeResult(obj);
    }
  }

  /** Sends one event to Dart; used by {@link #invokeAndWaitResult}. */
  private interface EventSender<P> {
    void send(@NonNull InAppWebViewApi.InAppWebViewFlutterApi api, @NonNull InAppWebViewApi.NullableResult<P> result);
  }

  /**
   * Sends the event on the main thread and blocks the calling thread (the WebView IO thread) until
   * the reply arrives. A Dart error, a missing Dart handler or a null reply leaves the result of the
   * callback null, like the old channel did; an interrupted wait throws.
   */
  @Nullable
  private <T, P> T invokeAndWaitResult(@NonNull final SyncBaseCallbackResultImpl<T> callback,
                                       @NonNull final EventSender<P> sender) throws InterruptedException {
    final InAppWebViewApi.InAppWebViewFlutterApi api = flutterApi;
    if (api == null) return null;
    new Handler(Looper.getMainLooper()).post(new Runnable() {
      @Override
      public void run() {
        sender.send(api, new ReplyResult<P>(callback));
      }
    });
    callback.latch.await();
    return callback.result;
  }

  @Nullable
  public CustomSchemeResponse onLoadResourceWithCustomScheme(final WebResourceRequestExt request) throws InterruptedException {
    final SyncLoadResourceWithCustomSchemeCallback callback = new SyncLoadResourceWithCustomSchemeCallback();
    return invokeAndWaitResult(callback, new EventSender<InAppWebViewApi.AndroidCustomSchemeResponse>() {
      @Override
      public void send(@NonNull InAppWebViewApi.InAppWebViewFlutterApi api,
                       @NonNull InAppWebViewApi.NullableResult<InAppWebViewApi.AndroidCustomSchemeResponse> result) {
        api.onLoadResourceWithCustomScheme(toApi(request), result);
      }
    });
  }

  public static class ShouldInterceptRequestCallback extends BaseCallbackResultImpl<WebResourceResponseExt> {
    @Nullable
    @Override
    public WebResourceResponseExt decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidWebResourceResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidWebResourceResponse response = (InAppWebViewApi.AndroidWebResourceResponse) obj;
      // Pigeon sends every Dart int as a Long; the legacy response holds the status code as an Integer.
      return new WebResourceResponseExt(response.getContentType(), response.getContentEncoding(),
              toInteger(response.getStatusCode()), response.getReasonPhrase(), response.getHeaders(),
              response.getData());
    }
  }

  public void shouldInterceptRequest(WebResourceRequestExt request, @NonNull ShouldInterceptRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.shouldInterceptRequest(toApi(request),
            new ReplyResult<InAppWebViewApi.AndroidWebResourceResponse>(callback));
  }

  public static class SyncShouldInterceptRequestCallback extends SyncBaseCallbackResultImpl<WebResourceResponseExt> {
    @Nullable
    @Override
    public WebResourceResponseExt decodeResult(@Nullable Object obj) {
      return (new ShouldInterceptRequestCallback()).decodeResult(obj);
    }
  }

  @Nullable
  public WebResourceResponseExt shouldInterceptRequest(final WebResourceRequestExt request) throws InterruptedException {
    final SyncShouldInterceptRequestCallback callback = new SyncShouldInterceptRequestCallback();
    return invokeAndWaitResult(callback, new EventSender<InAppWebViewApi.AndroidWebResourceResponse>() {
      @Override
      public void send(@NonNull InAppWebViewApi.InAppWebViewFlutterApi api,
                       @NonNull InAppWebViewApi.NullableResult<InAppWebViewApi.AndroidWebResourceResponse> result) {
        api.shouldInterceptRequest(toApi(request), result);
      }
    });
  }

  public static class RenderProcessUnresponsiveCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Long ? toInteger((Long) obj) : null;
    }
  }

  public void onRenderProcessUnresponsive(String url, @NonNull RenderProcessUnresponsiveCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onRenderProcessUnresponsive(url, new ReplyResult<Long>(callback));
  }

  public static class RenderProcessResponsiveCallback extends BaseCallbackResultImpl<Integer> {
    @Nullable
    @Override
    public Integer decodeResult(@Nullable Object obj) {
      return obj instanceof Long ? toInteger((Long) obj) : null;
    }
  }

  public void onRenderProcessResponsive(String url, @NonNull RenderProcessResponsiveCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onRenderProcessResponsive(url, new ReplyResult<Long>(callback));
  }

  public static class CallJsHandlerCallback extends BaseCallbackResultImpl<Object> {
    @Nullable
    @Override
    public Object decodeResult(@Nullable Object obj) {
      return obj;
    }
  }

  public void onCallJsHandler(String handlerName, JavaScriptHandlerFunctionData data, @NonNull CallJsHandlerCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onCallJsHandler(handlerName, new InAppWebViewApi.AndroidJavaScriptHandlerFunctionData.Builder()
            .setOrigin(data.getOrigin())
            .setRequestUrl(data.getRequestUrl())
            .setIsMainFrame(data.isMainFrame())
            .setArgs(data.getArgs())
            .build(), new ReplyResult<String>(callback));
  }

  public static class PrintRequestCallback extends BaseCallbackResultImpl<Boolean> {
    @Nullable
    @Override
    public Boolean decodeResult(@Nullable Object obj) {
      return (obj instanceof Boolean) && (boolean) obj;
    }
  }

  public void onPrintRequest(String url, String printJobId, @NonNull PrintRequestCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onPrintRequest(url, printJobId, new ReplyResult<Boolean>(callback));
  }

  public void onRequestFocus() {
    if (flutterApi == null) return;
    flutterApi.onRequestFocus(new EventResult("onRequestFocus"));
  }

  public static class ShowFileChooserCallback extends BaseCallbackResultImpl<ShowFileChooserResponse> {
    @Nullable
    @Override
    public ShowFileChooserResponse decodeResult(@Nullable Object obj) {
      if (!(obj instanceof InAppWebViewApi.AndroidShowFileChooserResponse)) {
        return null;
      }
      InAppWebViewApi.AndroidShowFileChooserResponse response = (InAppWebViewApi.AndroidShowFileChooserResponse) obj;
      return new ShowFileChooserResponse(response.getHandledByClient(), response.getFilePaths());
    }
  }

  public void onShowFileChooser(ShowFileChooserRequest request, @NonNull ShowFileChooserCallback callback) {
    if (flutterApi == null) {
      callback.defaultBehaviour(null);
      return;
    }
    flutterApi.onShowFileChooser(toApi(request),
            new ReplyResult<InAppWebViewApi.AndroidShowFileChooserResponse>(callback));
  }

  @Override
  public void dispose() {
    if (messenger != null) {
      InAppWebViewApi.InAppWebViewHostApi.setUp(messenger, messageChannelSuffix, null);
      messenger = null;
    }
    flutterApi = null;
    webView = null;
  }
}
