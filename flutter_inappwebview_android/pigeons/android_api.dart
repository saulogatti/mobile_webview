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
// Every command moved to a typed HostApi (slice 4e1): no command is left.
abstract class AndroidCommands {}

@FlutterApi()
abstract class AndroidEvents {
  @asyncCallback
  Object? onCallJsHandler(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onCloseWindow(String target, Map<String?, Object?>? arguments);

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
  Object? onHideContextMenu(String target, Map<String?, Object?>? arguments);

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
  Object? onShowFileChooser(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onTitleChanged(String target, Map<String?, Object?>? arguments);

  @asyncCallback
  Object? onUpdateVisitedHistory(
    String target,
    Map<String?, Object?>? arguments,
  );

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
