import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/android_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/AndroidApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
// The target identifies the existing manager or view instance. Each operation
// has a separate Pigeon channel. Map payloads keep the platform model codecs
// shared with the existing Android controllers.
@HostApi()
abstract class AndroidCommands {
  @asyncCallback
  Object? addUserScript(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? addWebMessageListener(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? apply(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? callAsyncJavaScript(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? canGoBack(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? canGoBackOrForward(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? canGoForward(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? canScrollHorizontally(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? canScrollVertically(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? cancel(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearAllAuthCredentials(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? clearAllCache(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearCache(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearClientCertPreferences(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? clearFocus(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearFormData(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearHistory(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearMatches(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearProxyOverride(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? clearSslPreferences(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? close(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? createWebMessageChannel(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? deleteAllCookies(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? deleteAllData(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? deleteCookie(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? deleteCookies(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? deleteOrigin(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? disableWebView(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? dispose(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? disposeKeepAlive(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? enableSlowWholeDocumentDraw(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? evaluateJavascript(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? findAll(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? findNext(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? flush(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? formatDate(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getActiveFindSession(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getAllAuthCredentials(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getAllowContentAccess(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getAllowFileAccess(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getBlockNetworkLoads(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getCacheMode(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getCertificate(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getContentHeight(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getContentWidth(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getCookies(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getCopyBackForwardList(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getCurrentWebViewPackage(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getDefaultSlingshotDistance(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getDefaultUserAgent(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getHitTestResult(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getHttpAuthCredentials(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getInfo(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getJavaScriptBridgeName(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getMaxToolbarItems(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getMetaThemeColor(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getOriginalUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getOrigins(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getPackageName(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getProgress(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getQuotaForOrigin(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSafeBrowsingPrivacyPolicyUrl(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getScrollX(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getScrollY(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSearchText(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSelectedText(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSettings(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSize(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getSystemVersion(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getTitle(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getUsageForOrigin(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getVariationsHeader(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? getWebCookieExpirationDate(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? getZoomScale(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? goBack(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? goBackOrForward(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? goForward(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? hide(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? hideInputMethod(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? injectCSSCode(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? injectCSSFileFromUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? injectJavascriptFileFromUrl(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? isAvailable(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isEnabled(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isEngagementSignalsApiAvailable(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? isFeatureSupported(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isHidden(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isInFullscreen(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isLoading(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isMultiProcessEnabled(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? isRefreshing(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isSecureContext(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? isStartupFeatureSupported(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? isTracing(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? launchUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? loadData(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? loadFile(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? loadUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? mayLaunchUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? open(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? openWithSystemBrowser(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? pageDown(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? pageUp(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? pause(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? pauseTimers(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? postMessage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? postUrl(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? postWebMessage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? printCurrentPage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? reload(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? removeAllUserScripts(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? removeHttpAuthCredential(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? removeHttpAuthCredentials(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? removeSessionCookies(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? removeUserScript(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? removeUserScriptsByGroupName(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? requestFocus(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? requestFocusNodeHref(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? requestImageRef(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? requestPostMessageChannel(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? restart(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? restoreState(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? resume(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? resumeTimers(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? run(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? saveState(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? saveWebArchive(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? scrollBy(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? scrollTo(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setAllowContentAccess(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setAllowFileAccess(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setBackgroundColor(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setBlockNetworkLoads(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setCacheMode(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setColor(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setContextMenu(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setCookie(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setDistanceToTriggerSync(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setEnabled(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setHttpAuthCredential(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setJavaScriptBridgeName(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setProxyOverride(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setRefreshing(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setSafeBrowsingAllowlist(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setSearchText(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setServiceWorkerClient(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setSettings(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setSize(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setSlingshotDistance(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? setWebContentsDebuggingEnabled(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? setWebMessageCallback(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? show(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? showInputMethod(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? start(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? startSafeBrowsing(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? stop(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? stopLoading(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? takeScreenshot(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? updateActionButton(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? updateSecondaryToolbar(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? validateRelationship(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? zoomBy(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? zoomIn(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? zoomOut(String target, Map<String?, Object?>? arguments);
}

@FlutterApi()
abstract class AndroidEvents {
  @asyncCallback
  Object? handle(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onBrowserCreated(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onCallJsHandler(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onCloseWindow(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onClosed(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onComplete(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onCompletedInitialLoad(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onConsoleMessage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onContextMenuActionItemClicked(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onCreateContextMenu(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onCreateWindow(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onDownloadStarting(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onEnterFullscreen(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onExit(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onExitFullscreen(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onFindResultReceived(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onFormResubmission(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onGeolocationPermissionsHidePrompt(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onGeolocationPermissionsShowPrompt(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onGreatestScrollPercentageIncreased(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onHideContextMenu(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onItemActionPerform(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onJsAlert(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onJsBeforeUnload(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onJsConfirm(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onJsPrompt(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onLoadResourceWithCustomScheme(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onLoadStart(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onLoadStop(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onLongPressHitTestResult(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onMenuItemClicked(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onMessage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onMessageChannelReady(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onNavigationEvent(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onOpened(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onOverScrolled(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onPageCommitVisible(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onPermissionRequest(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onPermissionRequestCanceled(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onPostMessage(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onPrintRequest(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onProgressChanged(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onReceivedClientCertRequest(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onReceivedError(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onReceivedHttpAuthRequest(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onReceivedHttpError(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onReceivedIcon(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onReceivedLoginRequest(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onReceivedServerTrustAuthRequest(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onReceivedTouchIconUrl(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onRefresh(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onRelationshipValidationResult(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onRenderProcessGone(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onRenderProcessResponsive(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onRenderProcessUnresponsive(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onRequestFocus(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onSafeBrowsingHit(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onScrollChanged(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onSecondaryItemActionPerform(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onServiceConnected(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onSessionEnded(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onShowFileChooser(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onTitleChanged(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onUpdateVisitedHistory(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onVerticalScrollEvent(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? onWebViewCreated(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onZoomScaleChanged(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? shouldInterceptRequest(
    String target,
    Map<String?, Object?>? arguments,
  );

  @asyncCallback
  Object? shouldOverrideUrlLoading(
    String target,
    Map<String?, Object?>? arguments,
  );
}
