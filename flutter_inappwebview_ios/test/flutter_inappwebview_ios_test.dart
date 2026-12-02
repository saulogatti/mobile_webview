import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_ios/flutter_inappwebview_ios.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Safari delegates website data clearing to Pigeon', () async {
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.flutter_inappwebview_ios.SafariBrowserManagerHostApi.clearWebsiteData',
      pigeon.SafariBrowserManagerHostApi.pigeonChannelCodec,
    );
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockDecodedMessageHandler(channel, (message) async {
      expect(message, isNull);
      calls++;
      return <Object?>[null];
    });
    addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));

    await IOSChromeSafariBrowser.static().clearWebsiteData();
    expect(calls, 1);
  });

  test('browser WebView routes Pigeon calls through its own suffix', () async {
    const suffix = 'browser-route-fixture';
    const url = 'https://browser-fixture.invalid/';
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.flutter_inappwebview_ios.WebViewNavigationHostApi.getUrl.$suffix',
      pigeon.WebViewNavigationHostApi.pigeonChannelCodec,
    );
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final browser = IOSInAppBrowser(const IOSInAppBrowserCreationParams());
    final controller = IOSInAppWebViewController.fromInAppBrowser(
      const IOSInAppWebViewControllerCreationParams(id: 'browser-fixture'),
      suffix,
      browser,
      null,
      binaryMessenger: messenger,
    );
    messenger.setMockDecodedMessageHandler(channel, (message) async {
      expect(message, isNull);
      return <Object?>[url];
    });
    addTearDown(() {
      controller.dispose();
      messenger.setMockDecodedMessageHandler(channel, null);
    });

    expect((await controller.getUrl())?.toString(), url);
  });

  test('migrated commands reject a disposed controller in debug mode', () async {
    final controller = IOSInAppWebViewController(
      const IOSInAppWebViewControllerCreationParams(id: 'disposed-webview'),
    );
    controller.dispose();
    controller.dispose();

    await expectLater(controller.requestFocus(), throwsFlutterError);
    await expectLater(controller.takeScreenshot(), throwsFlutterError);
    await expectLater(controller.isSecureContext(), throwsFlutterError);
    await expectLater(controller.resumeTimers(), throwsFlutterError);
  });
}
