import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/in_app_webview_manager_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.InAppWebViewManagerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `InAppWebViewManagerHostApi.<method>` and returns the received
/// messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.InAppWebViewManagerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    received.add(message);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
  return received;
}

AndroidInAppWebViewController get _controller =>
    AndroidInAppWebViewController.static();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'getDefaultUserAgent returns the user agent or an empty string',
    () async {
      _mock('getDefaultUserAgent', reply: <Object?>['agent']);
      expect(await _controller.getDefaultUserAgent(), 'agent');

      _mock('getDefaultUserAgent');
      expect(await _controller.getDefaultUserAgent(), '');
    },
  );

  test('clearClientCertPreferences sends no arguments', () async {
    final received = _mock(
      'clearClientCertPreferences',
      reply: <Object?>[true],
    );

    await _controller.clearClientCertPreferences();

    expect(received, [null]);
  });

  test(
    'getSafeBrowsingPrivacyPolicyUrl parses the url or returns null',
    () async {
      _mock(
        'getSafeBrowsingPrivacyPolicyUrl',
        reply: <Object?>['https://policy.invalid/'],
      );
      expect(
        await _controller.getSafeBrowsingPrivacyPolicyUrl(),
        WebUri('https://policy.invalid/'),
      );

      _mock('getSafeBrowsingPrivacyPolicyUrl');
      expect(await _controller.getSafeBrowsingPrivacyPolicyUrl(), isNull);
    },
  );

  test(
    'setSafeBrowsingAllowlist sends the hosts and returns the result',
    () async {
      final received = _mock(
        'setSafeBrowsingAllowlist',
        reply: <Object?>[true],
      );

      final result = await _controller.setSafeBrowsingAllowlist(
        hosts: ['a.invalid', 'b.invalid'],
      );

      expect(result, isTrue);
      expect(received.single, [
        ['a.invalid', 'b.invalid'],
      ]);
    },
  );

  test('setSafeBrowsingWhitelist forwards to the allowlist command', () async {
    final received = _mock('setSafeBrowsingAllowlist', reply: <Object?>[false]);

    // ignore: deprecated_member_use
    final result = await _controller.setSafeBrowsingWhitelist(
      hosts: ['a.invalid'],
    );

    expect(result, isFalse);
    expect(received.single, [
      ['a.invalid'],
    ]);
  });

  test('getCurrentWebViewPackage parses the typed package info', () async {
    _mock(
      'getCurrentWebViewPackage',
      reply: <Object?>[
        pigeon.AndroidWebViewPackageInfo(
          packageName: 'com.google.android.webview',
          versionName: '120.0',
        ),
      ],
    );

    final info = await _controller.getCurrentWebViewPackage();

    expect(info?.packageName, 'com.google.android.webview');
    expect(info?.versionName, '120.0');
  });

  test('getCurrentWebViewPackage returns null when native has none', () async {
    _mock('getCurrentWebViewPackage');

    expect(await _controller.getCurrentWebViewPackage(), isNull);
  });

  test('setWebContentsDebuggingEnabled sends the flag', () async {
    final received = _mock('setWebContentsDebuggingEnabled');

    await _controller.setWebContentsDebuggingEnabled(true);

    expect(received.single, [true]);
  });

  test('getVariationsHeader returns the header or null', () async {
    _mock('getVariationsHeader', reply: <Object?>['header']);
    expect(await _controller.getVariationsHeader(), 'header');

    _mock('getVariationsHeader');
    expect(await _controller.getVariationsHeader(), isNull);
  });

  test('isMultiProcessEnabled returns the native flag', () async {
    _mock('isMultiProcessEnabled', reply: <Object?>[true]);
    expect(await _controller.isMultiProcessEnabled(), isTrue);

    _mock('isMultiProcessEnabled', reply: <Object?>[false]);
    expect(await _controller.isMultiProcessEnabled(), isFalse);
  });

  test('disableWebView sends no arguments', () async {
    final received = _mock('disableWebView');

    await _controller.disableWebView();

    expect(received, [null]);
  });

  test('disposeKeepAlive sends the keep alive id', () async {
    final received = _mock('disposeKeepAlive');
    final keepAlive = InAppWebViewKeepAlive();

    await _controller.disposeKeepAlive(keepAlive);

    expect(received.single, [keepAlive.id]);
  });

  test('clearAllCache sends includeDiskFiles and defaults to true', () async {
    final received = _mock('clearAllCache');

    await _controller.clearAllCache();
    await _controller.clearAllCache(includeDiskFiles: false);

    expect(received, [
      [true],
      [false],
    ]);
  });

  test('enableSlowWholeDocumentDraw sends no arguments', () async {
    final received = _mock('enableSlowWholeDocumentDraw');

    await _controller.enableSlowWholeDocumentDraw();

    expect(received, [null]);
  });

  test('setJavaScriptBridgeName sends the bridge name', () async {
    final received = _mock('setJavaScriptBridgeName');

    await _controller.setJavaScriptBridgeName('myBridge');

    expect(received.single, ['myBridge']);
  });

  test('getJavaScriptBridgeName returns the name or an empty string', () async {
    _mock('getJavaScriptBridgeName', reply: <Object?>['flutter_inappwebview']);
    expect(await _controller.getJavaScriptBridgeName(), 'flutter_inappwebview');

    _mock('getJavaScriptBridgeName');
    expect(await _controller.getJavaScriptBridgeName(), '');
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('disableWebView', reply: <Object?>['error', 'boom', null]);

    await expectLater(
      _controller.disableWebView(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
