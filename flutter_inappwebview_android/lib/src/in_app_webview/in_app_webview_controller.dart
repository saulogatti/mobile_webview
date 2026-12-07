// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:collection';
import 'dart:convert';
import 'dart:core';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/in_app_webview_api.g.dart' as pigeon;
import '../pigeon/in_app_webview_manager_api.g.dart' as pigeon;
import '../in_app_browser/in_app_browser.dart';
import '../print_job/main.dart';
import '../web_message/main.dart';
import '../web_storage/web_storage.dart';
import 'headless_in_app_webview.dart';
import 'in_app_webview_command_data.dart';

///Controls a WebView, such as an [InAppWebView] widget instance, a [AndroidHeadlessInAppWebView] instance or [AndroidInAppBrowser] WebView instance.
///
///If you are using the [InAppWebView] widget, an [InAppWebViewController] instance can be obtained by setting the [InAppWebView.onWebViewCreated]
///callback. Instead, if you are using an [AndroidInAppBrowser] instance, you can get it through the [AndroidInAppBrowser.webViewController] attribute.
class AndroidInAppWebViewController extends PlatformInAppWebViewController {
  static final pigeon.InAppWebViewManagerHostApi _managerApi =
      pigeon.InAppWebViewManagerHostApi();

  // static map that contains the properties to be saved and restored for keep alive feature
  static final Map<InAppWebViewKeepAlive, InAppWebViewControllerKeepAliveProps?>
  _keepAliveMap = {};
  static final AndroidInAppWebViewController _staticValue =
      AndroidInAppWebViewController(
        AndroidInAppWebViewControllerCreationParams(id: null),
      );
  // List of properties to be saved and restored for keep alive feature
  Map<String, Function> _javaScriptHandlersMap = HashMap<String, Function>();
  Map<UserScriptInjectionTime, List<UserScript>> _userScripts = {
    UserScriptInjectionTime.AT_DOCUMENT_START: <UserScript>[],
    UserScriptInjectionTime.AT_DOCUMENT_END: <UserScript>[],
  };
  Set<String> _webMessageListenerObjNames = {};
  Map<String, ScriptHtmlTagAttributes> _injectedScriptsFromURL = {};

  Set<AndroidWebMessageChannel> _webMessageChannels = {};

  Set<AndroidWebMessageListener> _webMessageListeners = {};

  AndroidInAppBrowser? _inAppBrowser;

  dynamic _controllerFromPlatform;

  // Typed commands of this WebView. The suffix is the old channel name without
  // the `com.pichillilorenzo/` prefix, and Java builds the same one.
  late final pigeon.InAppWebViewHostApi _hostApi;

  // Suffix of the typed commands and events of this WebView: the old channel
  // name without the `com.pichillilorenzo/` prefix.
  late final String _messageChannelSuffix;

  // Typed events (Java to Dart). They are registered before anything is sent
  // to Java, like the old channel handler.
  void _registerEvents() {
    final events = _InAppWebViewEvents(this);
    _eventRegistrations[_messageChannelSuffix] = events;
    pigeon.InAppWebViewFlutterApi.setUp(
      events,
      messageChannelSuffix: _messageChannelSuffix,
    );
  }

  // Only the controller that owns the registration clears it, so a new
  // controller with the same id (keep alive) is not left without events.
  void _unregisterEvents() {
    final events = _eventRegistrations[_messageChannelSuffix];
    if (events == null || !identical(events._controller, this)) {
      return;
    }
    _eventRegistrations.remove(_messageChannelSuffix);
    pigeon.InAppWebViewFlutterApi.setUp(
      null,
      messageChannelSuffix: _messageChannelSuffix,
    );
  }

  static final Map<String, _InAppWebViewEvents> _eventRegistrations = {};

  bool _disposed = false;

  /// Whether [dispose] was called. A disposed controller ignores the events
  /// of its WebView and every command is a no-op.
  bool get disposed => _disposed;

  /// The typed command API, or `null` once the controller is disposed (the old
  /// channel calls did nothing after dispose). In debug mode
  /// using a disposed controller asserts, like the old channel getter did.
  pigeon.InAppWebViewHostApi? get _api {
    assert(() {
      if (_disposed) {
        throw FlutterError(
          'A $runtimeType was used after being disposed.\n'
          'Once the $runtimeType has been disposed, it '
          'can no longer be used.',
        );
      }
      return true;
    }());
    return _disposed ? null : _hostApi;
  }

  @override
  late AndroidWebStorage webStorage;

  AndroidInAppWebViewController(
    PlatformInAppWebViewControllerCreationParams params,
  ) : super.implementation(
        params is AndroidInAppWebViewControllerCreationParams
            ? params
            : AndroidInAppWebViewControllerCreationParams.fromPlatformInAppWebViewControllerCreationParams(
                params,
              ),
      ) {
    _messageChannelSuffix = 'flutter_inappwebview_$id';
    _hostApi = pigeon.InAppWebViewHostApi(
      messageChannelSuffix: _messageChannelSuffix,
    );
    _registerEvents();

    final initialUserScripts = webviewParams?.initialUserScripts;
    if (initialUserScripts != null) {
      for (final userScript in initialUserScripts) {
        if (userScript.injectionTime ==
            UserScriptInjectionTime.AT_DOCUMENT_START) {
          _userScripts[UserScriptInjectionTime.AT_DOCUMENT_START]?.add(
            userScript,
          );
        } else {
          _userScripts[UserScriptInjectionTime.AT_DOCUMENT_END]?.add(
            userScript,
          );
        }
      }
    }

    _init(params);
  }

  AndroidInAppWebViewController.fromInAppBrowser(
    PlatformInAppWebViewControllerCreationParams params,
    AndroidInAppBrowser inAppBrowser,
    UnmodifiableListView<UserScript>? initialUserScripts,
  ) : super.implementation(
        params is AndroidInAppWebViewControllerCreationParams
            ? params
            : AndroidInAppWebViewControllerCreationParams.fromPlatformInAppWebViewControllerCreationParams(
                params,
              ),
      ) {
    _messageChannelSuffix = 'flutter_inappbrowser_$id';
    _hostApi = pigeon.InAppWebViewHostApi(
      messageChannelSuffix: _messageChannelSuffix,
    );
    _registerEvents();
    _inAppBrowser = inAppBrowser;

    if (initialUserScripts != null) {
      for (final userScript in initialUserScripts) {
        if (userScript.injectionTime ==
            UserScriptInjectionTime.AT_DOCUMENT_START) {
          _userScripts[UserScriptInjectionTime.AT_DOCUMENT_START]?.add(
            userScript,
          );
        } else {
          _userScripts[UserScriptInjectionTime.AT_DOCUMENT_END]?.add(
            userScript,
          );
        }
      }
    }
    _init(params);
  }

  factory AndroidInAppWebViewController.static() {
    return _staticValue;
  }

  @override
  Future<String> get tRexRunnerCss async => await rootBundle.loadString(
    'packages/flutter_inappwebview/assets/t_rex_runner/t-rex.css',
  );

  @override
  Future<String> get tRexRunnerHtml async => await rootBundle.loadString(
    'packages/flutter_inappwebview/assets/t_rex_runner/t-rex.html',
  );

  PlatformInAppBrowserEvents? get _inAppBrowserEventHandler =>
      _inAppBrowser?.eventHandler;

  @override
  void addJavaScriptHandler({
    required String handlerName,
    required Function callback,
  }) {
    assert(
      !kJavaScriptHandlerForbiddenNames.contains(handlerName),
      '"$handlerName" is a forbidden name!',
    );
    _javaScriptHandlersMap[handlerName] = (callback);
  }

  @override
  Future<void> addUserScript({required UserScript userScript}) async {
    if (!(_userScripts[userScript.injectionTime]?.contains(userScript) ??
        false)) {
      _userScripts[userScript.injectionTime]?.add(userScript);
      await _api?.addUserScript(userScriptToApi(userScript));
    }
  }

  @override
  Future<void> addUserScripts({required List<UserScript> userScripts}) async {
    for (var i = 0; i < userScripts.length; i++) {
      await addUserScript(userScript: userScripts[i]);
    }
  }

  @override
  Future<void> addWebMessageListener(
    PlatformWebMessageListener webMessageListener,
  ) async {
    assert(
      !_webMessageListeners.contains(webMessageListener),
      "$webMessageListener was already added.",
    );
    assert(
      !_webMessageListenerObjNames.contains(
        webMessageListener.params.jsObjectName,
      ),
      "jsObjectName ${webMessageListener.params.jsObjectName} was already added.",
    );
    _webMessageListeners.add(webMessageListener as AndroidWebMessageListener);
    _webMessageListenerObjNames.add(webMessageListener.params.jsObjectName);

    final listenerMap = webMessageListener.toMap();
    await _api?.addWebMessageListener(
      pigeon.AndroidWebMessageListenerParams(
        id: listenerMap['id'] as String,
        jsObjectName: listenerMap['jsObjectName'] as String,
        allowedOriginRules: (listenerMap['allowedOriginRules'] as List)
            .cast<String>(),
      ),
    );
  }

  @override
  Future<CallAsyncJavaScriptResult?> callAsyncJavaScript({
    required String functionBody,
    Map<String, dynamic> arguments = const <String, dynamic>{},
    ContentWorld? contentWorld,
  }) async {
    final result = await _api?.callAsyncJavaScript(
      functionBody,
      arguments.cast<String?, Object?>(),
      contentWorld != null ? contentWorldToApi(contentWorld) : null,
    );
    if (result == null) {
      return null;
    }
    final data = json.decode(result);
    return CallAsyncJavaScriptResult(
      value: data["value"],
      error: data["error"],
    );
  }

  @override
  Future<bool> canGoBack() async {
    return await _api?.canGoBack() ?? false;
  }

  @override
  Future<bool> canGoBackOrForward({required int steps}) async {
    return await _api?.canGoBackOrForward(steps) ?? false;
  }

  @override
  Future<bool> canGoForward() async {
    return await _api?.canGoForward() ?? false;
  }

  @override
  Future<bool> canScrollHorizontally() async {
    return await _api?.canScrollHorizontally() ?? false;
  }

  @override
  Future<bool> canScrollVertically() async {
    return await _api?.canScrollVertically() ?? false;
  }

  @override
  Future<void> clearAllCache({bool includeDiskFiles = true}) async {
    await _managerApi.clearAllCache(includeDiskFiles);
  }

  @override
  Future<void> clearClientCertPreferences() async {
    await _managerApi.clearClientCertPreferences();
  }

  @override
  Future<void> clearFocus() async {
    await _api?.clearFocus();
  }

  @override
  Future<void> clearFormData() async {
    return await _api?.clearFormData();
  }

  @override
  Future<void> clearHistory() async {
    return await _api?.clearHistory();
  }

  @override
  Future<void> clearSslPreferences() async {
    await _api?.clearSslPreferences();
  }

  @override
  Future<AndroidWebMessageChannel?> createWebMessageChannel() async {
    final result = await _api?.createWebMessageChannel();
    final webMessageChannel = AndroidWebMessageChannel.static().fromMap(
      result != null ? {'id': result.id} : null,
    );
    if (webMessageChannel != null) {
      _webMessageChannels.add(webMessageChannel);
    }
    return webMessageChannel;
  }

  @override
  Future<void> disableWebView() async {
    await _managerApi.disableWebView();
  }

  @override
  void dispose({bool isKeepAlive = false}) {
    _disposed = true;
    if (!isKeepAlive) {
      _unregisterEvents();
    }
    _inAppBrowser = null;
    webStorage.dispose();
    if (!isKeepAlive) {
      _controllerFromPlatform = null;
      _javaScriptHandlersMap.clear();
      _userScripts.clear();
      _webMessageListenerObjNames.clear();
      _injectedScriptsFromURL.clear();
      for (final webMessageChannel in _webMessageChannels) {
        webMessageChannel.dispose();
      }
      _webMessageChannels.clear();
      for (final webMessageListener in _webMessageListeners) {
        webMessageListener.dispose();
      }
      _webMessageListeners.clear();
    }
  }

  @override
  Future<void> disposeKeepAlive(InAppWebViewKeepAlive keepAlive) async {
    await _managerApi.disposeKeepAlive(keepAlive.id);
    _keepAliveMap[keepAlive] = null;
  }

  @override
  Future<void> enableSlowWholeDocumentDraw() async {
    await _managerApi.enableSlowWholeDocumentDraw();
  }

  @override
  Future<dynamic> evaluateJavascript({
    required String source,
    ContentWorld? contentWorld,
  }) async {
    dynamic data = await _api?.evaluateJavascript(
      source,
      contentWorld != null ? contentWorldToApi(contentWorld) : null,
    );
    if (data != null) {
      try {
        // try to json decode the data coming from JavaScript
        // otherwise return it as it is.
        data = json.decode(data);
      } catch (_) {}
    }
    return data;
  }

  @override
  Future<SslCertificate?> getCertificate() async {
    return sslCertificateFromApi(await _api?.getCertificate());
  }

  @override
  Future<int?> getContentHeight() async {
    var height = await _api?.getContentHeight();
    if (height == null || height == 0) {
      // try to use javascript
      var scrollHeight = await evaluateJavascript(
        source: "document.documentElement.scrollHeight;",
      );
      if (scrollHeight != null && scrollHeight is num) {
        height = scrollHeight.toInt();
      }
    }
    return height;
  }

  @override
  Future<int?> getContentWidth() async {
    var height = await _api?.getContentWidth();
    if (height == null || height == 0) {
      // try to use javascript
      var scrollHeight = await evaluateJavascript(
        source: "document.documentElement.scrollWidth;",
      );
      if (scrollHeight != null && scrollHeight is num) {
        height = scrollHeight.toInt();
      }
    }
    return height;
  }

  @override
  Future<WebHistory?> getCopyBackForwardList() async {
    final result = await _api?.getCopyBackForwardList();
    return result != null ? webHistoryFromApi(result) : null;
  }

  @override
  Future<WebViewPackageInfo?> getCurrentWebViewPackage() async {
    final packageInfo = await _managerApi.getCurrentWebViewPackage();
    if (packageInfo == null) {
      return null;
    }
    return WebViewPackageInfo(
      packageName: packageInfo.packageName,
      versionName: packageInfo.versionName,
    );
  }

  @override
  Future<String> getDefaultUserAgent() async {
    return await _managerApi.getDefaultUserAgent() ?? '';
  }

  @override
  Future<List<Favicon>> getFavicons() async {
    List<Favicon> favicons = [];

    var webviewUrl = await getUrl();

    if (webviewUrl == null) {
      return favicons;
    }

    String? manifestUrl;

    var html = await getHtml();
    if (html == null || html.isEmpty) {
      return favicons;
    }
    String? assetPathBase;

    if (webviewUrl.isScheme("file")) {
      var assetPathSplit = webviewUrl.toString().split("/flutter_assets/");
      assetPathBase = "${assetPathSplit[0]}/flutter_assets/";
    }

    InAppWebViewSettings? settings = await getSettings();
    if (settings != null && settings.javaScriptEnabled == true) {
      List<Map<dynamic, dynamic>> links =
          (await evaluateJavascript(
            source: """
(function() {
  var linkNodes = document.head.getElementsByTagName("link");
  var links = [];
  for (var i = 0; i < linkNodes.length; i++) {
    var linkNode = linkNodes[i];
    if (linkNode.rel === 'manifest') {
      links.push(
        {
          rel: linkNode.rel,
          href: linkNode.href,
          sizes: null
        }
      );
    } else if (linkNode.rel != null && linkNode.rel.indexOf('icon') >= 0) {
      links.push(
        {
          rel: linkNode.rel,
          href: linkNode.href,
          sizes: linkNode.sizes != null && linkNode.sizes.value != "" ? linkNode.sizes.value : null
        }
      );
    }
  }
  return links;
})();
""",
          ))?.cast<Map<dynamic, dynamic>>() ??
          [];
      for (var link in links) {
        if (link["rel"] == "manifest") {
          manifestUrl = link["href"];
          if (!_isUrlAbsolute(manifestUrl!)) {
            if (manifestUrl.startsWith("/")) {
              manifestUrl = manifestUrl.substring(1);
            }
            manifestUrl =
                ((assetPathBase == null)
                    ? "${webviewUrl.scheme}://${webviewUrl.host}/"
                    : assetPathBase) +
                manifestUrl;
          }
          continue;
        }
        favicons.addAll(
          _createFavicons(
            webviewUrl,
            assetPathBase,
            link["href"],
            link["rel"],
            link["sizes"],
            false,
          ),
        );
      }
    }

    // try to get /favicon.ico
    try {
      HttpClient client = HttpClient();
      var faviconUrl = "${webviewUrl.scheme}://${webviewUrl.host}/favicon.ico";
      var faviconUri = WebUri(faviconUrl);
      var headRequest = await client.headUrl(faviconUri);
      var headResponse = await headRequest.close();
      if (headResponse.statusCode == 200) {
        favicons.add(Favicon(url: faviconUri, rel: "shortcut icon"));
      }
    } catch (e) {
      developer.log(
        "/favicon.ico file not found: $e",
        name: runtimeType.toString(),
      );
    }

    // try to get the manifest file
    HttpClientRequest? manifestRequest;
    HttpClientResponse? manifestResponse;
    bool manifestFound = false;
    manifestUrl ??= "${webviewUrl.scheme}://${webviewUrl.host}/manifest.json";
    try {
      HttpClient client = HttpClient();
      manifestRequest = await client.getUrl(Uri.parse(manifestUrl));
      manifestResponse = await manifestRequest.close();
      manifestFound =
          manifestResponse.statusCode == 200 &&
          manifestResponse.headers.contentType?.mimeType == "application/json";
    } catch (e) {
      developer.log(
        "Manifest file not found: $e",
        name: runtimeType.toString(),
      );
    }

    if (manifestFound) {
      try {
        Map<String, dynamic> manifest = json.decode(
          await manifestResponse!.transform(Utf8Decoder()).join(),
        );
        if (manifest.containsKey("icons")) {
          for (Map<String, dynamic> icon in manifest["icons"]) {
            favicons.addAll(
              _createFavicons(
                webviewUrl,
                assetPathBase,
                icon["src"],
                icon["rel"],
                icon["sizes"],
                true,
              ),
            );
          }
        }
      } catch (e) {
        developer.log(
          "Cannot get favicons from Manifest file. It might not have a valid format: $e",
          error: e,
          name: runtimeType.toString(),
        );
      }
    }

    return favicons;
  }

  @override
  Future<InAppWebViewHitTestResult?> getHitTestResult() async {
    final hitTestResult = await _api?.getHitTestResult();

    if (hitTestResult == null) {
      return null;
    }

    InAppWebViewHitTestResultType? type =
        InAppWebViewHitTestResultType.fromNativeValue(hitTestResult.type);
    return InAppWebViewHitTestResult(type: type, extra: hitTestResult.extra);
  }

  @override
  Future<String?> getHtml() async {
    String? html;

    InAppWebViewSettings? settings = await getSettings();
    if (settings != null && settings.javaScriptEnabled == true) {
      html = await evaluateJavascript(
        source: "window.document.getElementsByTagName('html')[0].outerHTML;",
      );
      if (html != null && html.isNotEmpty) return html;
    }

    var webviewUrl = await getUrl();
    if (webviewUrl == null) {
      return html;
    }

    if (webviewUrl.isScheme("file")) {
      var assetPathSplit = webviewUrl.toString().split("/flutter_assets/");
      var assetPath = assetPathSplit[assetPathSplit.length - 1];
      try {
        var bytes = await rootBundle.load(assetPath);
        html = utf8.decode(bytes.buffer.asUint8List());
      } catch (_) {}
    } else {
      try {
        HttpClient client = HttpClient();
        var htmlRequest = await client.getUrl(webviewUrl);
        html = await (await htmlRequest.close())
            .transform(Utf8Decoder())
            .join();
      } catch (e) {
        developer.log(e.toString(), name: runtimeType.toString());
      }
    }

    return html;
  }

  @override
  Future<String> getJavaScriptBridgeName() async {
    return await _managerApi.getJavaScriptBridgeName() ?? '';
  }

  @override
  Future<List<MetaTag>> getMetaTags() async {
    List<MetaTag> metaTags = [];

    List<Map<dynamic, dynamic>>? metaTagList = (await evaluateJavascript(
      source: """
(function() {
  var metaTags = [];
  var metaTagNodes = document.head.getElementsByTagName('meta');
  for (var i = 0; i < metaTagNodes.length; i++) {
    var metaTagNode = metaTagNodes[i];
    
    var otherAttributes = metaTagNode.getAttributeNames();
    var nameIndex = otherAttributes.indexOf("name");
    if (nameIndex !== -1) otherAttributes.splice(nameIndex, 1);
    var contentIndex = otherAttributes.indexOf("content");
    if (contentIndex !== -1) otherAttributes.splice(contentIndex, 1);
    
    var attrs = [];
    for (var j = 0; j < otherAttributes.length; j++) {
      var otherAttribute = otherAttributes[j];
      attrs.push(
        {
          name: otherAttribute,
          value: metaTagNode.getAttribute(otherAttribute)
        }
      );
    }

    metaTags.push(
      {
        name: metaTagNode.name,
        content: metaTagNode.content,
        attrs: attrs
      }
    );
  }
  return metaTags;
})();
    """,
    ))?.cast<Map<dynamic, dynamic>>();

    if (metaTagList == null) {
      return metaTags;
    }

    for (var metaTag in metaTagList) {
      var attrs = <MetaTagAttribute>[];

      for (var metaTagAttr in metaTag["attrs"]) {
        attrs.add(
          MetaTagAttribute(
            name: metaTagAttr["name"],
            value: metaTagAttr["value"],
          ),
        );
      }

      metaTags.add(
        MetaTag(
          name: metaTag["name"],
          content: metaTag["content"],
          attrs: attrs,
        ),
      );
    }

    return metaTags;
  }

  @override
  Future<Color?> getMetaThemeColor() async {
    Color? themeColor;

    // Android has no native `getMetaThemeColor` (the old channel answered "not
    // implemented" and this fell back to JavaScript), so it reads the meta tag
    // with JavaScript directly.
    var metaTags = await getMetaTags();
    MetaTag? metaTagThemeColor;

    for (var metaTag in metaTags) {
      if (metaTag.name == "theme-color") {
        metaTagThemeColor = metaTag;
        break;
      }
    }

    if (metaTagThemeColor == null) {
      return null;
    }

    var colorValue = metaTagThemeColor.content;

    themeColor = colorValue != null
        ? UtilColor.fromStringRepresentation(colorValue)
        : null;

    return themeColor;
  }

  @override
  Future<WebUri?> getOriginalUrl() async {
    String? url = await _api?.getOriginalUrl();
    return url != null ? WebUri(url) : null;
  }

  @override
  Future<int?> getProgress() async {
    return await _api?.getProgress();
  }

  @override
  Future<WebUri?> getSafeBrowsingPrivacyPolicyUrl() async {
    String? url = await _managerApi.getSafeBrowsingPrivacyPolicyUrl();
    return url != null ? WebUri(url) : null;
  }

  @override
  Future<int?> getScrollX() async {
    return await _api?.getScrollX();
  }

  @override
  Future<int?> getScrollY() async {
    return await _api?.getScrollY();
  }

  @override
  Future<String?> getSelectedText() async {
    return await _api?.getSelectedText();
  }

  @override
  Future<InAppWebViewSettings?> getSettings() async {
    Map<dynamic, dynamic>? settings = await _api?.getSettings();
    if (settings != null) {
      settings = settings.cast<String, dynamic>();
      return InAppWebViewSettings.fromMap(settings as Map<String, dynamic>);
    }

    return null;
  }

  @override
  Future<String?> getTitle() async {
    return await _api?.getTitle();
  }

  @override
  Future<WebUri?> getUrl() async {
    String? url = await _api?.getUrl();
    return url != null ? WebUri(url) : null;
  }

  @override
  Future<String?> getVariationsHeader() async {
    return await _managerApi.getVariationsHeader();
  }

  @override
  dynamic getViewId() {
    return id;
  }

  @override
  Future<double?> getZoomScale() async {
    return await _api?.getZoomScale();
  }

  @override
  Future<void> goBack() async {
    await _api?.goBack();
  }

  @override
  Future<void> goBackOrForward({required int steps}) async {
    await _api?.goBackOrForward(steps);
  }

  @override
  Future<void> goForward() async {
    await _api?.goForward();
  }

  @override
  Future<void> goTo({required WebHistoryItem historyItem}) async {
    var steps = historyItem.offset;
    if (steps != null) {
      await goBackOrForward(steps: steps);
    }
  }

  @override
  bool hasJavaScriptHandler({required String handlerName}) {
    return _javaScriptHandlersMap.containsKey(handlerName);
  }

  @override
  bool hasUserScript({required UserScript userScript}) {
    return _userScripts[userScript.injectionTime]?.contains(userScript) ??
        false;
  }

  @override
  bool hasWebMessageListener(PlatformWebMessageListener webMessageListener) {
    return _webMessageListeners.contains(webMessageListener) ||
        _webMessageListenerObjNames.contains(
          webMessageListener.params.jsObjectName,
        );
  }

  @override
  Future<void> hideInputMethod() async {
    await _api?.hideInputMethod();
  }

  @override
  Future<void> injectCSSCode({required String source}) async {
    await _api?.injectCSSCode(source);
  }

  @override
  Future<void> injectCSSFileFromAsset({required String assetFilePath}) async {
    String source = await rootBundle.loadString(assetFilePath);
    await injectCSSCode(source: source);
  }

  @override
  Future<void> injectCSSFileFromUrl({
    required WebUri urlFile,
    CSSLinkHtmlTagAttributes? cssLinkHtmlTagAttributes,
  }) async {
    assert(urlFile.toString().isNotEmpty);
    await _api?.injectCSSFileFromUrl(
      urlFile.toString(),
      cssLinkHtmlTagAttributes != null
          ? cssLinkHtmlTagAttributesToApi(cssLinkHtmlTagAttributes)
          : null,
    );
  }

  @override
  Future<dynamic> injectJavascriptFileFromAsset({
    required String assetFilePath,
  }) async {
    String source = await rootBundle.loadString(assetFilePath);
    return await evaluateJavascript(source: source);
  }

  @override
  Future<void> injectJavascriptFileFromUrl({
    required WebUri urlFile,
    ScriptHtmlTagAttributes? scriptHtmlTagAttributes,
  }) async {
    assert(urlFile.toString().isNotEmpty);
    var id = scriptHtmlTagAttributes?.id;
    if (scriptHtmlTagAttributes != null && id != null) {
      _injectedScriptsFromURL[id] = scriptHtmlTagAttributes;
    }
    await _api?.injectJavascriptFileFromUrl(
      urlFile.toString(),
      scriptHtmlTagAttributes != null
          ? scriptHtmlTagAttributesToApi(scriptHtmlTagAttributes)
          : null,
    );
  }

  @override
  Future<bool> isInFullscreen() async {
    return await _api?.isInFullscreen() ?? false;
  }

  @override
  Future<bool> isLoading() async {
    return await _api?.isLoading() ?? false;
  }

  @override
  Future<bool> isMultiProcessEnabled() async {
    return await _managerApi.isMultiProcessEnabled();
  }

  @override
  Future<bool> isSecureContext() async {
    return await _api?.isSecureContext() ?? false;
  }

  @override
  Future<void> loadData({
    required String data,
    String mimeType = "text/html",
    String encoding = "utf8",
    WebUri? baseUrl,
    WebUri? historyUrl,
    WebUri? allowingReadAccessTo,
  }) async {
    assert(
      allowingReadAccessTo == null || allowingReadAccessTo.isScheme("file"),
    );

    // `allowingReadAccessTo` is iOS only: Android never read it.
    await _api?.loadData(
      data,
      mimeType,
      encoding,
      baseUrl?.toString() ?? "about:blank",
      historyUrl?.toString() ?? "about:blank",
    );
  }

  @override
  Future<void> loadFile({required String assetFilePath}) async {
    assert(assetFilePath.isNotEmpty);
    await _api?.loadFile(assetFilePath);
  }

  @override
  Future<void> loadUrl({
    required URLRequest urlRequest,
    WebUri? allowingReadAccessTo,
  }) async {
    assert(urlRequest.url != null && urlRequest.url.toString().isNotEmpty);
    assert(
      allowingReadAccessTo == null || allowingReadAccessTo.isScheme("file"),
    );

    // `allowingReadAccessTo` is iOS only: Android never read it.
    await _api?.loadUrl(
      pigeon.AndroidURLRequest(
        url: urlRequest.url?.toString(),
        method: urlRequest.method,
        body: urlRequest.body,
        headers: urlRequest.headers?.cast<String?, String?>(),
      ),
    );
  }

  @override
  Future<bool> pageDown({required bool bottom}) async {
    return await _api?.pageDown(bottom) ?? false;
  }

  @override
  Future<bool> pageUp({required bool top}) async {
    return await _api?.pageUp(top) ?? false;
  }

  @override
  Future<void> pause() async {
    await _api?.pause();
  }

  @override
  Future<void> pauseTimers() async {
    await _api?.pauseTimers();
  }

  @override
  Future<void> postUrl({
    required WebUri url,
    required Uint8List postData,
  }) async {
    assert(url.toString().isNotEmpty);
    await _api?.postUrl(url.toString(), postData);
  }

  @override
  Future<void> postWebMessage({
    required WebMessage message,
    WebUri? targetOrigin,
  }) async {
    targetOrigin ??= WebUri('');
    await _api?.postWebMessage(
      webMessageToApi(message),
      targetOrigin.toString(),
    );
  }

  @override
  Future<AndroidPrintJobController?> printCurrentPage({
    PrintJobSettings? settings,
  }) async {
    String? jobId = await _api?.printCurrentPage(
      settings?.toMap().cast<String?, Object?>(),
    );
    if (jobId != null) {
      return AndroidPrintJobController(
        PlatformPrintJobControllerCreationParams(id: jobId),
      );
    }
    return null;
  }

  @override
  Future<void> reload() async {
    await _api?.reload();
  }

  @override
  Future<void> removeAllUserScripts() async {
    _userScripts[UserScriptInjectionTime.AT_DOCUMENT_START]?.clear();
    _userScripts[UserScriptInjectionTime.AT_DOCUMENT_END]?.clear();

    await _api?.removeAllUserScripts();
  }

  @override
  Function? removeJavaScriptHandler({required String handlerName}) {
    return _javaScriptHandlersMap.remove(handlerName);
  }

  @override
  Future<bool> removeUserScript({required UserScript userScript}) async {
    var index = _userScripts[userScript.injectionTime]?.indexOf(userScript);
    if (index == null || index == -1) {
      return false;
    }

    _userScripts[userScript.injectionTime]?.remove(userScript);
    await _api?.removeUserScript(userScriptToApi(userScript), index);

    return true;
  }

  @override
  Future<void> removeUserScripts({
    required List<UserScript> userScripts,
  }) async {
    for (final userScript in userScripts) {
      await removeUserScript(userScript: userScript);
    }
  }

  @override
  Future<void> removeUserScriptsByGroupName({required String groupName}) async {
    final List<UserScript> userScriptsAtDocumentStart = List.from(
      _userScripts[UserScriptInjectionTime.AT_DOCUMENT_START] ?? [],
    );
    for (final userScript in userScriptsAtDocumentStart) {
      if (userScript.groupName == groupName) {
        _userScripts[userScript.injectionTime]?.remove(userScript);
      }
    }

    final List<UserScript> userScriptsAtDocumentEnd = List.from(
      _userScripts[UserScriptInjectionTime.AT_DOCUMENT_END] ?? [],
    );
    for (final userScript in userScriptsAtDocumentEnd) {
      if (userScript.groupName == groupName) {
        _userScripts[userScript.injectionTime]?.remove(userScript);
      }
    }

    await _api?.removeUserScriptsByGroupName(groupName);
  }

  @override
  Future<bool?> requestFocus({
    FocusDirection? direction,
    InAppWebViewRect? previouslyFocusedRect,
  }) async {
    return await _api?.requestFocus(
      direction?.toNativeValue(),
      previouslyFocusedRect != null ? rectToApi(previouslyFocusedRect) : null,
    );
  }

  @override
  Future<RequestFocusNodeHrefResult?> requestFocusNodeHref() async {
    final result = await _api?.requestFocusNodeHref();
    return result != null
        ? RequestFocusNodeHrefResult(
            url: result.url != null ? WebUri(result.url!) : null,
            title: result.title,
            src: result.src,
          )
        : null;
  }

  @override
  Future<RequestImageRefResult?> requestImageRef() async {
    final result = await _api?.requestImageRef();
    return result != null
        ? RequestImageRefResult(
            url: result.url != null ? WebUri(result.url!) : null,
          )
        : null;
  }

  @override
  Future<bool> restoreState(Uint8List? state) async {
    return await _api?.restoreState(state) ?? false;
  }

  @override
  Future<void> resume() async {
    await _api?.resume();
  }

  @override
  Future<void> resumeTimers() async {
    await _api?.resumeTimers();
  }

  @override
  Future<Uint8List?> saveState() async {
    return await _api?.saveState();
  }

  @override
  Future<String?> saveWebArchive({
    required String filePath,
    bool autoname = false,
  }) async {
    if (!autoname) {
      assert(
        WebArchiveFormat.MHT.isSupported() &&
            filePath.endsWith(".${WebArchiveFormat.MHT.toNativeValue()!}"),
      );
    }

    return await _api?.saveWebArchive(filePath, autoname);
  }

  @override
  Future<void> scrollBy({
    required int x,
    required int y,
    bool animated = false,
  }) async {
    await _api?.scrollBy(x, y, animated);
  }

  @override
  Future<void> scrollTo({
    required int x,
    required int y,
    bool animated = false,
  }) async {
    await _api?.scrollTo(x, y, animated);
  }

  @override
  Future<void> setContextMenu(ContextMenu? contextMenu) async {
    await _api?.setContextMenu(
      contextMenu != null ? contextMenuToApi(contextMenu) : null,
    );
    _inAppBrowser?.setContextMenu(contextMenu);
  }

  @override
  Future<void> setJavaScriptBridgeName(String bridgeName) async {
    assert(
      RegExp(r'^[a-zA-Z_]\w*$').hasMatch(bridgeName),
      'bridgeName must be a non-empty string with only alphanumeric and underscore characters. It can\'t start with a number.',
    );
    await _managerApi.setJavaScriptBridgeName(bridgeName);
  }

  @override
  Future<bool> setSafeBrowsingAllowlist({required List<String> hosts}) async {
    return await _managerApi.setSafeBrowsingAllowlist(hosts);
  }

  @override
  @Deprecated("Use setSafeBrowsingAllowlist instead")
  Future<bool> setSafeBrowsingWhitelist({required List<String> hosts}) async {
    return await setSafeBrowsingAllowlist(hosts: hosts);
  }

  @override
  Future<void> setSettings({required InAppWebViewSettings settings}) async {
    await _api?.setSettings(settings.toMap().cast<String?, Object?>());
  }

  @override
  Future<void> setWebContentsDebuggingEnabled(bool debuggingEnabled) async {
    await _managerApi.setWebContentsDebuggingEnabled(debuggingEnabled);
  }

  @override
  Future<void> showInputMethod() async {
    await _api?.showInputMethod();
  }

  @override
  Future<bool> startSafeBrowsing() async {
    return await _api?.startSafeBrowsing() ?? false;
  }

  @override
  Future<void> stopLoading() async {
    await _api?.stopLoading();
  }

  @override
  Future<Uint8List?> takeScreenshot({
    ScreenshotConfiguration? screenshotConfiguration,
  }) async {
    return await _api?.takeScreenshot(
      screenshotConfiguration != null
          ? screenshotConfigurationToApi(screenshotConfiguration)
          : null,
    );
  }

  @override
  Future<void> zoomBy({
    required double zoomFactor,
    bool animated = false,
  }) async {
    assert(zoomFactor > 0.01 && zoomFactor <= 100.0);

    await _api?.zoomBy(zoomFactor);
  }

  @override
  Future<bool> zoomIn() async {
    return await _api?.zoomIn() ?? false;
  }

  @override
  Future<bool> zoomOut() async {
    return await _api?.zoomOut() ?? false;
  }

  List<Favicon> _createFavicons(
    WebUri url,
    String? assetPathBase,
    String urlIcon,
    String? rel,
    String? sizes,
    bool isManifest,
  ) {
    List<Favicon> favicons = [];

    List<String> urlSplit = urlIcon.split("/");
    if (!_isUrlAbsolute(urlIcon)) {
      if (urlIcon.startsWith("/")) {
        urlIcon = urlIcon.substring(1);
      }
      urlIcon =
          ((assetPathBase == null)
              ? "${url.scheme}://${url.host}/"
              : assetPathBase) +
          urlIcon;
    }
    if (isManifest) {
      rel = (sizes != null)
          ? urlSplit[urlSplit.length - 1]
                .replaceFirst("-$sizes", "")
                .split(" ")[0]
                .split(".")[0]
          : null;
    }
    if (sizes != null && sizes.isNotEmpty && sizes != "any") {
      List<String> sizesSplit = sizes.split(" ");
      for (String size in sizesSplit) {
        int width = int.parse(size.split("x")[0]);
        int height = int.parse(size.split("x")[1]);
        favicons.add(
          Favicon(url: WebUri(urlIcon), rel: rel, width: width, height: height),
        );
      }
    } else {
      favicons.add(
        Favicon(url: WebUri(urlIcon), rel: rel, width: null, height: null),
      );
    }

    return favicons;
  }

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      name: _inAppBrowser == null
          ? "WebView"
          : _inAppBrowser.runtimeType.toString(),
      id: (getViewId() ?? _inAppBrowser?.id).toString(),
      debugLoggingSettings: PlatformInAppWebViewController.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _logEvent(String method, Object? args) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog(method, args);
    }
  }

  /// Like [_logEvent] for payloads that are only converted to a loggable map
  /// when the debug logging is enabled. A failing conversion only changes
  /// what is logged, never the event itself.
  void _logEventLazy(String method, Object? Function() args) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      Object? value;
      try {
        value = args();
      } catch (e) {
        value = 'payload not loggable: $e';
      }
      _debugLog(method, value);
    }
  }

  // Typed events (`InAppWebViewFlutterApi`). The callbacks of the WebView
  // params win over the ones of the InAppBrowser, as they did in the old
  // method call switch.

  void _onLoadStart(String? url) {
    _logEvent('onLoadStart', {'url': url});
    _injectedScriptsFromURL.clear();
    if ((webviewParams != null && webviewParams!.onLoadStart != null) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;
      if (webviewParams != null && webviewParams!.onLoadStart != null) {
        webviewParams!.onLoadStart!(_controllerFromPlatform, uri);
      } else {
        _inAppBrowserEventHandler!.onLoadStart(uri);
      }
    }
  }

  void _onLoadStop(String? url) {
    _logEvent('onLoadStop', {'url': url});
    if ((webviewParams != null && webviewParams!.onLoadStop != null) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;
      if (webviewParams != null && webviewParams!.onLoadStop != null) {
        webviewParams!.onLoadStop!(_controllerFromPlatform, uri);
      } else {
        _inAppBrowserEventHandler!.onLoadStop(uri);
      }
    }
  }

  void _onReceivedError(
    pigeon.AndroidWebResourceRequest requestData,
    pigeon.AndroidWebResourceError errorData,
  ) {
    final errorMap = <String, dynamic>{
      'type': errorData.type,
      'description': errorData.description,
    };
    _logEventLazy('onReceivedError', () {
      return {
        'request': webResourceRequestFromApi(requestData).toMap(),
        'error': errorMap,
      };
    });
    final callback = webviewParams?.onReceivedError;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return;
    final request = webResourceRequestFromApi(requestData);
    final error = WebResourceError.fromMap(errorMap)!;
    if (callback != null) {
      callback(_controllerFromPlatform, request, error);
    } else {
      browser?.onReceivedError(request, error);
    }
  }

  void _onReceivedHttpError(
    pigeon.AndroidWebResourceRequest requestData,
    pigeon.AndroidWebResourceResponse errorResponseData,
  ) {
    _logEventLazy('onReceivedHttpError', () {
      return {
        'request': webResourceRequestFromApi(requestData).toMap(),
        'errorResponse': webResourceResponseFromApi(errorResponseData).toMap(),
      };
    });
    final callback = webviewParams?.onReceivedHttpError;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return;
    final request = webResourceRequestFromApi(requestData);
    final response = webResourceResponseFromApi(errorResponseData);
    if (callback != null) {
      callback(_controllerFromPlatform, request, response);
    } else {
      browser?.onReceivedHttpError(request, response);
    }
  }

  void _onProgressChanged(int progress) {
    _logEvent('onProgressChanged', {'progress': progress});
    if ((webviewParams != null && webviewParams!.onProgressChanged != null) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null && webviewParams!.onProgressChanged != null) {
        webviewParams!.onProgressChanged!(_controllerFromPlatform, progress);
      } else {
        _inAppBrowserEventHandler!.onProgressChanged(progress);
      }
    }
  }

  void _onConsoleMessage(String? message, int messageLevel) {
    final arguments = <String, dynamic>{
      'message': message,
      'messageLevel': messageLevel,
    };
    _logEvent('onConsoleMessage', arguments);
    if ((webviewParams != null && webviewParams!.onConsoleMessage != null) ||
        _inAppBrowserEventHandler != null) {
      ConsoleMessage consoleMessage = ConsoleMessage.fromMap(arguments)!;
      if (webviewParams != null && webviewParams!.onConsoleMessage != null) {
        webviewParams!.onConsoleMessage!(
          _controllerFromPlatform,
          consoleMessage,
        );
      } else {
        _inAppBrowserEventHandler!.onConsoleMessage(consoleMessage);
      }
    }
  }

  void _onScrollChanged(int x, int y) {
    _logEvent('onScrollChanged', {'x': x, 'y': y});
    if ((webviewParams != null && webviewParams!.onScrollChanged != null) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null && webviewParams!.onScrollChanged != null) {
        webviewParams!.onScrollChanged!(_controllerFromPlatform, x, y);
      } else {
        _inAppBrowserEventHandler!.onScrollChanged(x, y);
      }
    }
  }

  Future<void> _onDownloadStarting(
    pigeon.AndroidDownloadStartRequest requestData,
  ) async {
    _logEventLazy(
      'onDownloadStarting',
      () => downloadStartRequestFromApi(requestData).toMap(),
    );
    final callback = webviewParams?.onDownloadStarting;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return;
    final request = downloadStartRequestFromApi(requestData);
    if (callback != null) {
      await callback(_controllerFromPlatform, request);
    } else {
      await browser?.onDownloadStarting(request);
    }
  }

  void _onCloseWindow() {
    _logEvent('onCloseWindow', const <String, dynamic>{});
    if (webviewParams != null && webviewParams!.onCloseWindow != null) {
      webviewParams!.onCloseWindow!(_controllerFromPlatform);
    } else if (_inAppBrowserEventHandler != null) {
      _inAppBrowserEventHandler!.onCloseWindow();
    }
  }

  void _onTitleChanged(String? title) {
    _logEvent('onTitleChanged', {'title': title});
    if ((webviewParams != null && webviewParams!.onTitleChanged != null) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null && webviewParams!.onTitleChanged != null) {
        webviewParams!.onTitleChanged!(_controllerFromPlatform, title);
      } else {
        _inAppBrowserEventHandler!.onTitleChanged(title);
      }
    }
  }

  void _onGeolocationPermissionsHidePrompt() {
    _logEvent('onGeolocationPermissionsHidePrompt', const <String, dynamic>{});
    if (webviewParams != null &&
        (webviewParams!.onGeolocationPermissionsHidePrompt != null ||
            // ignore: deprecated_member_use_from_same_package
            webviewParams!.androidOnGeolocationPermissionsHidePrompt != null)) {
      if (webviewParams!.onGeolocationPermissionsHidePrompt != null) {
        webviewParams!.onGeolocationPermissionsHidePrompt!(
          _controllerFromPlatform,
        );
      } else {
        // ignore: deprecated_member_use_from_same_package
        webviewParams!.androidOnGeolocationPermissionsHidePrompt!(
          _controllerFromPlatform,
        );
      }
    } else if (_inAppBrowserEventHandler != null) {
      _inAppBrowserEventHandler!.onGeolocationPermissionsHidePrompt();
      // ignore: deprecated_member_use_from_same_package
      _inAppBrowserEventHandler!.androidOnGeolocationPermissionsHidePrompt();
    }
  }

  void _onRenderProcessGone(bool didCrash, int rendererPriorityAtExit) {
    final arguments = <String, dynamic>{
      'didCrash': didCrash,
      'rendererPriorityAtExit': rendererPriorityAtExit,
    };
    _logEvent('onRenderProcessGone', arguments);
    if ((webviewParams != null &&
            (webviewParams!.onRenderProcessGone != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnRenderProcessGone != null)) ||
        _inAppBrowserEventHandler != null) {
      RenderProcessGoneDetail detail = RenderProcessGoneDetail.fromMap(
        arguments,
      )!;

      if (webviewParams != null) {
        if (webviewParams!.onRenderProcessGone != null) {
          webviewParams!.onRenderProcessGone!(_controllerFromPlatform, detail);
        } else {
          // ignore: deprecated_member_use_from_same_package
          webviewParams!.androidOnRenderProcessGone!(
            _controllerFromPlatform,
            detail,
          );
        }
      } else if (_inAppBrowserEventHandler != null) {
        _inAppBrowserEventHandler!.onRenderProcessGone(detail);
        // ignore: deprecated_member_use_from_same_package
        _inAppBrowserEventHandler!.androidOnRenderProcessGone(detail);
      }
    }
  }

  void _onZoomScaleChanged(double oldScale, double newScale) {
    _logEvent('onZoomScaleChanged', {
      'oldScale': oldScale,
      'newScale': newScale,
    });
    final callback = webviewParams?.onZoomScaleChanged;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return;
    if (callback != null) {
      callback(_controllerFromPlatform, oldScale, newScale);
    } else {
      browser?.onZoomScaleChanged(oldScale, newScale);
    }
  }

  void _onReceivedIcon(Uint8List icon) {
    _logEvent('onReceivedIcon', {'icon': icon});
    if ((webviewParams != null &&
            (webviewParams!.onReceivedIcon != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnReceivedIcon != null)) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null) {
        if (webviewParams!.onReceivedIcon != null) {
          webviewParams!.onReceivedIcon!(_controllerFromPlatform, icon);
        } else {
          // ignore: deprecated_member_use_from_same_package
          webviewParams!.androidOnReceivedIcon!(_controllerFromPlatform, icon);
        }
      } else {
        _inAppBrowserEventHandler!.onReceivedIcon(icon);
        // ignore: deprecated_member_use_from_same_package
        _inAppBrowserEventHandler!.androidOnReceivedIcon(icon);
      }
    }
  }

  void _onReceivedTouchIconUrl(String url, bool precomposed) {
    _logEvent('onReceivedTouchIconUrl', {
      'url': url,
      'precomposed': precomposed,
    });
    if ((webviewParams != null &&
            (webviewParams!.onReceivedTouchIconUrl != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnReceivedTouchIconUrl != null)) ||
        _inAppBrowserEventHandler != null) {
      WebUri uri = WebUri(url);

      if (webviewParams != null) {
        if (webviewParams!.onReceivedTouchIconUrl != null) {
          webviewParams!.onReceivedTouchIconUrl!(
            _controllerFromPlatform,
            uri,
            precomposed,
          );
        } else {
          // ignore: deprecated_member_use_from_same_package
          webviewParams!.androidOnReceivedTouchIconUrl!(
            _controllerFromPlatform,
            uri,
            precomposed,
          );
        }
      } else {
        _inAppBrowserEventHandler!.onReceivedTouchIconUrl(uri, precomposed);
        // ignore: deprecated_member_use_from_same_package
        _inAppBrowserEventHandler!.androidOnReceivedTouchIconUrl(
          uri,
          precomposed,
        );
      }
    }
  }

  void _onReceivedLoginRequest(String? realm, String? account, String? args) {
    final arguments = <String, dynamic>{
      'realm': realm,
      'account': account,
      'args': args,
    };
    _logEvent('onReceivedLoginRequest', arguments);
    if ((webviewParams != null &&
            (webviewParams!.onReceivedLoginRequest != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnReceivedLoginRequest != null)) ||
        _inAppBrowserEventHandler != null) {
      LoginRequest loginRequest = LoginRequest.fromMap(arguments)!;

      if (webviewParams != null) {
        if (webviewParams!.onReceivedLoginRequest != null) {
          webviewParams!.onReceivedLoginRequest!(
            _controllerFromPlatform,
            loginRequest,
          );
        } else {
          // ignore: deprecated_member_use_from_same_package
          webviewParams!.androidOnReceivedLoginRequest!(
            _controllerFromPlatform,
            loginRequest,
          );
        }
      } else {
        _inAppBrowserEventHandler!.onReceivedLoginRequest(loginRequest);
        // ignore: deprecated_member_use_from_same_package
        _inAppBrowserEventHandler!.androidOnReceivedLoginRequest(loginRequest);
      }
    }
  }

  void _onPermissionRequestCanceled(String origin, List<String?> resources) {
    final arguments = <String, dynamic>{
      'origin': origin,
      'resources': resources,
    };
    _logEvent('onPermissionRequestCanceled', arguments);
    if ((webviewParams != null &&
            webviewParams!.onPermissionRequestCanceled != null) ||
        _inAppBrowserEventHandler != null) {
      PermissionRequest permissionRequest = PermissionRequest.fromMap(
        arguments,
      )!;

      if (webviewParams != null &&
          webviewParams!.onPermissionRequestCanceled != null) {
        webviewParams!.onPermissionRequestCanceled!(
          _controllerFromPlatform,
          permissionRequest,
        );
      } else {
        _inAppBrowserEventHandler!.onPermissionRequestCanceled(
          permissionRequest,
        );
      }
    }
  }

  void _onRequestFocus() {
    _logEvent('onRequestFocus', const <String, dynamic>{});
    if ((webviewParams != null && webviewParams!.onRequestFocus != null) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null && webviewParams!.onRequestFocus != null) {
        webviewParams!.onRequestFocus!(_controllerFromPlatform);
      } else {
        _inAppBrowserEventHandler!.onRequestFocus();
      }
    }
  }

  void _onUpdateVisitedHistory(String? url, bool isReload) {
    _logEvent('onUpdateVisitedHistory', {'url': url, 'isReload': isReload});
    if ((webviewParams != null &&
            webviewParams!.onUpdateVisitedHistory != null) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;
      if (webviewParams != null &&
          webviewParams!.onUpdateVisitedHistory != null) {
        webviewParams!.onUpdateVisitedHistory!(
          _controllerFromPlatform,
          uri,
          isReload,
        );
      } else {
        _inAppBrowserEventHandler!.onUpdateVisitedHistory(uri, isReload);
      }
    }
  }

  void _onPageCommitVisible(String? url) {
    _logEvent('onPageCommitVisible', {'url': url});
    if ((webviewParams != null && webviewParams!.onPageCommitVisible != null) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;
      if (webviewParams != null && webviewParams!.onPageCommitVisible != null) {
        webviewParams!.onPageCommitVisible!(_controllerFromPlatform, uri);
      } else {
        _inAppBrowserEventHandler!.onPageCommitVisible(uri);
      }
    }
  }

  void _onLongPressHitTestResult(pigeon.AndroidHitTestResult data) {
    final arguments = <String, dynamic>{'type': data.type, 'extra': data.extra};
    _logEvent('onLongPressHitTestResult', arguments);
    if ((webviewParams != null &&
            webviewParams!.onLongPressHitTestResult != null) ||
        _inAppBrowserEventHandler != null) {
      InAppWebViewHitTestResult hitTestResult =
          InAppWebViewHitTestResult.fromMap(arguments)!;

      if (webviewParams != null &&
          webviewParams!.onLongPressHitTestResult != null) {
        webviewParams!.onLongPressHitTestResult!(
          _controllerFromPlatform,
          hitTestResult,
        );
      } else {
        _inAppBrowserEventHandler!.onLongPressHitTestResult(hitTestResult);
      }
    }
  }

  void _onEnterFullscreen() {
    _logEvent('onEnterFullscreen', const <String, dynamic>{});
    if (webviewParams != null && webviewParams!.onEnterFullscreen != null) {
      webviewParams!.onEnterFullscreen!(_controllerFromPlatform);
    } else if (_inAppBrowserEventHandler != null) {
      _inAppBrowserEventHandler!.onEnterFullscreen();
    }
  }

  void _onExitFullscreen() {
    _logEvent('onExitFullscreen', const <String, dynamic>{});
    if (webviewParams != null && webviewParams!.onExitFullscreen != null) {
      webviewParams!.onExitFullscreen!(_controllerFromPlatform);
    } else if (_inAppBrowserEventHandler != null) {
      _inAppBrowserEventHandler!.onExitFullscreen();
    }
  }

  void _onOverScrolled(int x, int y, bool clampedX, bool clampedY) {
    _logEvent('onOverScrolled', {
      'x': x,
      'y': y,
      'clampedX': clampedX,
      'clampedY': clampedY,
    });
    if ((webviewParams != null && webviewParams!.onOverScrolled != null) ||
        _inAppBrowserEventHandler != null) {
      if (webviewParams != null && webviewParams!.onOverScrolled != null) {
        webviewParams!.onOverScrolled!(
          _controllerFromPlatform,
          x,
          y,
          clampedX,
          clampedY,
        );
      } else {
        _inAppBrowserEventHandler!.onOverScrolled(x, y, clampedX, clampedY);
      }
    }
  }

  void _onFindResultReceived() {
    // The WebView-level find event is deprecated and was always ignored; the
    // `FindInteractionController` has its own typed event.
  }

  // Typed events with a reply (`InAppWebViewFlutterApi`, part B). A null reply
  // means that Dart has no answer, and Java runs the default behaviour of the
  // event, like before.

  Future<int?> _shouldOverrideUrlLoading(
    pigeon.AndroidNavigationAction navigationActionData,
  ) async {
    _logEventLazy(
      'shouldOverrideUrlLoading',
      () => navigationActionFromApi(navigationActionData).toMap(),
    );
    if ((webviewParams != null &&
            webviewParams!.shouldOverrideUrlLoading != null) ||
        _inAppBrowserEventHandler != null) {
      final navigationAction = navigationActionFromApi(navigationActionData);

      if (webviewParams != null &&
          webviewParams!.shouldOverrideUrlLoading != null) {
        return (await webviewParams!.shouldOverrideUrlLoading!(
          _controllerFromPlatform,
          navigationAction,
        ))?.toNativeValue();
      }
      return (await _inAppBrowserEventHandler!.shouldOverrideUrlLoading(
        navigationAction,
      ))?.toNativeValue();
    }
    return null;
  }

  Future<bool?> _onCreateWindow(
    pigeon.AndroidCreateWindowAction createWindowActionData,
  ) async {
    _logEventLazy(
      'onCreateWindow',
      () => createWindowActionFromApi(createWindowActionData).toMap(),
    );
    if ((webviewParams != null && webviewParams!.onCreateWindow != null) ||
        _inAppBrowserEventHandler != null) {
      final createWindowAction = createWindowActionFromApi(
        createWindowActionData,
      );

      if (webviewParams != null && webviewParams!.onCreateWindow != null) {
        return await webviewParams!.onCreateWindow!(
          _controllerFromPlatform,
          createWindowAction,
        );
      } else {
        return await _inAppBrowserEventHandler!.onCreateWindow(
          createWindowAction,
        );
      }
    }
    return null;
  }

  Future<pigeon.AndroidGeolocationPermissionShowPromptResponse?>
  _onGeolocationPermissionsShowPrompt(String origin) async {
    _logEvent('onGeolocationPermissionsShowPrompt', {'origin': origin});
    if ((webviewParams != null &&
            (webviewParams!.onGeolocationPermissionsShowPrompt != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnGeolocationPermissionsShowPrompt !=
                    null)) ||
        _inAppBrowserEventHandler != null) {
      GeolocationPermissionShowPromptResponse? response;
      if (webviewParams != null) {
        if (webviewParams!.onGeolocationPermissionsShowPrompt != null) {
          response = await webviewParams!.onGeolocationPermissionsShowPrompt!(
            _controllerFromPlatform,
            origin,
          );
        } else {
          response =
              await webviewParams!
                  // ignore: deprecated_member_use_from_same_package
                  .androidOnGeolocationPermissionsShowPrompt!(
                _controllerFromPlatform,
                origin,
              );
        }
      } else {
        response =
            (await _inAppBrowserEventHandler!
                .onGeolocationPermissionsShowPrompt(origin)) ??
            (await _inAppBrowserEventHandler!
            // ignore: deprecated_member_use_from_same_package
            .androidOnGeolocationPermissionsShowPrompt(origin));
      }
      if (response == null) return null;
      return pigeon.AndroidGeolocationPermissionShowPromptResponse(
        origin: response.origin,
        allow: response.allow,
        retain: response.retain,
      );
    }
    return null;
  }

  Future<pigeon.AndroidPermissionResponse?> _onPermissionRequest(
    String origin,
    List<String?> resources,
  ) async {
    final arguments = <String, dynamic>{
      'origin': origin,
      'resources': resources,
      'frame': null,
    };
    _logEvent('onPermissionRequest', arguments);
    final callback = webviewParams?.onPermissionRequest;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return null;
    final permission = PermissionRequest.fromMap(arguments)!;
    final PermissionResponse? response = callback != null
        ? await callback(_controllerFromPlatform, permission)
        : await browser?.onPermissionRequest(permission);
    if (response == null) return null;
    return pigeon.AndroidPermissionResponse(
      resources: response.resources
          .map((resource) => resource.toNativeValue() as String?)
          .toList(),
      action: response.action?.toNativeValue(),
    );
  }

  Future<int?> _onRenderProcessUnresponsive(String? url) async {
    _logEvent('onRenderProcessUnresponsive', {'url': url});
    if ((webviewParams != null &&
            (webviewParams!.onRenderProcessUnresponsive != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnRenderProcessUnresponsive != null)) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;

      if (webviewParams != null) {
        if (webviewParams!.onRenderProcessUnresponsive != null) {
          return (await webviewParams!.onRenderProcessUnresponsive!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        } else {
          // ignore: deprecated_member_use_from_same_package
          return (await webviewParams!.androidOnRenderProcessUnresponsive!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        }
      } else {
        return ((await _inAppBrowserEventHandler!.onRenderProcessUnresponsive(
                  uri,
                )) ??
                (await _inAppBrowserEventHandler!
                // ignore: deprecated_member_use_from_same_package
                .androidOnRenderProcessUnresponsive(uri)))
            ?.toNativeValue();
      }
    }
    return null;
  }

  Future<int?> _onRenderProcessResponsive(String? url) async {
    _logEvent('onRenderProcessResponsive', {'url': url});
    if ((webviewParams != null &&
            (webviewParams!.onRenderProcessResponsive != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnRenderProcessResponsive != null)) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;

      if (webviewParams != null) {
        if (webviewParams!.onRenderProcessResponsive != null) {
          return (await webviewParams!.onRenderProcessResponsive!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        } else {
          // ignore: deprecated_member_use_from_same_package
          return (await webviewParams!.androidOnRenderProcessResponsive!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        }
      } else {
        return ((await _inAppBrowserEventHandler!.onRenderProcessResponsive(
                  uri,
                )) ??
                (await _inAppBrowserEventHandler!
                // ignore: deprecated_member_use_from_same_package
                .androidOnRenderProcessResponsive(uri)))
            ?.toNativeValue();
      }
    }
    return null;
  }

  Future<int?> _onFormResubmission(String? url) async {
    _logEvent('onFormResubmission', {'url': url});
    if ((webviewParams != null &&
            (webviewParams!.onFormResubmission != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnFormResubmission != null)) ||
        _inAppBrowserEventHandler != null) {
      WebUri? uri = url != null ? WebUri(url) : null;

      if (webviewParams != null) {
        if (webviewParams!.onFormResubmission != null) {
          return (await webviewParams!.onFormResubmission!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        } else {
          // ignore: deprecated_member_use_from_same_package
          return (await webviewParams!.androidOnFormResubmission!(
            _controllerFromPlatform,
            uri,
          ))?.toNativeValue();
        }
      } else {
        return ((await _inAppBrowserEventHandler!.onFormResubmission(uri)) ??
                // ignore: deprecated_member_use_from_same_package
                (await _inAppBrowserEventHandler!.androidOnFormResubmission(
                  uri,
                )))
            ?.toNativeValue();
      }
    }
    return null;
  }

  Future<pigeon.AndroidJsAlertResponse?> _onJsAlert(
    String? url,
    String? message,
    bool? isMainFrame,
  ) async {
    final arguments = <String, dynamic>{
      'url': url,
      'message': message,
      'isMainFrame': isMainFrame,
    };
    _logEvent('onJsAlert', arguments);
    if ((webviewParams != null && webviewParams!.onJsAlert != null) ||
        _inAppBrowserEventHandler != null) {
      final jsAlertRequest = JsAlertRequest.fromMap(arguments)!;

      final JsAlertResponse? response;
      if (webviewParams != null && webviewParams!.onJsAlert != null) {
        response = await webviewParams!.onJsAlert!(
          _controllerFromPlatform,
          jsAlertRequest,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onJsAlert(jsAlertRequest);
      }
      if (response == null) return null;
      return pigeon.AndroidJsAlertResponse(
        message: response.message,
        confirmButtonTitle: response.confirmButtonTitle,
        handledByClient: response.handledByClient,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidJsConfirmResponse?> _onJsConfirm(
    String? url,
    String? message,
    bool? isMainFrame,
  ) async {
    final arguments = <String, dynamic>{
      'url': url,
      'message': message,
      'isMainFrame': isMainFrame,
    };
    _logEvent('onJsConfirm', arguments);
    if ((webviewParams != null && webviewParams!.onJsConfirm != null) ||
        _inAppBrowserEventHandler != null) {
      final jsConfirmRequest = JsConfirmRequest.fromMap(arguments)!;

      final JsConfirmResponse? response;
      if (webviewParams != null && webviewParams!.onJsConfirm != null) {
        response = await webviewParams!.onJsConfirm!(
          _controllerFromPlatform,
          jsConfirmRequest,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onJsConfirm(
          jsConfirmRequest,
        );
      }
      if (response == null) return null;
      return pigeon.AndroidJsConfirmResponse(
        message: response.message,
        confirmButtonTitle: response.confirmButtonTitle,
        cancelButtonTitle: response.cancelButtonTitle,
        handledByClient: response.handledByClient,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidJsPromptResponse?> _onJsPrompt(
    String? url,
    String? message,
    String? defaultValue,
    bool? isMainFrame,
  ) async {
    final arguments = <String, dynamic>{
      'url': url,
      'message': message,
      'defaultValue': defaultValue,
      'isMainFrame': isMainFrame,
    };
    _logEvent('onJsPrompt', arguments);
    if ((webviewParams != null && webviewParams!.onJsPrompt != null) ||
        _inAppBrowserEventHandler != null) {
      final jsPromptRequest = JsPromptRequest.fromMap(arguments)!;

      final JsPromptResponse? response;
      if (webviewParams != null && webviewParams!.onJsPrompt != null) {
        response = await webviewParams!.onJsPrompt!(
          _controllerFromPlatform,
          jsPromptRequest,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onJsPrompt(jsPromptRequest);
      }
      if (response == null) return null;
      return pigeon.AndroidJsPromptResponse(
        message: response.message,
        defaultValue: response.defaultValue,
        confirmButtonTitle: response.confirmButtonTitle,
        cancelButtonTitle: response.cancelButtonTitle,
        handledByClient: response.handledByClient,
        value: response.value,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidJsBeforeUnloadResponse?> _onJsBeforeUnload(
    String? url,
    String? message,
  ) async {
    final arguments = <String, dynamic>{'url': url, 'message': message};
    _logEvent('onJsBeforeUnload', arguments);
    if ((webviewParams != null &&
            (webviewParams!.onJsBeforeUnload != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnJsBeforeUnload != null)) ||
        _inAppBrowserEventHandler != null) {
      final jsBeforeUnloadRequest = JsBeforeUnloadRequest.fromMap(arguments)!;

      final JsBeforeUnloadResponse? response;
      if (webviewParams != null) {
        if (webviewParams!.onJsBeforeUnload != null) {
          response = await webviewParams!.onJsBeforeUnload!(
            _controllerFromPlatform,
            jsBeforeUnloadRequest,
          );
        } else {
          // ignore: deprecated_member_use_from_same_package
          response = await webviewParams!.androidOnJsBeforeUnload!(
            _controllerFromPlatform,
            jsBeforeUnloadRequest,
          );
        }
      } else {
        response =
            (await _inAppBrowserEventHandler!.onJsBeforeUnload(
              jsBeforeUnloadRequest,
            )) ??
            // ignore: deprecated_member_use_from_same_package
            (await _inAppBrowserEventHandler!.androidOnJsBeforeUnload(
              jsBeforeUnloadRequest,
            ));
      }
      if (response == null) return null;
      return pigeon.AndroidJsBeforeUnloadResponse(
        message: response.message,
        confirmButtonTitle: response.confirmButtonTitle,
        cancelButtonTitle: response.cancelButtonTitle,
        handledByClient: response.handledByClient,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidSafeBrowsingResponse?> _onSafeBrowsingHit(
    String url,
    int threatTypeValue,
  ) async {
    _logEvent('onSafeBrowsingHit', {'url': url, 'threatType': threatTypeValue});
    if ((webviewParams != null &&
            (webviewParams!.onSafeBrowsingHit != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidOnSafeBrowsingHit != null)) ||
        _inAppBrowserEventHandler != null) {
      SafeBrowsingThreat? threatType = SafeBrowsingThreat.fromNativeValue(
        threatTypeValue,
      );
      WebUri uri = WebUri(url);

      final SafeBrowsingResponse? response;
      if (webviewParams != null) {
        if (webviewParams!.onSafeBrowsingHit != null) {
          response = await webviewParams!.onSafeBrowsingHit!(
            _controllerFromPlatform,
            uri,
            threatType,
          );
        } else {
          // ignore: deprecated_member_use_from_same_package
          response = await webviewParams!.androidOnSafeBrowsingHit!(
            _controllerFromPlatform,
            uri,
            threatType,
          );
        }
      } else {
        response =
            (await _inAppBrowserEventHandler!.onSafeBrowsingHit(
              uri,
              threatType,
            )) ??
            // ignore: deprecated_member_use_from_same_package
            (await _inAppBrowserEventHandler!.androidOnSafeBrowsingHit(
              uri,
              threatType,
            ));
      }
      if (response == null) return null;
      return pigeon.AndroidSafeBrowsingResponse(
        report: response.report,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidHttpAuthResponse?> _onReceivedHttpAuthRequest(
    pigeon.AndroidHttpAuthenticationChallenge challengeData,
  ) async {
    _logEventLazy(
      'onReceivedHttpAuthRequest',
      () => httpAuthenticationChallengeFromApi(challengeData).toMap(),
    );
    if ((webviewParams != null &&
            webviewParams!.onReceivedHttpAuthRequest != null) ||
        _inAppBrowserEventHandler != null) {
      final challenge = httpAuthenticationChallengeFromApi(challengeData);

      final HttpAuthResponse? response;
      if (webviewParams != null &&
          webviewParams!.onReceivedHttpAuthRequest != null) {
        response = await webviewParams!.onReceivedHttpAuthRequest!(
          _controllerFromPlatform,
          challenge,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onReceivedHttpAuthRequest(
          challenge,
        );
      }
      if (response == null) return null;
      return pigeon.AndroidHttpAuthResponse(
        username: response.username,
        password: response.password,
        permanentPersistence: response.permanentPersistence,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidServerTrustAuthResponse?>
  _onReceivedServerTrustAuthRequest(
    pigeon.AndroidServerTrustChallenge challengeData,
  ) async {
    _logEventLazy(
      'onReceivedServerTrustAuthRequest',
      () => serverTrustChallengeFromApi(challengeData).toMap(),
    );
    if ((webviewParams != null &&
            webviewParams!.onReceivedServerTrustAuthRequest != null) ||
        _inAppBrowserEventHandler != null) {
      final challenge = serverTrustChallengeFromApi(challengeData);

      final ServerTrustAuthResponse? response;
      if (webviewParams != null &&
          webviewParams!.onReceivedServerTrustAuthRequest != null) {
        response = await webviewParams!.onReceivedServerTrustAuthRequest!(
          _controllerFromPlatform,
          challenge,
        );
      } else {
        response = await _inAppBrowserEventHandler!
            .onReceivedServerTrustAuthRequest(challenge);
      }
      if (response == null) return null;
      return pigeon.AndroidServerTrustAuthResponse(
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<pigeon.AndroidClientCertResponse?> _onReceivedClientCertRequest(
    pigeon.AndroidClientCertChallenge challengeData,
  ) async {
    _logEventLazy(
      'onReceivedClientCertRequest',
      () => clientCertChallengeFromApi(challengeData).toMap(),
    );
    if ((webviewParams != null &&
            webviewParams!.onReceivedClientCertRequest != null) ||
        _inAppBrowserEventHandler != null) {
      final challenge = clientCertChallengeFromApi(challengeData);

      final ClientCertResponse? response;
      if (webviewParams != null &&
          webviewParams!.onReceivedClientCertRequest != null) {
        response = await webviewParams!.onReceivedClientCertRequest!(
          _controllerFromPlatform,
          challenge,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onReceivedClientCertRequest(
          challenge,
        );
      }
      if (response == null) return null;
      return pigeon.AndroidClientCertResponse(
        certificatePath: response.certificatePath,
        certificatePassword: response.certificatePassword,
        keyStoreType: response.keyStoreType,
        action: response.action?.toNativeValue(),
      );
    }
    return null;
  }

  Future<bool?> _onPrintRequest(String? url, String? printJobId) async {
    _logEvent('onPrintRequest', {'url': url, 'printJobId': printJobId});
    final callback = webviewParams?.onPrintRequest;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return null;
    final uri = url == null ? null : WebUri(url);
    final printJob = printJobId == null
        ? null
        : AndroidPrintJobController(
            AndroidPrintJobControllerCreationParams(id: printJobId),
          );
    return callback != null
        ? await callback(_controllerFromPlatform, uri, printJob)
        : await browser?.onPrintRequest(uri, printJob);
  }

  Future<String?> _onCallJsHandler(
    String handlerName,
    pigeon.AndroidJavaScriptHandlerFunctionData data,
  ) async {
    final handlerDataMap = <String, dynamic>{
      'origin': data.origin,
      'requestUrl': data.requestUrl,
      'isMainFrame': data.isMainFrame,
      // decode args to json
      'args': jsonDecode(data.args),
    };
    final handlerData = JavaScriptHandlerFunctionData.fromMap(handlerDataMap)!;

    _debugLog(handlerName, handlerData);

    switch (handlerName) {
      case "onLoadResource":
        if ((webviewParams != null && webviewParams!.onLoadResource != null) ||
            _inAppBrowserEventHandler != null) {
          Map<String, dynamic> arguments = handlerData.args[0]
              .cast<String, dynamic>();
          arguments["startTime"] = arguments["startTime"] is int
              ? arguments["startTime"].toDouble()
              : arguments["startTime"];
          arguments["duration"] = arguments["duration"] is int
              ? arguments["duration"].toDouble()
              : arguments["duration"];

          var response = LoadedResource.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.onLoadResource != null) {
            webviewParams!.onLoadResource!(_controllerFromPlatform, response);
          } else {
            _inAppBrowserEventHandler!.onLoadResource(response);
          }
        }
        return null;
      case "shouldInterceptAjaxRequest":
        if ((webviewParams != null &&
                webviewParams!.shouldInterceptAjaxRequest != null) ||
            _inAppBrowserEventHandler != null) {
          Map<String, dynamic> arguments = handlerData.args[0]
              .cast<String, dynamic>();
          AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null &&
              webviewParams!.shouldInterceptAjaxRequest != null) {
            return jsonEncode(
              await params.webviewParams!.shouldInterceptAjaxRequest!(
                _controllerFromPlatform,
                request,
              ),
            );
          } else {
            return jsonEncode(
              await _inAppBrowserEventHandler!.shouldInterceptAjaxRequest(
                request,
              ),
            );
          }
        }
        return null;
      case "onAjaxReadyStateChange":
        if ((webviewParams != null &&
                webviewParams!.onAjaxReadyStateChange != null) ||
            _inAppBrowserEventHandler != null) {
          Map<String, dynamic> arguments = handlerData.args[0]
              .cast<String, dynamic>();
          AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null &&
              webviewParams!.onAjaxReadyStateChange != null) {
            return jsonEncode(
              (await webviewParams!.onAjaxReadyStateChange!(
                _controllerFromPlatform,
                request,
              ))?.toNativeValue(),
            );
          } else {
            return jsonEncode(
              (await _inAppBrowserEventHandler!.onAjaxReadyStateChange(request))
                  ?.toNativeValue(),
            );
          }
        }
        return null;
      case "onAjaxProgress":
        if ((webviewParams != null && webviewParams!.onAjaxProgress != null) ||
            _inAppBrowserEventHandler != null) {
          Map<String, dynamic> arguments = handlerData.args[0]
              .cast<String, dynamic>();
          AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.onAjaxProgress != null) {
            return jsonEncode(
              (await webviewParams!.onAjaxProgress!(
                _controllerFromPlatform,
                request,
              ))?.toNativeValue(),
            );
          } else {
            return jsonEncode(
              (await _inAppBrowserEventHandler!.onAjaxProgress(request))
                  ?.toNativeValue(),
            );
          }
        }
        return null;
      case "shouldInterceptFetchRequest":
        if ((webviewParams != null &&
                webviewParams!.shouldInterceptFetchRequest != null) ||
            _inAppBrowserEventHandler != null) {
          Map<String, dynamic> arguments = handlerData.args[0]
              .cast<String, dynamic>();
          FetchRequest request = FetchRequest.fromMap(arguments)!;

          if (webviewParams != null &&
              webviewParams!.shouldInterceptFetchRequest != null) {
            return jsonEncode(
              await webviewParams!.shouldInterceptFetchRequest!(
                _controllerFromPlatform,
                request,
              ),
            );
          } else {
            return jsonEncode(
              await _inAppBrowserEventHandler!.shouldInterceptFetchRequest(
                request,
              ),
            );
          }
        }
        return null;
      case "onWindowFocus":
        if (webviewParams != null && webviewParams!.onWindowFocus != null) {
          webviewParams!.onWindowFocus!(_controllerFromPlatform);
        } else if (_inAppBrowserEventHandler != null) {
          _inAppBrowserEventHandler!.onWindowFocus();
        }
        return null;
      case "onWindowBlur":
        if (webviewParams != null && webviewParams!.onWindowBlur != null) {
          webviewParams!.onWindowBlur!(_controllerFromPlatform);
        } else if (_inAppBrowserEventHandler != null) {
          _inAppBrowserEventHandler!.onWindowBlur();
        }
        return null;
      case "onInjectedScriptLoaded":
        String id = handlerData.args[0];
        var onLoadCallback = _injectedScriptsFromURL[id]?.onLoad;
        if ((webviewParams != null || _inAppBrowserEventHandler != null) &&
            onLoadCallback != null) {
          onLoadCallback();
        }
        return null;
      case "onInjectedScriptError":
        String id = handlerData.args[0];
        var onErrorCallback = _injectedScriptsFromURL[id]?.onError;
        if ((webviewParams != null || _inAppBrowserEventHandler != null) &&
            onErrorCallback != null) {
          onErrorCallback();
        }
        return null;
    }

    if (_javaScriptHandlersMap.containsKey(handlerName)) {
      // convert result to json
      try {
        dynamic jsHandlerResult;
        if (_javaScriptHandlersMap[handlerName] is JavaScriptHandlerCallback) {
          jsHandlerResult =
              await (_javaScriptHandlersMap[handlerName]
                  as JavaScriptHandlerCallback)(handlerData.args);
        } else if (_javaScriptHandlersMap[handlerName]
            is JavaScriptHandlerFunction) {
          jsHandlerResult =
              await (_javaScriptHandlersMap[handlerName]
                  as JavaScriptHandlerFunction)(handlerData);
        } else {
          jsHandlerResult = await _javaScriptHandlersMap[handlerName]!();
        }
        return jsonEncode(jsHandlerResult);
      } catch (error, stacktrace) {
        developer.log(
          '$error\n$stacktrace',
          name: 'JavaScript Handler "$handlerName"',
        );
        throw Exception(error.toString().replaceFirst('Exception: ', ''));
      }
    }
    return null;
  }

  // Typed events of part C (`InAppWebViewFlutterApi`): request interception,
  // context menu and file chooser. The events that only exist on iOS
  // (navigation response, deprecated TLS, web content process, server
  // redirect, media capture state and content size) were never sent by Java
  // and are gone with the old method call switch.

  Future<pigeon.AndroidWebResourceResponse?> _shouldInterceptRequest(
    pigeon.AndroidWebResourceRequest requestData,
  ) async {
    _logEventLazy(
      'shouldInterceptRequest',
      () => webResourceRequestFromApi(requestData).toMap(),
    );
    if ((webviewParams != null &&
            (webviewParams!.shouldInterceptRequest != null ||
                // ignore: deprecated_member_use_from_same_package
                webviewParams!.androidShouldInterceptRequest != null)) ||
        _inAppBrowserEventHandler != null) {
      final request = webResourceRequestFromApi(requestData);

      final WebResourceResponse? response;
      if (webviewParams != null) {
        if (webviewParams!.shouldInterceptRequest != null) {
          response = await webviewParams!.shouldInterceptRequest!(
            _controllerFromPlatform,
            request,
          );
        } else {
          // ignore: deprecated_member_use_from_same_package
          response = await webviewParams!.androidShouldInterceptRequest!(
            _controllerFromPlatform,
            request,
          );
        }
      } else {
        response =
            (await _inAppBrowserEventHandler!.shouldInterceptRequest(
              request,
            )) ??
            (await _inAppBrowserEventHandler!.androidShouldInterceptRequest(
              request,
            ));
      }
      return response == null ? null : webResourceResponseToApi(response);
    }
    return null;
  }

  Future<pigeon.AndroidCustomSchemeResponse?> _onLoadResourceWithCustomScheme(
    pigeon.AndroidWebResourceRequest requestData,
  ) async {
    _logEventLazy('onLoadResourceWithCustomScheme', () {
      return {'request': webResourceRequestFromApi(requestData).toMap()};
    });
    final callback = webviewParams?.onLoadResourceWithCustomScheme;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return null;
    final request = webResourceRequestFromApi(requestData);
    final response = callback != null
        ? await callback(_controllerFromPlatform, request)
        : await browser?.onLoadResourceWithCustomScheme(request);
    if (response == null) return null;
    return pigeon.AndroidCustomSchemeResponse(
      data: response.data,
      contentType: response.contentType,
      contentEncoding: response.contentEncoding,
    );
  }

  // The context menu of the WebView params wins over the one of the browser.
  ContextMenu? get _eventContextMenu {
    if (webviewParams != null && webviewParams!.contextMenu != null) {
      return webviewParams!.contextMenu;
    } else if (_inAppBrowserEventHandler != null &&
        _inAppBrowser!.contextMenu != null) {
      return _inAppBrowser!.contextMenu;
    }
    return null;
  }

  void _onCreateContextMenu(pigeon.AndroidHitTestResult data) {
    final arguments = <String, dynamic>{'type': data.type, 'extra': data.extra};
    _logEvent('onCreateContextMenu', arguments);
    final contextMenu = _eventContextMenu;
    if (contextMenu != null && contextMenu.onCreateContextMenu != null) {
      final hitTestResult = InAppWebViewHitTestResult.fromMap(arguments)!;
      contextMenu.onCreateContextMenu!(hitTestResult);
    }
  }

  void _onHideContextMenu() {
    _logEvent('onHideContextMenu', const <String, dynamic>{});
    final contextMenu = _eventContextMenu;
    if (contextMenu != null && contextMenu.onHideContextMenu != null) {
      contextMenu.onHideContextMenu!();
    }
  }

  void _onContextMenuActionItemClicked(int id, int androidId, String? title) {
    _logEvent('onContextMenuActionItemClicked', <String, dynamic>{
      'id': id,
      'androidId': androidId,
      'iosId': null,
      'title': title,
    });
    final contextMenu = _eventContextMenu;
    if (contextMenu != null) {
      ContextMenuItem menuItemClicked = ContextMenuItem(
        id: id,
        // ignore: deprecated_member_use_from_same_package
        androidId: androidId,
        // ignore: deprecated_member_use_from_same_package
        iosId: null,
        title: title ?? '',
        action: null,
      );

      for (var menuItem in contextMenu.menuItems) {
        if (menuItem.id == id) {
          menuItemClicked = menuItem;
          if (menuItem.action != null) {
            menuItem.action!();
          }
          break;
        }
      }

      if (contextMenu.onContextMenuActionItemClicked != null) {
        contextMenu.onContextMenuActionItemClicked!(menuItemClicked);
      }
    }
  }

  Future<pigeon.AndroidShowFileChooserResponse?> _onShowFileChooser(
    pigeon.AndroidShowFileChooserRequest requestData,
  ) async {
    _logEventLazy(
      'onShowFileChooser',
      () => showFileChooserRequestFromApi(requestData).toMap(),
    );
    if ((webviewParams != null && webviewParams!.onShowFileChooser != null) ||
        _inAppBrowserEventHandler != null) {
      final request = showFileChooserRequestFromApi(requestData);

      final ShowFileChooserResponse? response;
      if (webviewParams != null && webviewParams!.onShowFileChooser != null) {
        response = await webviewParams!.onShowFileChooser!(
          _controllerFromPlatform,
          request,
        );
      } else {
        response = await _inAppBrowserEventHandler!.onShowFileChooser(request);
      }
      if (response == null) return null;
      return pigeon.AndroidShowFileChooserResponse(
        handledByClient: response.handledByClient,
        filePaths: response.filePaths,
      );
    }
    return null;
  }

  void _init(PlatformInAppWebViewControllerCreationParams params) {
    _controllerFromPlatform =
        params.webviewParams?.controllerFromPlatform?.call(this) ?? this;

    webStorage = AndroidWebStorage(
      AndroidWebStorageCreationParams(
        localStorage: AndroidLocalStorage.defaultStorage(controller: this),
        sessionStorage: AndroidSessionStorage.defaultStorage(controller: this),
      ),
    );

    if (params.webviewParams is PlatformInAppWebViewWidgetCreationParams) {
      final keepAlive =
          (params.webviewParams as PlatformInAppWebViewWidgetCreationParams)
              .keepAlive;
      if (keepAlive != null) {
        InAppWebViewControllerKeepAliveProps? props = _keepAliveMap[keepAlive];
        if (props == null) {
          // save controller properties to restore it later
          _keepAliveMap[keepAlive] = InAppWebViewControllerKeepAliveProps(
            injectedScriptsFromURL: _injectedScriptsFromURL,
            javaScriptHandlersMap: _javaScriptHandlersMap,
            userScripts: _userScripts,
            webMessageListenerObjNames: _webMessageListenerObjNames,
            webMessageChannels: _webMessageChannels,
            webMessageListeners: _webMessageListeners,
          );
        } else {
          // restore controller properties
          _injectedScriptsFromURL = props.injectedScriptsFromURL;
          _javaScriptHandlersMap = props.javaScriptHandlersMap;
          _userScripts = props.userScripts;
          _webMessageListenerObjNames = props.webMessageListenerObjNames;
          _webMessageChannels =
              props.webMessageChannels as Set<AndroidWebMessageChannel>;
          _webMessageListeners =
              props.webMessageListeners as Set<AndroidWebMessageListener>;
        }
      }
    }
  }

  bool _isUrlAbsolute(String url) {
    return url.startsWith("http://") || url.startsWith("https://");
  }
}

/// Object specifying creation parameters for creating a [AndroidInAppWebViewController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformInAppWebViewControllerCreationParams] for
/// more information.
@immutable
class AndroidInAppWebViewControllerCreationParams
    extends PlatformInAppWebViewControllerCreationParams {
  /// Creates a new [AndroidInAppWebViewControllerCreationParams] instance.
  const AndroidInAppWebViewControllerCreationParams({
    required super.id,
    super.webviewParams,
  });

  /// Creates a [AndroidInAppWebViewControllerCreationParams] instance based on [PlatformInAppWebViewControllerCreationParams].
  factory AndroidInAppWebViewControllerCreationParams.fromPlatformInAppWebViewControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformInAppWebViewControllerCreationParams params,
  ) {
    return AndroidInAppWebViewControllerCreationParams(
      id: params.id,
      webviewParams: params.webviewParams,
    );
  }
}

/// Receives the typed `InAppWebViewFlutterApi` events of one WebView. After
/// the controller is disposed (a keep alive WebView keeps its registration
/// until the next controller replaces it) the events are ignored, like the old
/// channel handler did.
class _InAppWebViewEvents implements pigeon.InAppWebViewFlutterApi {
  _InAppWebViewEvents(this._controller);

  final AndroidInAppWebViewController _controller;

  bool get _active => !_controller._disposed;

  @override
  void onLoadStart(String? url) => _notify(() => _controller._onLoadStart(url));

  @override
  void onLoadStop(String? url) => _notify(() => _controller._onLoadStop(url));

  @override
  void onProgressChanged(int progress) =>
      _notify(() => _controller._onProgressChanged(progress));

  @override
  void onTitleChanged(String? title) =>
      _notify(() => _controller._onTitleChanged(title));

  @override
  void onUpdateVisitedHistory(String? url, bool isReload) =>
      _notify(() => _controller._onUpdateVisitedHistory(url, isReload));

  @override
  void onPageCommitVisible(String? url) =>
      _notify(() => _controller._onPageCommitVisible(url));

  @override
  void onReceivedError(
    pigeon.AndroidWebResourceRequest request,
    pigeon.AndroidWebResourceError error,
  ) => _notify(() => _controller._onReceivedError(request, error));

  @override
  void onReceivedHttpError(
    pigeon.AndroidWebResourceRequest request,
    pigeon.AndroidWebResourceResponse errorResponse,
  ) => _notify(() => _controller._onReceivedHttpError(request, errorResponse));

  @override
  void onConsoleMessage(String? message, int messageLevel) =>
      _notify(() => _controller._onConsoleMessage(message, messageLevel));

  @override
  void onScrollChanged(int x, int y) =>
      _notify(() => _controller._onScrollChanged(x, y));

  @override
  void onOverScrolled(int x, int y, bool clampedX, bool clampedY) =>
      _notify(() => _controller._onOverScrolled(x, y, clampedX, clampedY));

  @override
  void onZoomScaleChanged(double oldScale, double newScale) =>
      _notify(() => _controller._onZoomScaleChanged(oldScale, newScale));

  @override
  void onReceivedIcon(Uint8List icon) =>
      _notify(() => _controller._onReceivedIcon(icon));

  @override
  void onReceivedTouchIconUrl(String url, bool precomposed) =>
      _notify(() => _controller._onReceivedTouchIconUrl(url, precomposed));

  @override
  void onLongPressHitTestResult(pigeon.AndroidHitTestResult hitTestResult) =>
      _notify(() => _controller._onLongPressHitTestResult(hitTestResult));

  @override
  void onEnterFullscreen() => _notify(_controller._onEnterFullscreen);

  @override
  void onExitFullscreen() => _notify(_controller._onExitFullscreen);

  @override
  void onRequestFocus() => _notify(_controller._onRequestFocus);

  @override
  void onCloseWindow() => _notify(_controller._onCloseWindow);

  @override
  void onGeolocationPermissionsHidePrompt() =>
      _notify(_controller._onGeolocationPermissionsHidePrompt);

  @override
  void onPermissionRequestCanceled(String origin, List<String?> resources) =>
      _notify(
        () => _controller._onPermissionRequestCanceled(origin, resources),
      );

  @override
  void onReceivedLoginRequest(String? realm, String? account, String? args) =>
      _notify(() => _controller._onReceivedLoginRequest(realm, account, args));

  @override
  void onRenderProcessGone(bool didCrash, int rendererPriorityAtExit) =>
      _notify(
        () =>
            _controller._onRenderProcessGone(didCrash, rendererPriorityAtExit),
      );

  @override
  Future<void> onDownloadStarting(
    pigeon.AndroidDownloadStartRequest downloadStartRequest,
  ) async {
    await _reply<void>(
      () => _controller._onDownloadStarting(downloadStartRequest),
    );
  }

  @override
  void onFindResultReceived(
    int activeMatchOrdinal,
    int numberOfMatches,
    bool isDoneCounting,
  ) => _notify(_controller._onFindResultReceived);

  /// Runs a notification like the old channel handler did: ignored once the
  /// controller is disposed, and a Dart [Error] raised by the callbacks is
  /// printed with its stack trace instead of only reaching Java's log.
  void _notify(void Function() event) {
    if (!_active) return;
    try {
      event();
    } on Error catch (e) {
      // ignore: avoid_print
      print(e);
      // ignore: avoid_print
      print(e.stackTrace);
    }
  }

  /// Runs an event that Dart answers like the old channel handler did: a
  /// disposed controller has no answer (`null`), and a Dart [Error] raised by
  /// the callbacks is printed and answered with `null` too. An [Exception]
  /// still reaches Java as an error reply.
  Future<T?> _reply<T>(Future<T?> Function() event) async {
    if (!_active) return null;
    try {
      return await event();
    } on Error catch (e) {
      // ignore: avoid_print
      print(e);
      // ignore: avoid_print
      print(e.stackTrace);
      return null;
    }
  }

  @override
  Future<pigeon.AndroidJsAlertResponse?> onJsAlert(
    String? url,
    String? message,
    bool? isMainFrame,
  ) => _reply(() => _controller._onJsAlert(url, message, isMainFrame));

  @override
  Future<pigeon.AndroidJsConfirmResponse?> onJsConfirm(
    String? url,
    String? message,
    bool? isMainFrame,
  ) => _reply(() => _controller._onJsConfirm(url, message, isMainFrame));

  @override
  Future<pigeon.AndroidJsPromptResponse?> onJsPrompt(
    String? url,
    String? message,
    String? defaultValue,
    bool? isMainFrame,
  ) => _reply(
    () => _controller._onJsPrompt(url, message, defaultValue, isMainFrame),
  );

  @override
  Future<pigeon.AndroidJsBeforeUnloadResponse?> onJsBeforeUnload(
    String? url,
    String? message,
  ) => _reply(() => _controller._onJsBeforeUnload(url, message));

  @override
  Future<bool?> onCreateWindow(
    pigeon.AndroidCreateWindowAction createWindowAction,
  ) => _reply(() => _controller._onCreateWindow(createWindowAction));

  @override
  Future<pigeon.AndroidGeolocationPermissionShowPromptResponse?>
  onGeolocationPermissionsShowPrompt(String origin) =>
      _reply(() => _controller._onGeolocationPermissionsShowPrompt(origin));

  @override
  Future<pigeon.AndroidPermissionResponse?> onPermissionRequest(
    String origin,
    List<String?> resources,
  ) => _reply(() => _controller._onPermissionRequest(origin, resources));

  @override
  Future<int?> shouldOverrideUrlLoading(
    pigeon.AndroidNavigationAction navigationAction,
  ) => _reply(() => _controller._shouldOverrideUrlLoading(navigationAction));

  @override
  Future<pigeon.AndroidHttpAuthResponse?> onReceivedHttpAuthRequest(
    pigeon.AndroidHttpAuthenticationChallenge challenge,
  ) => _reply(() => _controller._onReceivedHttpAuthRequest(challenge));

  @override
  Future<pigeon.AndroidServerTrustAuthResponse?>
  onReceivedServerTrustAuthRequest(
    pigeon.AndroidServerTrustChallenge challenge,
  ) => _reply(() => _controller._onReceivedServerTrustAuthRequest(challenge));

  @override
  Future<pigeon.AndroidClientCertResponse?> onReceivedClientCertRequest(
    pigeon.AndroidClientCertChallenge challenge,
  ) => _reply(() => _controller._onReceivedClientCertRequest(challenge));

  @override
  Future<pigeon.AndroidSafeBrowsingResponse?> onSafeBrowsingHit(
    String url,
    int threatType,
  ) => _reply(() => _controller._onSafeBrowsingHit(url, threatType));

  @override
  Future<int?> onFormResubmission(String? url) =>
      _reply(() => _controller._onFormResubmission(url));

  @override
  Future<int?> onRenderProcessUnresponsive(String? url) =>
      _reply(() => _controller._onRenderProcessUnresponsive(url));

  @override
  Future<int?> onRenderProcessResponsive(String? url) =>
      _reply(() => _controller._onRenderProcessResponsive(url));

  @override
  Future<bool?> onPrintRequest(String? url, String? printJobId) =>
      _reply(() => _controller._onPrintRequest(url, printJobId));

  @override
  Future<String?> onCallJsHandler(
    String handlerName,
    pigeon.AndroidJavaScriptHandlerFunctionData data,
  ) => _reply(() => _controller._onCallJsHandler(handlerName, data));

  @override
  Future<pigeon.AndroidWebResourceResponse?> shouldInterceptRequest(
    pigeon.AndroidWebResourceRequest request,
  ) => _reply(() => _controller._shouldInterceptRequest(request));

  @override
  Future<pigeon.AndroidCustomSchemeResponse?> onLoadResourceWithCustomScheme(
    pigeon.AndroidWebResourceRequest request,
  ) => _reply(() => _controller._onLoadResourceWithCustomScheme(request));

  @override
  void onCreateContextMenu(pigeon.AndroidHitTestResult hitTestResult) {
    if (_active) _controller._onCreateContextMenu(hitTestResult);
  }

  @override
  void onHideContextMenu() {
    if (_active) _controller._onHideContextMenu();
  }

  @override
  void onContextMenuActionItemClicked(int id, int androidId, String? title) {
    if (_active)
      _controller._onContextMenuActionItemClicked(id, androidId, title);
  }

  @override
  Future<pigeon.AndroidShowFileChooserResponse?> onShowFileChooser(
    pigeon.AndroidShowFileChooserRequest request,
  ) => _reply(() => _controller._onShowFileChooser(request));
}
