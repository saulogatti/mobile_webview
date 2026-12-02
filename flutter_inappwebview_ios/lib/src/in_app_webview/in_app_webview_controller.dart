import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:core';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_ios/src/in_app_browser/in_app_browser.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/headless_in_app_webview.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/navigation_codec.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/security_codec.dart';
import 'package:flutter_inappwebview_ios/src/print_job/main.dart';
import 'package:flutter_inappwebview_ios/src/web_message/main.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_ios/src/web_message/web_message_channel.dart'
    show InternalWebMessageChannel;
import 'package:flutter_inappwebview_ios/src/web_message/web_message_codec.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_listener.dart'
    show InternalWebMessageListener;
import 'package:flutter_inappwebview_ios/src/web_storage/web_storage.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// @importdoc
///Controls a WebView, such as an `InAppWebView` widget instance, a [IOSHeadlessInAppWebView] instance or [IOSInAppBrowser] WebView instance.
///
///If you are using the `InAppWebView` widget, an `InAppWebViewController` instance can be obtained by setting the `InAppWebView.onWebViewCreated`
///callback. Instead, if you are using an [IOSInAppBrowser] instance, you can get it through the [IOSInAppBrowser.webViewController] attribute.
class IOSInAppWebViewController extends PlatformInAppWebViewController {
  static final _managerApi = pigeon.WebViewManagerHostApi();
  static final _javaScriptBridgeConfigurationApi = pigeon.JavaScriptBridgeConfigurationHostApi();
  static final _userScriptUpdates = Expando<Future<void>>();
  static const _channelPrefix = 'com.pichillilorenzo/flutter_inappwebview_';

  // static map that contains the properties to be saved and restored for keep alive feature
  static final Map<InAppWebViewKeepAlive, InAppWebViewControllerKeepAliveProps?> _keepAliveMap = {};
  static final IOSInAppWebViewController _staticValue = IOSInAppWebViewController(
    const IOSInAppWebViewControllerCreationParams(id: null),
  );
  // List of properties to be saved and restored for keep alive feature
  Map<String, Function> _javaScriptHandlersMap = HashMap<String, Function>();
  Map<UserScriptInjectionTime, List<UserScript>> _userScripts = {
    UserScriptInjectionTime.AT_DOCUMENT_START: <UserScript>[],
    UserScriptInjectionTime.AT_DOCUMENT_END: <UserScript>[],
  };
  Set<String> _webMessageListenerObjNames = {};
  Map<String, ScriptHtmlTagAttributes> _injectedScriptsFromURL = {};

  Set<IOSWebMessageChannel> _webMessageChannels = {};

  Set<IOSWebMessageListener> _webMessageListeners = {};

  IOSInAppBrowser? _inAppBrowser;
  final BinaryMessenger _binaryMessenger;
  final String _messageChannelSuffix;
  bool _disposed = false;

  dynamic _controllerFromPlatform;
  late final _JavaScriptBridgeBinding _javaScriptBridgeBinding;
  late final _NavigationBinding _navigationBinding;
  late final _UiBinding _uiBinding;
  late final _SecurityBinding _securityBinding;
  late final _ViewportBinding _viewportBinding;

  @override
  late IOSWebStorage webStorage;

  IOSInAppWebViewController(PlatformInAppWebViewControllerCreationParams params) : this._(params);

  IOSInAppWebViewController._(
    PlatformInAppWebViewControllerCreationParams params, {
    InAppWebViewControllerKeepAliveProps? transferredState,
    String? messageChannelSuffix,
    BinaryMessenger? binaryMessenger,
    IOSInAppBrowser? inAppBrowser,
    UnmodifiableListView<UserScript>? browserScripts,
  }) : _inAppBrowser = inAppBrowser,
       _binaryMessenger = binaryMessenger ?? ServicesBinding.instance.defaultBinaryMessenger,
       _messageChannelSuffix = messageChannelSuffix ?? '$_channelPrefix${params.id}',
       super.implementation(
         params is IOSInAppWebViewControllerCreationParams
             ? params
             : IOSInAppWebViewControllerCreationParams.fromPlatformInAppWebViewControllerCreationParams(
                 params,
               ),
       ) {
    final initialUserScripts = inAppBrowser == null ? webviewParams?.initialUserScripts : browserScripts;
    if (initialUserScripts != null) {
      for (final userScript in initialUserScripts) {
        _userScripts[userScript.injectionTime]?.add(userScript);
      }
    }
    _init(params, transferredState: transferredState);
  }

  IOSInAppWebViewController.fromInAppBrowser(
    PlatformInAppWebViewControllerCreationParams params,
    String messageChannelSuffix,
    IOSInAppBrowser inAppBrowser,
    UnmodifiableListView<UserScript>? initialUserScripts, {
    BinaryMessenger? binaryMessenger,
  }) : this._(
         params,
         messageChannelSuffix: messageChannelSuffix,
         binaryMessenger: binaryMessenger,
         inAppBrowser: inAppBrowser,
         browserScripts: initialUserScripts,
       );

  factory IOSInAppWebViewController.static() {
    return _staticValue;
  }

  @override
  Future<String> get tRexRunnerCss async =>
      await rootBundle.loadString('packages/flutter_inappwebview/assets/t_rex_runner/t-rex.css');

  @override
  Future<String> get tRexRunnerHtml async =>
      await rootBundle.loadString('packages/flutter_inappwebview/assets/t_rex_runner/t-rex.html');

  PlatformInAppBrowserEvents? get _inAppBrowserEventHandler => _inAppBrowser?.eventHandler;

  @override
  void addJavaScriptHandler({required String handlerName, required Function callback}) {
    if (kJavaScriptHandlerForbiddenNames.contains(handlerName)) {
      throw ArgumentError.value(
        handlerName,
        'handlerName',
        'This name is reserved by the JavaScript bridge.',
      );
    }
    _javaScriptHandlersMap[handlerName] = callback;
  }

  @override
  Future<void> addUserScript({required UserScript userScript}) => _updateUserScripts<void>(null, (api) async {
    final scripts = _userScripts.putIfAbsent(userScript.injectionTime, () => <UserScript>[]);
    if (scripts.contains(userScript)) return;
    await api.addUserScript(
      pigeon.JavaScriptUserScript(
        source: userScript.source,
        injectionTime: _pigeonUserScriptTime(userScript.injectionTime),
        forMainFrameOnly: userScript.forMainFrameOnly,
        contentWorldName: userScript.contentWorld.name,
        allowedOriginRules: userScript.allowedOriginRules.toList(),
        groupName: userScript.groupName,
      ),
    );
    scripts.add(userScript);
  });

  Future<T> _updateUserScripts<T>(
    T unavailableResult,
    Future<T> Function(pigeon.JavaScriptExecutionHostApi) update,
  ) {
    assert(webviewParams?.windowId == null);
    final scripts = _userScripts;
    // Keep-alive controllers reuse the same script lists and pending updates.
    final previous = _userScriptUpdates[scripts] ?? Future<void>.value();
    final next = previous.then((_) async {
      if (_disposed) return unavailableResult;
      return update(_javaScriptExecutionApi!);
    });
    _userScriptUpdates[scripts] = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  pigeon.JavaScriptUserScriptTime _pigeonUserScriptTime(UserScriptInjectionTime time) =>
      time == UserScriptInjectionTime.AT_DOCUMENT_START
      ? pigeon.JavaScriptUserScriptTime.documentStart
      : pigeon.JavaScriptUserScriptTime.documentEnd;

  @override
  Future<void> addUserScripts({required List<UserScript> userScripts}) async {
    assert(webviewParams?.windowId == null);

    for (var i = 0; i < userScripts.length; i++) {
      await addUserScript(userScript: userScripts[i]);
    }
  }

  @override
  Future<void> addWebMessageListener(PlatformWebMessageListener webMessageListener) async {
    final api = _webMessageApi;
    if (api == null) return;
    final listener = webMessageListener as IOSWebMessageListener;
    final name = listener.params.jsObjectName;
    if (!_webMessageListenerObjNames.add(name)) {
      throw StateError('jsObjectName $name was already added.');
    }
    _webMessageListeners.add(listener);
    try {
      await listener.register(api, _binaryMessenger);
    } catch (_) {
      _webMessageListeners.remove(listener);
      _webMessageListenerObjNames.remove(name);
      rethrow;
    }
  }

  @override
  Future<CallAsyncJavaScriptResult?> callAsyncJavaScript({
    required String functionBody,
    Map<String, dynamic> arguments = const <String, dynamic>{},
    ContentWorld? contentWorld,
  }) async {
    final result = await _javaScriptExecutionApi?.callAsyncJavaScript(
      functionBody,
      arguments,
      contentWorld?.name,
    );
    if (result == null) return null;
    _reportJavaScriptExecutionError(result.error);
    return CallAsyncJavaScriptResult(value: result.value, error: result.error);
  }

  @override
  Future<bool> canGoBack() async => await _navigationApi?.canGoBack() ?? false;

  @override
  Future<bool> canGoBackOrForward({required int steps}) async =>
      await _navigationApi?.canGoBackOrForward(steps) ?? false;

  @override
  Future<bool> canGoForward() async => await _navigationApi?.canGoForward() ?? false;

  @override
  Future<bool> canScrollHorizontally() async => await _viewportApi?.canScrollHorizontally() ?? false;

  @override
  Future<bool> canScrollVertically() async => await _viewportApi?.canScrollVertically() ?? false;

  @override
  Future<void> clearAllCache({bool includeDiskFiles = true}) => _managerApi.clearAllCache(includeDiskFiles);

  @override
  Future<void> clearFocus() async => await _operationsApi?.clearFocus();

  @override
  Future<void> closeAllMediaPresentations() async => await _operationsApi?.closeAllMediaPresentations();

  @override
  Future<Uint8List?> createPdf({PDFConfiguration? pdfConfiguration}) async =>
      await _operationsApi?.createPdf(pdfConfiguration?.toMap());

  @override
  Future<Uint8List?> createWebArchiveData() async => await _operationsApi?.createWebArchiveData();

  T? _bindHostApi<T>(
    T Function({required String messageChannelSuffix, BinaryMessenger? binaryMessenger}) create,
  ) {
    assert(() {
      if (_disposed) {
        throw FlutterError(
          'A $runtimeType was used after being disposed.\n'
          'Once the $runtimeType has been disposed, it can no longer be used.',
        );
      }
      return true;
    }(), 'The WebView controller must be active.');
    if (_disposed) return null;
    return create(binaryMessenger: _binaryMessenger, messageChannelSuffix: _messageChannelSuffix);
  }

  pigeon.WebMessageHostApi? get _webMessageApi => _bindHostApi(pigeon.WebMessageHostApi.new);

  pigeon.JavaScriptExecutionHostApi? get _javaScriptExecutionApi =>
      _bindHostApi(pigeon.JavaScriptExecutionHostApi.new);

  pigeon.WebViewNavigationHostApi? get _navigationApi => _bindHostApi(pigeon.WebViewNavigationHostApi.new);

  pigeon.WebViewConfigurationHostApi? get _configurationApi =>
      _bindHostApi(pigeon.WebViewConfigurationHostApi.new);

  pigeon.WebViewOperationsHostApi? get _operationsApi => _bindHostApi(pigeon.WebViewOperationsHostApi.new);

  pigeon.WebViewViewportHostApi? get _viewportApi => _bindHostApi(pigeon.WebViewViewportHostApi.new);

  @override
  Future<IOSWebMessageChannel?> createWebMessageChannel() async {
    final id = await _webMessageApi?.createWebMessageChannel();
    if (id == null || _disposed) return null;
    final webMessageChannel = InternalWebMessageChannel.fromId(id, binaryMessenger: _binaryMessenger);
    _webMessageChannels.add(webMessageChannel);
    return webMessageChannel;
  }

  @override
  void dispose({bool isKeepAlive = false}) {
    if (_disposed) return;
    _disposed = true;
    _javaScriptBridgeBinding.detach();
    _navigationBinding.detach();
    _uiBinding.detach();
    _securityBinding.detach();
    _viewportBinding.detach();
    if (!isKeepAlive) {
      _unregisterFlutterApis(_binaryMessenger, _messageChannelSuffix);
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
    _unregisterFlutterApis(ServicesBinding.instance.defaultBinaryMessenger, '$_channelPrefix${keepAlive.id}');
    _keepAliveMap[keepAlive] = null;
  }

  static void _unregisterFlutterApis(BinaryMessenger messenger, String suffix) {
    pigeon.JavaScriptBridgeFlutterApi.setUp(null, binaryMessenger: messenger, messageChannelSuffix: suffix);
    pigeon.WebViewNavigationFlutterApi.setUp(null, binaryMessenger: messenger, messageChannelSuffix: suffix);
    pigeon.WebViewUiFlutterApi.setUp(null, binaryMessenger: messenger, messageChannelSuffix: suffix);
    pigeon.WebViewSecurityFlutterApi.setUp(null, binaryMessenger: messenger, messageChannelSuffix: suffix);
    pigeon.WebViewViewportFlutterApi.setUp(null, binaryMessenger: messenger, messageChannelSuffix: suffix);
  }

  @override
  Future<dynamic> evaluateJavascript({required String source, ContentWorld? contentWorld}) async {
    final result = await _javaScriptExecutionApi?.evaluateJavascript(source, contentWorld?.name);
    _reportJavaScriptExecutionError(result?.error);
    return result?.value;
  }

  void _reportJavaScriptExecutionError(String? message) {
    if (message == null || _disposed) return;
    final consoleMessage = ConsoleMessage(message: message, messageLevel: ConsoleMessageLevel.ERROR);
    _debugLog('onConsoleMessage', consoleMessage);
    try {
      _dispatchConsoleMessage(consoleMessage);
    } catch (error, stackTrace) {
      developer.log('Console callback failed', error: error, stackTrace: stackTrace);
    }
  }

  void _dispatchConsoleMessage(ConsoleMessage message) {
    final callback = webviewParams?.onConsoleMessage;
    if (callback != null) {
      callback(_controllerFromPlatform, message);
    } else {
      _inAppBrowserEventHandler?.onConsoleMessage(message);
    }
  }

  @override
  Future<MediaCaptureState?> getCameraCaptureState() async =>
      MediaCaptureState.fromNativeValue(await _operationsApi?.getCameraCaptureState());

  @override
  Future<SslCertificate?> getCertificate() async {
    final certificate = await _operationsApi?.getCertificate();
    return certificate == null ? null : SslCertificate.fromMap({'x509Certificate': certificate});
  }

  @override
  Future<int?> getContentHeight() async =>
      _getContentDimension(_viewportApi?.getContentHeight(), 'scrollHeight');

  @override
  Future<int?> getContentWidth() async =>
      _getContentDimension(_viewportApi?.getContentWidth(), 'scrollWidth');

  Future<int?> _getContentDimension(Future<int?>? nativeDimension, String scrollProperty) async {
    final dimension = await nativeDimension;
    if (dimension != null && dimension != 0) return dimension;

    final result = await evaluateJavascript(source: 'document.documentElement.$scrollProperty;');
    return result is num ? result.toInt() : dimension;
  }

  @override
  Future<WebHistory?> getCopyBackForwardList() async =>
      decodeNavigationHistory(await _navigationApi?.getCopyBackForwardList());

  @override
  Future<String> getDefaultUserAgent() async => await _managerApi.getDefaultUserAgent() ?? '';

  @override
  Future<List<Favicon>> getFavicons() async {
    final List<Favicon> favicons = [];

    final webviewUrl = await getUrl();

    if (webviewUrl == null) {
      return favicons;
    }

    String? manifestUrl;

    final html = await getHtml();
    if (html == null || html.isEmpty) {
      return favicons;
    }
    String? assetPathBase;

    if (webviewUrl.isScheme("file")) {
      final assetPathSplit = webviewUrl.toString().split("/flutter_assets/");
      assetPathBase = "${assetPathSplit[0]}/flutter_assets/";
    }

    final InAppWebViewSettings? settings = await getSettings();
    if (settings != null && settings.javaScriptEnabled == true) {
      final List<Map<dynamic, dynamic>> links =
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
      for (final link in links) {
        if (link["rel"] == "manifest") {
          manifestUrl = link["href"];
          if (!_isUrlAbsolute(manifestUrl!)) {
            if (manifestUrl.startsWith("/")) {
              manifestUrl = manifestUrl.substring(1);
            }
            manifestUrl =
                ((assetPathBase == null) ? "${webviewUrl.scheme}://${webviewUrl.host}/" : assetPathBase) +
                manifestUrl;
          }
          continue;
        }
        favicons.addAll(
          _createFavicons(webviewUrl, assetPathBase, link["href"], link["rel"], link["sizes"], false),
        );
      }
    }

    // try to get /favicon.ico
    try {
      final HttpClient client = HttpClient();
      final faviconUrl = "${webviewUrl.scheme}://${webviewUrl.host}/favicon.ico";
      final faviconUri = WebUri(faviconUrl);
      final headRequest = await client.headUrl(faviconUri);
      final headResponse = await headRequest.close();
      if (headResponse.statusCode == 200) {
        favicons.add(Favicon(url: faviconUri, rel: "shortcut icon"));
      }
    } catch (e) {
      developer.log("/favicon.ico file not found: $e", name: runtimeType.toString());
    }

    // try to get the manifest file
    HttpClientRequest? manifestRequest;
    HttpClientResponse? manifestResponse;
    bool manifestFound = false;
    manifestUrl ??= "${webviewUrl.scheme}://${webviewUrl.host}/manifest.json";
    try {
      final HttpClient client = HttpClient();
      manifestRequest = await client.getUrl(Uri.parse(manifestUrl));
      manifestResponse = await manifestRequest.close();
      manifestFound =
          manifestResponse.statusCode == 200 &&
          manifestResponse.headers.contentType?.mimeType == "application/json";
    } catch (e) {
      developer.log("Manifest file not found: $e", name: runtimeType.toString());
    }

    if (manifestFound) {
      try {
        final Map<String, dynamic> manifest = json.decode(
          await manifestResponse!.transform(const Utf8Decoder()).join(),
        );
        if (manifest.containsKey("icons")) {
          for (final Map<String, dynamic> icon in manifest["icons"]) {
            favicons.addAll(
              _createFavicons(webviewUrl, assetPathBase, icon["src"], icon["rel"], icon["sizes"], true),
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
    final result = await _operationsApi?.getHitTestResult();
    return result == null ? null : _decodeHitTest(result);
  }

  @override
  Future<String?> getHtml() async {
    String? html;

    final InAppWebViewSettings? settings = await getSettings();
    if (settings != null && settings.javaScriptEnabled == true) {
      html = await evaluateJavascript(source: "window.document.getElementsByTagName('html')[0].outerHTML;");
      if (html != null && html.isNotEmpty) return html;
    }

    final webviewUrl = await getUrl();
    if (webviewUrl == null) {
      return html;
    }

    if (webviewUrl.isScheme("file")) {
      final assetPathSplit = webviewUrl.toString().split("/flutter_assets/");
      final assetPath = assetPathSplit[assetPathSplit.length - 1];
      try {
        final bytes = await rootBundle.load(assetPath);
        html = utf8.decode(bytes.buffer.asUint8List());
      } catch (e) {}
    } else {
      try {
        final HttpClient client = HttpClient();
        final htmlRequest = await client.getUrl(webviewUrl);
        html = await (await htmlRequest.close()).transform(const Utf8Decoder()).join();
      } catch (e) {
        developer.log(e.toString(), name: runtimeType.toString());
      }
    }

    return html;
  }

  @override
  Future<String> getJavaScriptBridgeName() => _javaScriptBridgeConfigurationApi.getJavaScriptBridgeName();

  @override
  Future<List<MetaTag>> getMetaTags() async {
    final List<MetaTag> metaTags = [];

    final List<Map<dynamic, dynamic>>? metaTagList = (await evaluateJavascript(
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

    for (final metaTag in metaTagList) {
      final attrs = <MetaTagAttribute>[];

      for (final metaTagAttr in metaTag["attrs"]) {
        attrs.add(MetaTagAttribute(name: metaTagAttr["name"], value: metaTagAttr["value"]));
      }

      metaTags.add(MetaTag(name: metaTag["name"], content: metaTag["content"], attrs: attrs));
    }

    return metaTags;
  }

  @override
  Future<Color?> getMetaThemeColor() async {
    Color? themeColor;

    try {
      final color = await _operationsApi?.getMetaThemeColor();
      if (color != null) return UtilColor.fromStringRepresentation(color);
    } catch (_) {
      // Fall back to the page metadata if the native lookup fails.
    }

    // try using javascript
    final metaTags = await getMetaTags();
    MetaTag? metaTagThemeColor;

    for (final metaTag in metaTags) {
      if (metaTag.name == "theme-color") {
        metaTagThemeColor = metaTag;
        break;
      }
    }

    if (metaTagThemeColor == null) {
      return null;
    }

    final colorValue = metaTagThemeColor.content;

    themeColor = colorValue != null ? UtilColor.fromStringRepresentation(colorValue) : null;

    return themeColor;
  }

  @override
  Future<MediaCaptureState?> getMicrophoneCaptureState() async =>
      MediaCaptureState.fromNativeValue(await _operationsApi?.getMicrophoneCaptureState());

  @override
  Future<WebUri?> getOriginalUrl() async => decodeNavigationUrl(await _navigationApi?.getOriginalUrl());

  @override
  Future<int?> getProgress() async => await _navigationApi?.getProgress();

  @override
  Future<int?> getScrollX() async => await _viewportApi?.getScrollX();

  @override
  Future<int?> getScrollY() async => await _viewportApi?.getScrollY();

  @override
  Future<String?> getSelectedText() async => await _operationsApi?.getSelectedText();

  @override
  Future<InAppWebViewSettings?> getSettings() async => InAppWebViewSettings.fromMap(await getSettingsMap());

  @override
  Future<String?> getTitle() async => await _navigationApi?.getTitle();

  @override
  Future<WebUri?> getUrl() async => decodeNavigationUrl(await _navigationApi?.getUrl());

  @override
  dynamic getViewId() {
    return id;
  }

  @override
  Future<double?> getZoomScale() async => await _viewportApi?.getZoomScale();

  @override
  Future<void> goBack() async {
    await _navigationApi?.goBack();
  }

  @override
  Future<void> goBackOrForward({required int steps}) async {
    await _navigationApi?.goBackOrForward(steps);
  }

  @override
  Future<void> goForward() async {
    await _navigationApi?.goForward();
  }

  @override
  Future<void> goTo({required WebHistoryItem historyItem}) async {
    final steps = historyItem.offset;
    if (steps != null) {
      await goBackOrForward(steps: steps);
    }
  }

  @override
  Future<bool> handlesURLScheme(String urlScheme) => _managerApi.handlesURLScheme(urlScheme);

  @override
  bool hasJavaScriptHandler({required String handlerName}) {
    return _javaScriptHandlersMap.containsKey(handlerName);
  }

  @override
  Future<bool> hasOnlySecureContent() async => await _operationsApi?.hasOnlySecureContent() ?? false;

  @override
  bool hasUserScript({required UserScript userScript}) {
    return _userScripts[userScript.injectionTime]?.contains(userScript) ?? false;
  }

  @override
  bool hasWebMessageListener(PlatformWebMessageListener webMessageListener) {
    return _webMessageListeners.contains(webMessageListener) ||
        _webMessageListenerObjNames.contains(webMessageListener.params.jsObjectName);
  }

  @override
  Future<void> hideInputMethod() async => await _operationsApi?.hideInputMethod();

  @override
  Future<void> injectCSSCode({required String source}) async {
    await _configurationApi?.injectCSSCode(source);
  }

  @override
  Future<void> injectCSSFileFromAsset({required String assetFilePath}) async {
    final String source = await rootBundle.loadString(assetFilePath);
    await injectCSSCode(source: source);
  }

  @override
  Future<void> injectCSSFileFromUrl({
    required WebUri urlFile,
    CSSLinkHtmlTagAttributes? cssLinkHtmlTagAttributes,
  }) async {
    assert(urlFile.toString().isNotEmpty);
    final attributes = cssLinkHtmlTagAttributes;
    await _configurationApi?.injectCSSFileFromUrl(
      urlFile.toString(),
      attributes == null
          ? null
          : pigeon.CSSLinkAttributes(
              id: attributes.id,
              media: attributes.media,
              crossOrigin: attributes.crossOrigin?.toNativeValue(),
              integrity: attributes.integrity,
              referrerPolicy: attributes.referrerPolicy?.toNativeValue(),
              disabled: attributes.disabled,
              alternate: attributes.alternate,
              title: attributes.title,
            ),
    );
  }

  @override
  Future<dynamic> injectJavascriptFileFromAsset({required String assetFilePath}) async {
    final String source = await rootBundle.loadString(assetFilePath);
    return await evaluateJavascript(source: source);
  }

  @override
  Future<void> injectJavascriptFileFromUrl({
    required WebUri urlFile,
    ScriptHtmlTagAttributes? scriptHtmlTagAttributes,
  }) async {
    assert(urlFile.toString().isNotEmpty);
    final api = _javaScriptExecutionApi;
    if (api == null) return;
    final attributes = scriptHtmlTagAttributes;
    String? callbackId;
    if (attributes != null &&
        attributes.id != null &&
        (attributes.onLoad != null || attributes.onError != null)) {
      callbackId = IdGenerator.generate();
      _injectedScriptsFromURL[callbackId] = attributes;
    }
    try {
      await api.injectJavascriptFileFromUrl(
        urlFile.toString(),
        attributes == null
            ? null
            : pigeon.JavaScriptFileAttributes(
                type: attributes.type,
                id: attributes.id,
                isAsync: attributes.async,
                deferScript: attributes.defer,
                crossOrigin: attributes.crossOrigin?.toNativeValue(),
                integrity: attributes.integrity,
                noModule: attributes.noModule,
                nonce: attributes.nonce,
                referrerPolicy: attributes.referrerPolicy?.toNativeValue(),
              ),
        callbackId,
      );
    } catch (_) {
      if (callbackId != null) _injectedScriptsFromURL.remove(callbackId);
      rethrow;
    }
  }

  @override
  Future<bool> isInFullscreen() async => await _operationsApi?.isInFullscreen() ?? false;

  @override
  Future<bool> isLoading() async => await _navigationApi?.isLoading() ?? false;

  @override
  Future<bool> isSecureContext() async => await _operationsApi?.isSecureContext() ?? false;

  @override
  Future<void> loadData({
    required String data,
    String mimeType = "text/html",
    String encoding = "utf8",
    WebUri? baseUrl,
    WebUri? historyUrl,
    WebUri? allowingReadAccessTo,
  }) async {
    assert(allowingReadAccessTo == null || allowingReadAccessTo.isScheme("file"));

    await _navigationApi?.loadData(
      data,
      mimeType,
      encoding,
      baseUrl?.toString() ?? 'about:blank',
      allowingReadAccessTo?.toString(),
    );
  }

  @override
  Future<void> loadFile({required String assetFilePath}) async {
    assert(assetFilePath.isNotEmpty);
    await _navigationApi?.loadFile(assetFilePath);
  }

  @override
  Future<void> loadSimulatedRequest({
    required URLRequest urlRequest,
    required Uint8List data,
    URLResponse? urlResponse,
  }) async {
    await _navigationApi?.loadSimulatedRequest(
      encodeNavigationRequest(urlRequest),
      data,
      encodeSimulatedResponse(urlResponse),
    );
  }

  @override
  Future<void> loadUrl({required URLRequest urlRequest, WebUri? allowingReadAccessTo}) async {
    assert(urlRequest.url != null && urlRequest.url.toString().isNotEmpty);
    assert(allowingReadAccessTo == null || allowingReadAccessTo.isScheme("file"));

    await _navigationApi?.loadUrl(encodeNavigationRequest(urlRequest), allowingReadAccessTo?.toString());
  }

  @override
  Future<void> pauseAllMediaPlayback() async => await _operationsApi?.pauseAllMediaPlayback();

  @override
  Future<void> pauseTimers() async => await _operationsApi?.pauseTimers();

  @override
  Future<void> postUrl({required WebUri url, required Uint8List postData}) async {
    assert(url.toString().isNotEmpty);
    await _navigationApi?.postUrl(url.toString(), postData);
  }

  @override
  Future<void> postWebMessage({required WebMessage message, WebUri? targetOrigin}) async {
    await _webMessageApi?.postWebMessage(encodeWebMessage(message), targetOrigin?.toString());
  }

  @override
  Future<IOSPrintJobController?> printCurrentPage({PrintJobSettings? settings}) async {
    final jobId = await _operationsApi?.printCurrentPage(settings?.toMap());
    return jobId == null ? null : IOSPrintJobController(PlatformPrintJobControllerCreationParams(id: jobId));
  }

  @override
  Future<void> reload() async {
    await _navigationApi?.reload();
  }

  @override
  Future<void> reloadFromOrigin() async {
    await _navigationApi?.reloadFromOrigin();
  }

  @override
  Future<void> removeAllUserScripts() => _updateUserScripts<void>(null, (api) async {
    await api.removeAllUserScripts();
    for (final scripts in _userScripts.values) {
      scripts.clear();
    }
  });

  @override
  Function? removeJavaScriptHandler({required String handlerName}) {
    return _javaScriptHandlersMap.remove(handlerName);
  }

  @override
  Future<bool> removeUserScript({required UserScript userScript}) => _updateUserScripts(false, (api) async {
    final scripts = _userScripts[userScript.injectionTime];
    if (scripts == null) return false;
    final index = scripts.indexOf(userScript);
    if (index == -1) return false;
    await api.removeUserScript(_pigeonUserScriptTime(userScript.injectionTime), index);
    scripts.removeAt(index);
    return true;
  });

  @override
  Future<void> removeUserScripts({required List<UserScript> userScripts}) async {
    assert(webviewParams?.windowId == null);

    for (final userScript in userScripts) {
      await removeUserScript(userScript: userScript);
    }
  }

  @override
  Future<void> removeUserScriptsByGroupName({required String groupName}) =>
      _updateUserScripts<void>(null, (api) async {
        await api.removeUserScriptsByGroupName(groupName);
        for (final scripts in _userScripts.values) {
          scripts.removeWhere((script) => script.groupName == groupName);
        }
      });

  @override
  Future<bool?> requestFocus({FocusDirection? direction, InAppWebViewRect? previouslyFocusedRect}) async =>
      await _operationsApi?.requestFocus();

  @override
  Future<RequestFocusNodeHrefResult?> requestFocusNodeHref() async {
    final result = await _operationsApi?.requestFocusNodeHref();
    if (result == null) return null;
    final url = result.url;
    return RequestFocusNodeHrefResult(
      url: url == null ? null : WebUri(url),
      title: result.title,
      src: result.src,
    );
  }

  @override
  Future<RequestImageRefResult?> requestImageRef() async {
    final result = await _operationsApi?.requestImageRef();
    if (result == null) return null;
    final url = result.url;
    return RequestImageRefResult(url: url == null ? null : WebUri(url));
  }

  @override
  Future<MediaPlaybackState?> requestMediaPlaybackState() async =>
      MediaPlaybackState.fromNativeValue(await _operationsApi?.requestMediaPlaybackState());

  @override
  Future<bool> restoreState(Uint8List? state) async => await _navigationApi?.restoreState(state) ?? false;

  @override
  Future<void> resumeTimers() async => await _operationsApi?.resumeTimers();

  @override
  Future<Uint8List?> saveState() async => await _navigationApi?.saveState();

  @override
  Future<String?> saveWebArchive({required String filePath, bool autoname = false}) async {
    if (!autoname) {
      assert(
        WebArchiveFormat.WEBARCHIVE.isSupported() &&
            filePath.endsWith(".${WebArchiveFormat.WEBARCHIVE.toNativeValue()!}"),
      );
    }

    return await _operationsApi?.saveWebArchive(filePath, autoname);
  }

  @override
  Future<void> scrollBy({required int x, required int y, bool animated = false}) async {
    await _viewportApi?.scrollBy(x, y, animated);
  }

  @override
  Future<void> scrollTo({required int x, required int y, bool animated = false}) async {
    await _viewportApi?.scrollTo(x, y, animated);
  }

  @override
  Future<void> setAllMediaPlaybackSuspended({required bool suspended}) async =>
      await _operationsApi?.setAllMediaPlaybackSuspended(suspended);

  @override
  Future<void> setCameraCaptureState({required MediaCaptureState state}) async =>
      await _operationsApi?.setCameraCaptureState(state.toNativeValue()!);

  @override
  Future<void> setContextMenu(ContextMenu? contextMenu) async {
    await _operationsApi?.setContextMenu(contextMenu?.toMap());
    _inAppBrowser?.setContextMenu(contextMenu);
  }

  @override
  Future<void> setInputMethodEnabled(bool enabled) async =>
      await _operationsApi?.setInputMethodEnabled(enabled);

  @override
  Future<void> setJavaScriptBridgeName(String bridgeName) =>
      _javaScriptBridgeConfigurationApi.setJavaScriptBridgeName(bridgeName);

  @override
  Future<void> setMicrophoneCaptureState({required MediaCaptureState state}) async =>
      await _operationsApi?.setMicrophoneCaptureState(state.toNativeValue()!);

  @override
  Future<void> setSettings({required InAppWebViewSettings settings}) async {
    await setSettingsMap(settings.toMap());
  }

  @override
  Future<void> stopLoading() async {
    await _navigationApi?.stopLoading();
  }

  @override
  Future<Uint8List?> takeScreenshot({ScreenshotConfiguration? screenshotConfiguration}) async =>
      await _operationsApi?.takeScreenshot(screenshotConfiguration?.toMap());

  @override
  Future<void> zoomBy({required double zoomFactor, bool animated = false}) async {
    await _viewportApi?.zoomBy(zoomFactor, animated);
  }

  List<Favicon> _createFavicons(
    WebUri url,
    String? assetPathBase,
    String urlIcon,
    String? rel,
    String? sizes,
    bool isManifest,
  ) {
    final List<Favicon> favicons = [];

    final List<String> urlSplit = urlIcon.split("/");
    if (!_isUrlAbsolute(urlIcon)) {
      if (urlIcon.startsWith("/")) {
        urlIcon = urlIcon.substring(1);
      }
      urlIcon = ((assetPathBase == null) ? "${url.scheme}://${url.host}/" : assetPathBase) + urlIcon;
    }
    if (isManifest) {
      rel = (sizes != null)
          ? urlSplit[urlSplit.length - 1].replaceFirst("-$sizes", "").split(" ")[0].split(".")[0]
          : null;
    }
    if (sizes != null && sizes.isNotEmpty && sizes != "any") {
      final List<String> sizesSplit = sizes.split(" ");
      for (final String size in sizesSplit) {
        final int width = int.parse(size.split("x")[0]);
        final int height = int.parse(size.split("x")[1]);
        favicons.add(Favicon(url: WebUri(urlIcon), rel: rel, width: width, height: height));
      }
    } else {
      favicons.add(Favicon(url: WebUri(urlIcon), rel: rel, width: null, height: null));
    }

    return favicons;
  }

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      name: _inAppBrowser == null ? "WebView" : _inAppBrowser.runtimeType.toString(),
      id: (getViewId() ?? _inAppBrowser?.id).toString(),
      debugLoggingSettings: PlatformInAppWebViewController.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  Future<pigeon.JavaScriptHandlerReply> _callJavaScriptHandler(
    pigeon.JavaScriptHandlerRequest request,
  ) async {
    final handlerName = request.handlerName;
    try {
      final args = jsonDecode(request.argumentsJson) as List<Object?>;
      final data = JavaScriptHandlerFunctionData(
        args: args,
        isMainFrame: request.isMainFrame,
        origin: WebUri(request.origin ?? ''),
        requestUrl: WebUri(request.requestUrl ?? ''),
      );
      _debugLog(handlerName, data);
      final result = await _dispatchJavaScriptHandler(handlerName, data);
      return pigeon.JavaScriptHandlerResult(json: jsonEncode(result));
    } catch (error, stackTrace) {
      developer.log(
        'JavaScript handler failed',
        name: 'JavaScript Handler "$handlerName"',
        error: error,
        stackTrace: stackTrace,
      );
      final message = error.toString();
      return pigeon.JavaScriptHandlerFailure(
        message: message.startsWith('Exception: ') ? message.substring('Exception: '.length) : message,
      );
    }
  }

  Future<Object?> _dispatchJavaScriptHandler(
    String handlerName,
    JavaScriptHandlerFunctionData handlerData,
  ) async {
    late final arguments = handlerData.args[0] as Map<String, dynamic>;
    switch (handlerName) {
      case "onLoadResource":
        if ((webviewParams != null && webviewParams!.onLoadResource != null) ||
            _inAppBrowserEventHandler != null) {
          final startTime = arguments["startTime"];
          final duration = arguments["duration"];
          if (startTime is int) arguments["startTime"] = startTime.toDouble();
          if (duration is int) arguments["duration"] = duration.toDouble();

          final response = LoadedResource.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.onLoadResource != null) {
            webviewParams!.onLoadResource!(_controllerFromPlatform, response);
          } else {
            _inAppBrowserEventHandler!.onLoadResource(response);
          }
        }
        return null;
      case "shouldInterceptAjaxRequest":
        if ((webviewParams != null && webviewParams!.shouldInterceptAjaxRequest != null) ||
            _inAppBrowserEventHandler != null) {
          final AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.shouldInterceptAjaxRequest != null) {
            return webviewParams!.shouldInterceptAjaxRequest!(_controllerFromPlatform, request);
          } else {
            return _inAppBrowserEventHandler!.shouldInterceptAjaxRequest(request);
          }
        }
        return null;
      case "onAjaxReadyStateChange":
        if ((webviewParams != null && webviewParams!.onAjaxReadyStateChange != null) ||
            _inAppBrowserEventHandler != null) {
          final AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.onAjaxReadyStateChange != null) {
            return (await webviewParams!.onAjaxReadyStateChange!(
              _controllerFromPlatform,
              request,
            ))?.toNativeValue();
          } else {
            return (await _inAppBrowserEventHandler!.onAjaxReadyStateChange(request))?.toNativeValue();
          }
        }
        return null;
      case "onAjaxProgress":
        if ((webviewParams != null && webviewParams!.onAjaxProgress != null) ||
            _inAppBrowserEventHandler != null) {
          final AjaxRequest request = AjaxRequest.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.onAjaxProgress != null) {
            return (await webviewParams!.onAjaxProgress!(_controllerFromPlatform, request))?.toNativeValue();
          } else {
            return (await _inAppBrowserEventHandler!.onAjaxProgress(request))?.toNativeValue();
          }
        }
        return null;
      case "shouldInterceptFetchRequest":
        if ((webviewParams != null && webviewParams!.shouldInterceptFetchRequest != null) ||
            _inAppBrowserEventHandler != null) {
          final FetchRequest request = FetchRequest.fromMap(arguments)!;

          if (webviewParams != null && webviewParams!.shouldInterceptFetchRequest != null) {
            return webviewParams!.shouldInterceptFetchRequest!(_controllerFromPlatform, request);
          } else {
            return _inAppBrowserEventHandler!.shouldInterceptFetchRequest(request);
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
      case "onInjectedScriptError":
        final Object? callbackId = handlerData.args.isEmpty ? null : handlerData.args.first;
        if (callbackId is String) {
          final attributes = _injectedScriptsFromURL.remove(callbackId);
          final callback = handlerName == "onInjectedScriptLoaded" ? attributes?.onLoad : attributes?.onError;
          callback?.call();
        }
        return null;
    }

    final callback = _javaScriptHandlersMap[handlerName];
    if (callback is JavaScriptHandlerCallback) {
      return await callback(handlerData.args);
    }
    if (callback is JavaScriptHandlerFunction) {
      return await callback(handlerData);
    }
    return await callback?.call();
  }

  Future<pigeon.WebViewNavigationPolicy?> _shouldOverrideUrlLoading(
    pigeon.WebViewNavigationAction action,
  ) async {
    final navigation = decodeNavigationAction(action);
    _debugLog('shouldOverrideUrlLoading', navigation);
    final callback = webviewParams?.shouldOverrideUrlLoading;
    final policy = callback != null
        ? await callback(_controllerFromPlatform, navigation)
        : await _inAppBrowserEventHandler?.shouldOverrideUrlLoading(navigation);
    return encodeNavigationPolicy(policy?.toNativeValue());
  }

  Future<pigeon.WebViewNavigationPolicy?> _onNavigationResponse(
    pigeon.WebViewNavigationResponse response,
  ) async {
    final data = navigationResponseMap(response);
    _debugLog('onNavigationResponse', data);
    final navigation = NavigationResponse.fromMap(data)!;

    final callback = webviewParams?.onNavigationResponse;
    final policy = callback != null
        ? await callback(_controllerFromPlatform, navigation)
        : await _inAppBrowserEventHandler?.onNavigationResponse(navigation);
    return encodeNavigationPolicy(policy?.toNativeValue());
  }

  void _onNavigationLoadEvent(pigeon.WebViewLoadEvent event, String? url) {
    final uri = url == null ? null : WebUri(url);
    if (event == pigeon.WebViewLoadEvent.started) {
      _injectedScriptsFromURL.clear();
      _debugLog('onLoadStart', {'url': url});
      final callback = webviewParams?.onLoadStart;
      if (callback != null) {
        callback(_controllerFromPlatform, uri);
      } else {
        _inAppBrowserEventHandler?.onLoadStart(uri);
      }
    } else {
      _debugLog('onLoadStop', {'url': url});
      final callback = webviewParams?.onLoadStop;
      if (callback != null) {
        callback(_controllerFromPlatform, uri);
      } else {
        _inAppBrowserEventHandler?.onLoadStop(uri);
      }
    }
  }

  void _onReceivedError(pigeon.WebViewResourceRequest payload, pigeon.WebViewResourceError nativeError) {
    final request = decodeResourceRequest(payload);
    final error = decodeResourceError(nativeError);
    _debugLog('onReceivedError', {'request': request, 'error': error});

    final callback = webviewParams?.onReceivedError;
    if (callback != null) {
      callback(_controllerFromPlatform, request, error);
    } else {
      _inAppBrowserEventHandler?.onReceivedError(request, error);
    }
  }

  void _onReceivedHttpError(
    pigeon.WebViewResourceRequest payload,
    pigeon.WebViewResourceResponse nativeResponse,
  ) {
    final request = decodeResourceRequest(payload);
    final response = decodeResourceResponse(nativeResponse);
    _debugLog('onReceivedHttpError', {'request': request, 'errorResponse': response});

    final callback = webviewParams?.onReceivedHttpError;
    if (callback != null) {
      callback(_controllerFromPlatform, request, response);
    } else {
      _inAppBrowserEventHandler?.onReceivedHttpError(request, response);
    }
  }

  void _onUpdateVisitedHistory(String? url, bool? isReload) {
    _debugLog('onUpdateVisitedHistory', {'url': url, 'isReload': isReload});
    final uri = url == null ? null : WebUri(url);
    final callback = webviewParams?.onUpdateVisitedHistory;
    if (callback != null) {
      callback(_controllerFromPlatform, uri, isReload);
    } else {
      _inAppBrowserEventHandler?.onUpdateVisitedHistory(uri, isReload);
    }
  }

  void _onPageCommitVisible(String? url) {
    _debugLog('onPageCommitVisible', {'url': url});
    final uri = url == null ? null : WebUri(url);
    final callback = webviewParams?.onPageCommitVisible;
    if (callback != null) {
      callback(_controllerFromPlatform, uri);
    } else {
      _inAppBrowserEventHandler?.onPageCommitVisible(uri);
    }
  }

  void _onDidReceiveServerRedirectForProvisionalNavigation() {
    _debugLog('onDidReceiveServerRedirectForProvisionalNavigation', const <String, Object?>{});
    final callback = webviewParams?.onDidReceiveServerRedirectForProvisionalNavigation;
    if (callback != null) {
      callback(_controllerFromPlatform);
    } else {
      _inAppBrowserEventHandler?.onDidReceiveServerRedirectForProvisionalNavigation();
    }
  }

  void _onWebContentProcessDidTerminate() {
    _debugLog('onWebContentProcessDidTerminate', const <String, Object?>{});
    final callback = webviewParams?.onWebContentProcessDidTerminate;
    if (callback != null) {
      callback(_controllerFromPlatform);
    } else {
      _inAppBrowserEventHandler?.onWebContentProcessDidTerminate();
    }
  }

  void _onScrollChanged(int x, int y) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onScrollChanged', {'x': x, 'y': y});
    }
    final callback = webviewParams?.onScrollChanged;
    if (callback != null) {
      callback(_controllerFromPlatform, x, y);
    } else {
      _inAppBrowserEventHandler?.onScrollChanged(x, y);
    }
  }

  void _onOverScrolled(int x, int y, bool clampedX, bool clampedY) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onOverScrolled', {'x': x, 'y': y, 'clampedX': clampedX, 'clampedY': clampedY});
    }
    final callback = webviewParams?.onOverScrolled;
    if (callback != null) {
      callback(_controllerFromPlatform, x, y, clampedX, clampedY);
    } else {
      _inAppBrowserEventHandler?.onOverScrolled(x, y, clampedX, clampedY);
    }
  }

  void _onZoomScaleChanged(double oldScale, double newScale) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onZoomScaleChanged', {'oldScale': oldScale, 'newScale': newScale});
    }
    final callback = webviewParams?.onZoomScaleChanged;
    if (callback != null) {
      callback(_controllerFromPlatform, oldScale, newScale);
    } else if (webviewParams == null) {
      _inAppBrowserEventHandler?.onZoomScaleChanged(oldScale, newScale);
    }
  }

  void _onContentSizeChanged(Size oldContentSize, Size newContentSize) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onContentSizeChanged', {
        'oldContentSize': oldContentSize.toMap(),
        'newContentSize': newContentSize.toMap(),
      });
    }
    final callback = webviewParams?.onContentSizeChanged;
    if (callback != null) {
      callback(_controllerFromPlatform, oldContentSize, newContentSize);
    } else {
      _inAppBrowserEventHandler?.onContentSizeChanged(oldContentSize, newContentSize);
    }
  }

  Future<bool?> _onCreateWindow(pigeon.WebViewNewWindowRequest request) async {
    final action = decodeNewWindowRequest(request);
    _debugLog('onCreateWindow', action.toMap());
    final callback = webviewParams?.onCreateWindow;
    return callback != null
        ? callback(_controllerFromPlatform, action)
        : _inAppBrowserEventHandler?.onCreateWindow(action);
  }

  void _onCloseWindow() {
    _debugLog('onCloseWindow', const <String, Object?>{});
    final callback = webviewParams?.onCloseWindow;
    if (callback != null) {
      callback(_controllerFromPlatform);
    } else {
      _inAppBrowserEventHandler?.onCloseWindow();
    }
  }

  Future<pigeon.WebViewCustomSchemeResponse?> _onLoadResourceWithCustomScheme(
    pigeon.WebViewResourceRequest resource,
  ) async {
    final request = decodeResourceRequest(resource);
    _debugLog('onLoadResourceWithCustomScheme', {'request': request.toMap()});
    final callback = webviewParams?.onLoadResourceWithCustomScheme;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    final response = callback != null
        ? await callback(_controllerFromPlatform, request)
        : await browser?.onLoadResourceWithCustomScheme(request);
    if (response == null) return null;
    return pigeon.WebViewCustomSchemeResponse(
      data: response.data,
      contentType: response.contentType,
      contentEncoding: response.contentEncoding,
    );
  }

  Future<void> _onDownloadStarting(pigeon.WebViewDownloadRequest download) async {
    final request = DownloadStartRequest(
      url: WebUri(download.url),
      contentLength: download.contentLength,
      userAgent: download.userAgent,
      contentDisposition: download.contentDisposition,
      mimeType: download.mimeType,
      suggestedFilename: download.suggestedFilename,
      textEncodingName: download.textEncodingName,
    );
    _debugLog('onDownloadStarting', request.toMap());
    final callback = webviewParams?.onDownloadStarting;
    if (callback != null) {
      await callback(_controllerFromPlatform, request);
    } else if (webviewParams == null) {
      await _inAppBrowserEventHandler?.onDownloadStarting(request);
    }
  }

  Future<bool?> _onPrintRequest(String? url, String? printJobId) async {
    _debugLog('onPrintRequest', {'url': url, 'printJobId': printJobId});
    final callback = webviewParams?.onPrintRequest;
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    if (callback == null && browser == null) return null;

    final uri = decodeNavigationUrl(url);
    final printJob = printJobId == null
        ? null
        : IOSPrintJobController(IOSPrintJobControllerCreationParams(id: printJobId));
    return callback != null
        ? callback(_controllerFromPlatform, uri, printJob)
        : browser?.onPrintRequest(uri, printJob);
  }

  Future<pigeon.WebViewJavaScriptDialogResponse?> _onJsAlert(pigeon.WebViewJavaScriptDialogRequest request) =>
      _dispatchDialog<JsAlertRequest, JsAlertResponse>(
        'onJsAlert',
        request,
        decode: JsAlertRequest.fromMap,
        callback: webviewParams?.onJsAlert,
        browserCallback: _inAppBrowserEventHandler?.onJsAlert,
        encode: (response) => response.toMap(),
      );

  Future<pigeon.WebViewJavaScriptDialogResponse?> _onJsConfirm(
    pigeon.WebViewJavaScriptDialogRequest request,
  ) => _dispatchDialog<JsConfirmRequest, JsConfirmResponse>(
    'onJsConfirm',
    request,
    decode: JsConfirmRequest.fromMap,
    callback: webviewParams?.onJsConfirm,
    browserCallback: _inAppBrowserEventHandler?.onJsConfirm,
    encode: (response) => response.toMap(),
  );

  Future<pigeon.WebViewJavaScriptDialogResponse?> _onJsPrompt(
    pigeon.WebViewJavaScriptDialogRequest request,
  ) => _dispatchDialog<JsPromptRequest, JsPromptResponse>(
    'onJsPrompt',
    request,
    decode: JsPromptRequest.fromMap,
    callback: webviewParams?.onJsPrompt,
    browserCallback: _inAppBrowserEventHandler?.onJsPrompt,
    encode: (response) => response.toMap(),
  );

  Future<pigeon.WebViewJavaScriptDialogResponse?> _dispatchDialog<TRequest extends Object, TResponse>(
    String event,
    pigeon.WebViewJavaScriptDialogRequest request, {
    required TRequest? Function(Map<String, Object?>) decode,
    required FutureOr<TResponse?> Function(dynamic, TRequest)? callback,
    required FutureOr<TResponse?> Function(TRequest)? browserCallback,
    required Map<String, Object?> Function(TResponse) encode,
  }) async {
    final arguments = {
      'url': request.url,
      'message': request.message,
      'isMainFrame': request.isMainFrame,
      if (event == 'onJsPrompt') 'defaultValue': request.defaultValue,
    };
    _debugLog(event, arguments);
    if (callback == null && browserCallback == null) return null;
    final dialog = decode(arguments)!;
    final response = callback != null
        ? await callback(_controllerFromPlatform, dialog)
        : await browserCallback?.call(dialog);
    if (response == null) return null;
    final fields = encode(response);
    return pigeon.WebViewJavaScriptDialogResponse(
      message: fields['message'] as String,
      confirmButtonTitle: fields['confirmButtonTitle'] as String,
      handledByClient: fields['handledByClient'] as bool,
      cancelButtonTitle: fields['cancelButtonTitle'] as String?,
      defaultValue: fields['defaultValue'] as String?,
      value: fields['value'] as String?,
      action: fields['action'] as int?,
    );
  }

  void _onProgressChanged(int progress) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onProgressChanged', {'progress': progress});
    }
    final callback = webviewParams?.onProgressChanged;
    if (callback != null) {
      callback(_controllerFromPlatform, progress);
    } else {
      _inAppBrowserEventHandler?.onProgressChanged(progress);
    }
  }

  void _onTitleChanged(String? title) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onTitleChanged', {'title': title});
    }
    final callback = webviewParams?.onTitleChanged;
    if (callback != null) {
      callback(_controllerFromPlatform, title);
    } else {
      _inAppBrowserEventHandler?.onTitleChanged(title);
    }
  }

  void _onConsoleMessage(String message, int messageLevel) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onConsoleMessage', {'message': message, 'messageLevel': messageLevel});
    }
    _dispatchConsoleMessage(
      ConsoleMessage(message: message, messageLevel: ConsoleMessageLevel.fromNativeValue(messageLevel)),
    );
  }

  ContextMenu? get _eventContextMenu =>
      webviewParams?.contextMenu ?? (_inAppBrowserEventHandler != null ? _inAppBrowser?.contextMenu : null);

  InAppWebViewHitTestResult _decodeHitTest(pigeon.WebViewHitTestResult hitTestResult, {String? event}) {
    if (event != null && PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog(event, {'type': hitTestResult.type, 'extra': hitTestResult.extra});
    }
    return InAppWebViewHitTestResult(
      extra: hitTestResult.extra,
      type: InAppWebViewHitTestResultType.fromNativeValue(hitTestResult.type),
    );
  }

  void _onLongPressHitTestResult(pigeon.WebViewHitTestResult hitTestResult) {
    final result = _decodeHitTest(hitTestResult, event: 'onLongPressHitTestResult');
    final callback = webviewParams?.onLongPressHitTestResult;
    if (callback != null) {
      callback(_controllerFromPlatform, result);
    } else {
      _inAppBrowserEventHandler?.onLongPressHitTestResult(result);
    }
  }

  void _onCreateContextMenu(pigeon.WebViewHitTestResult hitTestResult) {
    final result = _decodeHitTest(hitTestResult, event: 'onCreateContextMenu');
    _eventContextMenu?.onCreateContextMenu?.call(result);
  }

  void _onContextMenuActionItemClicked(pigeon.WebViewContextMenuItemId id, String title) {
    final itemId = switch (id) {
      pigeon.WebViewContextMenuIntegerId(:final value) => value,
      pigeon.WebViewContextMenuStringId(:final value) => value,
    };
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog('onContextMenuActionItemClicked', {'id': itemId, 'title': title});
    }
    final contextMenu = _eventContextMenu;
    if (contextMenu == null) return;

    ContextMenuItem? selectedItem;
    for (final item in contextMenu.menuItems) {
      if (item.id == itemId) {
        selectedItem = item;
        item.action?.call();
        break;
      }
    }
    contextMenu.onContextMenuActionItemClicked?.call(
      selectedItem ??
          ContextMenuItem(
            id: itemId,
            // Keep the public iOS alias on items reported by the system menu.
            // ignore: deprecated_member_use_from_same_package
            iosId: itemId.toString(),
            title: title,
          ),
    );
  }

  void _onHideContextMenu() {
    _debugLog('onHideContextMenu', const <String, Object?>{});
    _eventContextMenu?.onHideContextMenu?.call();
  }

  void _onFullscreenChanged(bool fullscreen) {
    _debugLog(fullscreen ? 'onEnterFullscreen' : 'onExitFullscreen', const <String, Object?>{});
    final callback = fullscreen ? webviewParams?.onEnterFullscreen : webviewParams?.onExitFullscreen;
    if (callback != null) {
      callback(_controllerFromPlatform);
    } else {
      final browser = _inAppBrowserEventHandler;
      if (fullscreen) {
        browser?.onEnterFullscreen();
      } else {
        browser?.onExitFullscreen();
      }
    }
  }

  Future<int?> _onPermissionRequest(pigeon.WebViewPermissionRequest request) async {
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    final response = await _dispatchSecurityDecision<PermissionRequest, PermissionResponse>(
      'onPermissionRequest',
      () => decodePermissionRequest(request),
      callback: webviewParams?.onPermissionRequest,
      browserCallback: browser?.onPermissionRequest,
    );
    return response?.action?.toNativeValue();
  }

  Future<pigeon.WebViewHttpAuthResponse?> _onReceivedHttpAuthRequest(
    pigeon.WebViewAuthenticationChallenge challenge,
  ) async {
    final response = await _dispatchSecurityDecision<HttpAuthenticationChallenge, HttpAuthResponse>(
      'onReceivedHttpAuthRequest',
      () => decodeHttpAuthenticationChallenge(challenge),
      callback: webviewParams?.onReceivedHttpAuthRequest,
      browserCallback: _inAppBrowserEventHandler?.onReceivedHttpAuthRequest,
    );
    if (response == null) return null;
    return pigeon.WebViewHttpAuthResponse(
      username: response.username,
      password: response.password,
      permanentPersistence: response.permanentPersistence,
      action: response.action?.toNativeValue(),
    );
  }

  Future<int?> _onReceivedServerTrustAuthRequest(pigeon.WebViewProtectionSpace protectionSpace) async {
    final response = await _dispatchSecurityDecision<ServerTrustChallenge, ServerTrustAuthResponse>(
      'onReceivedServerTrustAuthRequest',
      () => ServerTrustChallenge(protectionSpace: decodeProtectionSpace(protectionSpace)),
      callback: webviewParams?.onReceivedServerTrustAuthRequest,
      browserCallback: _inAppBrowserEventHandler?.onReceivedServerTrustAuthRequest,
    );
    return response?.action?.toNativeValue();
  }

  Future<pigeon.WebViewClientCertResponse?> _onReceivedClientCertRequest(
    pigeon.WebViewProtectionSpace protectionSpace,
  ) async {
    final response = await _dispatchSecurityDecision<ClientCertChallenge, ClientCertResponse>(
      'onReceivedClientCertRequest',
      () => ClientCertChallenge(protectionSpace: decodeProtectionSpace(protectionSpace)),
      callback: webviewParams?.onReceivedClientCertRequest,
      browserCallback: _inAppBrowserEventHandler?.onReceivedClientCertRequest,
    );
    if (response == null) return null;
    return pigeon.WebViewClientCertResponse(
      certificatePath: response.certificatePath,
      certificatePassword: response.certificatePassword,
      keyStoreType: response.keyStoreType,
      action: response.action?.toNativeValue(),
    );
  }

  Future<bool?> _shouldAllowDeprecatedTLS(pigeon.WebViewAuthenticationChallenge challenge) async {
    final browser = webviewParams == null ? _inAppBrowserEventHandler : null;
    final response =
        await _dispatchSecurityDecision<URLAuthenticationChallenge, ShouldAllowDeprecatedTLSAction>(
          'shouldAllowDeprecatedTLS',
          () => URLAuthenticationChallenge(protectionSpace: decodeProtectionSpace(challenge.protectionSpace)),
          callback: webviewParams?.shouldAllowDeprecatedTLS,
          browserCallback: browser?.shouldAllowDeprecatedTLS,
        );
    final action = response?.toNativeValue();
    return action == null ? null : action == ShouldAllowDeprecatedTLSAction.ALLOW.toNativeValue();
  }

  Future<TResponse?> _dispatchSecurityDecision<TRequest, TResponse>(
    String event,
    TRequest Function() decode, {
    required FutureOr<TResponse?> Function(dynamic, TRequest)? callback,
    required FutureOr<TResponse?> Function(TRequest)? browserCallback,
  }) async {
    _debugLog(event, null);
    if (callback == null && browserCallback == null) return null;
    final request = decode();
    return callback != null ? callback(_controllerFromPlatform, request) : browserCallback?.call(request);
  }

  void _onCameraCaptureStateChanged(int? oldState, int? newState) => _dispatchCaptureState(
    'onCameraCaptureStateChanged',
    oldState,
    newState,
    callback: webviewParams?.onCameraCaptureStateChanged,
    browserCallback: _inAppBrowserEventHandler?.onCameraCaptureStateChanged,
  );

  void _onMicrophoneCaptureStateChanged(int? oldState, int? newState) => _dispatchCaptureState(
    'onMicrophoneCaptureStateChanged',
    oldState,
    newState,
    callback: webviewParams?.onMicrophoneCaptureStateChanged,
    browserCallback: _inAppBrowserEventHandler?.onMicrophoneCaptureStateChanged,
  );

  void _dispatchCaptureState(
    String event,
    int? oldState,
    int? newState, {
    required void Function(dynamic, MediaCaptureState?, MediaCaptureState?)? callback,
    required void Function(MediaCaptureState?, MediaCaptureState?)? browserCallback,
  }) {
    if (PlatformInAppWebViewController.debugLoggingSettings.enabled) {
      _debugLog(event, {'oldState': oldState, 'newState': newState});
    }
    final previous = MediaCaptureState.fromNativeValue(oldState);
    final current = MediaCaptureState.fromNativeValue(newState);
    if (callback != null) {
      callback(_controllerFromPlatform, previous, current);
    } else {
      browserCallback?.call(previous, current);
    }
  }

  InAppWebViewControllerKeepAliveProps _retainState() => InAppWebViewControllerKeepAliveProps(
    injectedScriptsFromURL: _injectedScriptsFromURL,
    javaScriptHandlersMap: _javaScriptHandlersMap,
    userScripts: _userScripts,
    webMessageListenerObjNames: _webMessageListenerObjNames,
    webMessageChannels: _webMessageChannels,
    webMessageListeners: _webMessageListeners,
  );

  void _restoreState(InAppWebViewControllerKeepAliveProps state) {
    _injectedScriptsFromURL = state.injectedScriptsFromURL;
    _javaScriptHandlersMap = state.javaScriptHandlersMap;
    _userScripts = state.userScripts;
    _webMessageListenerObjNames = state.webMessageListenerObjNames;
    _webMessageChannels = state.webMessageChannels as Set<IOSWebMessageChannel>;
    _webMessageListeners = state.webMessageListeners as Set<IOSWebMessageListener>;
  }

  void _init(
    PlatformInAppWebViewControllerCreationParams params, {
    InAppWebViewControllerKeepAliveProps? transferredState,
  }) {
    _controllerFromPlatform = params.webviewParams?.controllerFromPlatform?.call(this) ?? this;

    webStorage = IOSWebStorage(
      IOSWebStorageCreationParams(
        localStorage: IOSLocalStorage.defaultStorage(controller: this),
        sessionStorage: IOSSessionStorage.defaultStorage(controller: this),
      ),
    );

    final webViewParams = params.webviewParams;
    final keepAlive = webViewParams is PlatformInAppWebViewWidgetCreationParams
        ? webViewParams.keepAlive
        : null;
    final state = transferredState ?? _keepAliveMap[keepAlive];
    if (state != null) _restoreState(state);
    if (keepAlive != null) _keepAliveMap[keepAlive] = state ?? _retainState();

    _javaScriptBridgeBinding = _JavaScriptBridgeBinding(_callJavaScriptHandler);
    pigeon.JavaScriptBridgeFlutterApi.setUp(
      _javaScriptBridgeBinding,
      binaryMessenger: _binaryMessenger,
      messageChannelSuffix: _messageChannelSuffix,
    );
    _navigationBinding = _NavigationBinding(this);
    pigeon.WebViewNavigationFlutterApi.setUp(
      _navigationBinding,
      binaryMessenger: _binaryMessenger,
      messageChannelSuffix: _messageChannelSuffix,
    );
    _uiBinding = _UiBinding(this);
    pigeon.WebViewUiFlutterApi.setUp(
      _uiBinding,
      binaryMessenger: _binaryMessenger,
      messageChannelSuffix: _messageChannelSuffix,
    );
    _securityBinding = _SecurityBinding(this);
    pigeon.WebViewSecurityFlutterApi.setUp(
      _securityBinding,
      binaryMessenger: _binaryMessenger,
      messageChannelSuffix: _messageChannelSuffix,
    );
    _viewportBinding = _ViewportBinding(this);
    pigeon.WebViewViewportFlutterApi.setUp(
      _viewportBinding,
      binaryMessenger: _binaryMessenger,
      messageChannelSuffix: _messageChannelSuffix,
    );
  }

  bool _isUrlAbsolute(String url) {
    return url.startsWith("http://") || url.startsWith("https://");
  }
}

class _JavaScriptBridgeBinding extends pigeon.JavaScriptBridgeFlutterApi {
  _JavaScriptBridgeBinding(this._onCall);

  Future<pigeon.JavaScriptHandlerReply> Function(pigeon.JavaScriptHandlerRequest)? _onCall;

  @override
  Future<pigeon.JavaScriptHandlerReply> callHandler(pigeon.JavaScriptHandlerRequest request) async =>
      await _onCall?.call(request) ?? pigeon.JavaScriptHandlerResult(json: 'null');

  void detach() {
    _onCall = null;
  }
}

class _NavigationBinding extends pigeon.WebViewNavigationFlutterApi {
  _NavigationBinding(this._controller);

  IOSInAppWebViewController? _controller;

  @override
  Future<pigeon.WebViewNavigationPolicy?> shouldOverrideUrlLoading(pigeon.WebViewNavigationAction action) =>
      _dispatch('shouldOverrideUrlLoading', (controller) => controller._shouldOverrideUrlLoading(action));

  @override
  Future<pigeon.WebViewNavigationPolicy?> onNavigationResponse(pigeon.WebViewNavigationResponse response) =>
      _dispatch('onNavigationResponse', (controller) => controller._onNavigationResponse(response));

  @override
  Future<void> onLoadEvent(pigeon.WebViewLoadEvent event, String? url) async {
    await _dispatch<void>('onLoadEvent', (controller) => controller._onNavigationLoadEvent(event, url));
  }

  @override
  Future<void> onReceivedError(
    pigeon.WebViewResourceRequest request,
    pigeon.WebViewResourceError error,
  ) async {
    await _dispatch<void>('onReceivedError', (controller) => controller._onReceivedError(request, error));
  }

  @override
  Future<void> onReceivedHttpError(
    pigeon.WebViewResourceRequest request,
    pigeon.WebViewResourceResponse errorResponse,
  ) async {
    await _dispatch<void>(
      'onReceivedHttpError',
      (controller) => controller._onReceivedHttpError(request, errorResponse),
    );
  }

  @override
  Future<void> onUpdateVisitedHistory(String? url, bool? isReload) async {
    await _dispatch<void>(
      'onUpdateVisitedHistory',
      (controller) => controller._onUpdateVisitedHistory(url, isReload),
    );
  }

  @override
  Future<void> onPageCommitVisible(String? url) async {
    await _dispatch<void>('onPageCommitVisible', (controller) => controller._onPageCommitVisible(url));
  }

  @override
  Future<void> onDidReceiveServerRedirectForProvisionalNavigation() async {
    await _dispatch<void>(
      'onDidReceiveServerRedirectForProvisionalNavigation',
      (controller) => controller._onDidReceiveServerRedirectForProvisionalNavigation(),
    );
  }

  @override
  Future<void> onWebContentProcessDidTerminate() async {
    await _dispatch<void>(
      'onWebContentProcessDidTerminate',
      (controller) => controller._onWebContentProcessDidTerminate(),
    );
  }

  Future<T?> _dispatch<T>(String event, FutureOr<T?> Function(IOSInAppWebViewController) callback) async {
    final controller = _controller;
    if (controller == null) return null;
    try {
      return await callback(controller);
    } catch (error, stackTrace) {
      developer.log('Navigation callback failed', name: event, error: error, stackTrace: stackTrace);
      return null;
    }
  }

  void detach() {
    _controller = null;
  }
}

class _UiBinding extends pigeon.WebViewUiFlutterApi {
  _UiBinding(this._controller);

  IOSInAppWebViewController? _controller;

  @override
  Future<bool?> onCreateWindow(pigeon.WebViewNewWindowRequest request) =>
      _dispatch((controller) => controller._onCreateWindow(request));

  @override
  Future<void> onCloseWindow() async {
    await _dispatch<void>((controller) => controller._onCloseWindow());
  }

  @override
  Future<pigeon.WebViewCustomSchemeResponse?> onLoadResourceWithCustomScheme(
    pigeon.WebViewResourceRequest request,
  ) => _dispatch((controller) => controller._onLoadResourceWithCustomScheme(request));

  @override
  Future<void> onDownloadStarting(pigeon.WebViewDownloadRequest request) async {
    await _dispatch<void>((controller) => controller._onDownloadStarting(request));
  }

  @override
  Future<bool?> onPrintRequest(String? url, String? printJobId) =>
      _dispatch((controller) => controller._onPrintRequest(url, printJobId));

  @override
  Future<pigeon.WebViewJavaScriptDialogResponse?> onJsAlert(pigeon.WebViewJavaScriptDialogRequest request) =>
      _dispatch((controller) => controller._onJsAlert(request));

  @override
  Future<pigeon.WebViewJavaScriptDialogResponse?> onJsConfirm(
    pigeon.WebViewJavaScriptDialogRequest request,
  ) => _dispatch((controller) => controller._onJsConfirm(request));

  @override
  Future<pigeon.WebViewJavaScriptDialogResponse?> onJsPrompt(pigeon.WebViewJavaScriptDialogRequest request) =>
      _dispatch((controller) => controller._onJsPrompt(request));

  @override
  Future<void> onProgressChanged(int progress) async {
    await _dispatch<void>((controller) => controller._onProgressChanged(progress));
  }

  @override
  Future<void> onTitleChanged(String? title) async {
    await _dispatch<void>((controller) => controller._onTitleChanged(title));
  }

  @override
  Future<void> onConsoleMessage(String message, int messageLevel) async {
    await _dispatch<void>((controller) => controller._onConsoleMessage(message, messageLevel));
  }

  @override
  Future<void> onLongPressHitTestResult(pigeon.WebViewHitTestResult hitTestResult) async {
    await _dispatch<void>((controller) => controller._onLongPressHitTestResult(hitTestResult));
  }

  @override
  Future<void> onCreateContextMenu(pigeon.WebViewHitTestResult hitTestResult) async {
    await _dispatch<void>((controller) => controller._onCreateContextMenu(hitTestResult));
  }

  @override
  Future<void> onContextMenuActionItemClicked(pigeon.WebViewContextMenuItemId id, String title) async {
    await _dispatch<void>((controller) => controller._onContextMenuActionItemClicked(id, title));
  }

  @override
  Future<void> onHideContextMenu() async {
    await _dispatch<void>((controller) => controller._onHideContextMenu());
  }

  @override
  Future<void> onEnterFullscreen() async {
    await _dispatch<void>((controller) => controller._onFullscreenChanged(true));
  }

  @override
  Future<void> onExitFullscreen() async {
    await _dispatch<void>((controller) => controller._onFullscreenChanged(false));
  }

  Future<T?> _dispatch<T>(FutureOr<T?> Function(IOSInAppWebViewController controller) invoke) =>
      _dispatchFlutterCallback(_controller, invoke);

  void detach() {
    _controller = null;
  }
}

class _SecurityBinding extends pigeon.WebViewSecurityFlutterApi {
  _SecurityBinding(this._controller);

  IOSInAppWebViewController? _controller;

  @override
  Future<int?> onPermissionRequest(pigeon.WebViewPermissionRequest request) =>
      _dispatch((controller) => controller._onPermissionRequest(request));

  @override
  Future<pigeon.WebViewHttpAuthResponse?> onReceivedHttpAuthRequest(
    pigeon.WebViewAuthenticationChallenge challenge,
  ) => _dispatch((controller) => controller._onReceivedHttpAuthRequest(challenge));

  @override
  Future<int?> onReceivedServerTrustAuthRequest(pigeon.WebViewProtectionSpace protectionSpace) =>
      _dispatch((controller) => controller._onReceivedServerTrustAuthRequest(protectionSpace));

  @override
  Future<pigeon.WebViewClientCertResponse?> onReceivedClientCertRequest(
    pigeon.WebViewProtectionSpace protectionSpace,
  ) => _dispatch((controller) => controller._onReceivedClientCertRequest(protectionSpace));

  @override
  Future<bool?> shouldAllowDeprecatedTLS(pigeon.WebViewAuthenticationChallenge challenge) =>
      _dispatch((controller) => controller._shouldAllowDeprecatedTLS(challenge));

  @override
  Future<void> onCameraCaptureStateChanged(int? oldState, int? newState) async {
    await _dispatch<void>((controller) => controller._onCameraCaptureStateChanged(oldState, newState));
  }

  @override
  Future<void> onMicrophoneCaptureStateChanged(int? oldState, int? newState) async {
    await _dispatch<void>((controller) => controller._onMicrophoneCaptureStateChanged(oldState, newState));
  }

  Future<T?> _dispatch<T>(FutureOr<T?> Function(IOSInAppWebViewController controller) invoke) =>
      _dispatchFlutterCallback(_controller, invoke, redactError: true);

  void detach() {
    _controller = null;
  }
}

Future<T?> _dispatchFlutterCallback<T>(
  IOSInAppWebViewController? controller,
  FutureOr<T?> Function(IOSInAppWebViewController controller) invoke, {
  bool redactError = false,
}) async {
  if (controller == null) return null;
  try {
    return await invoke(controller);
  } catch (error) {
    if (redactError) {
      // Security callback errors can contain credentials or certificate data.
      throw PlatformException(code: 'callback-error', message: 'Security callback failed.');
    }
    if (error is! PlatformException) rethrow;
    final details = error.details;
    // The generated Swift reply expects optional string details.
    throw PlatformException(
      code: error.code == 'channel-error' ? 'callback-error' : error.code,
      message: error.message,
      details: details is String ? details : null,
    );
  }
}

class _ViewportBinding extends pigeon.WebViewViewportFlutterApi {
  _ViewportBinding(this._controller);

  IOSInAppWebViewController? _controller;

  @override
  Future<void> onScrollChanged(int x, int y) async {
    _controller?._onScrollChanged(x, y);
  }

  @override
  Future<void> onOverScrolled(int x, int y, bool clampedX, bool clampedY) async {
    _controller?._onOverScrolled(x, y, clampedX, clampedY);
  }

  @override
  Future<void> onZoomScaleChanged(double oldScale, double newScale) async {
    _controller?._onZoomScaleChanged(oldScale, newScale);
  }

  @override
  Future<void> onContentSizeChanged(
    double oldWidth,
    double oldHeight,
    double newWidth,
    double newHeight,
  ) async {
    _controller?._onContentSizeChanged(Size(oldWidth, oldHeight), Size(newWidth, newHeight));
  }

  void detach() {
    _controller = null;
  }
}

/// Object specifying creation parameters for creating a [IOSInAppWebViewController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformInAppWebViewControllerCreationParams] for
/// more information.
@immutable
class IOSInAppWebViewControllerCreationParams extends PlatformInAppWebViewControllerCreationParams {
  /// Creates a new [IOSInAppWebViewControllerCreationParams] instance.
  const IOSInAppWebViewControllerCreationParams({required super.id, super.webviewParams});

  /// Creates a [IOSInAppWebViewControllerCreationParams] instance based on [PlatformInAppWebViewControllerCreationParams].
  factory IOSInAppWebViewControllerCreationParams.fromPlatformInAppWebViewControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformInAppWebViewControllerCreationParams params,
  ) {
    return IOSInAppWebViewControllerCreationParams(id: params.id, webviewParams: params.webviewParams);
  }
}

extension InternalInAppWebViewController on IOSInAppWebViewController {
  static IOSInAppWebViewController createForWidget(
    PlatformInAppWebViewControllerCreationParams params, {
    IOSInAppWebViewController? transferredController,
  }) => IOSInAppWebViewController._(params, transferredState: transferredController?._retainState());

  Future<Map<String, Object?>?> getSettingsMap() async => await _configurationApi?.getSettings();

  Future<void> setSettingsMap(Map<String, Object?> settings) async {
    await _configurationApi?.setSettings(settings);
  }
}
