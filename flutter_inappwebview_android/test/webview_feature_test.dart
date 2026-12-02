import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/webview_feature_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart'
    hide AndroidWebViewFeature;
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebViewFeatureHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `WebViewFeatureHostApi.<method>` and returns the received messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.WebViewFeatureHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    received.add(message);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
  return received;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'isFeatureSupported sends the native value and parses the reply',
    () async {
      final received = _mock('isFeatureSupported', reply: <Object?>[true]);

      final supported = await AndroidWebViewFeature.instance()
          .isFeatureSupported(WebViewFeature.FORCE_DARK);

      expect(supported, isTrue);
      expect(received.single, [WebViewFeature.FORCE_DARK.toNativeValue()]);
    },
  );

  test('isFeatureSupported returns false when native says false', () async {
    _mock('isFeatureSupported', reply: <Object?>[false]);

    expect(
      await AndroidWebViewFeature.instance().isFeatureSupported(
        WebViewFeature.FORCE_DARK,
      ),
      isFalse,
    );
  });

  test('isStartupFeatureSupported sends the native value', () async {
    final received = _mock('isStartupFeatureSupported', reply: <Object?>[true]);

    final supported = await AndroidWebViewFeature.instance()
        .isStartupFeatureSupported(
          WebViewFeature.STARTUP_FEATURE_SET_DATA_DIRECTORY_SUFFIX,
        );

    expect(supported, isTrue);
    expect(received.single, [
      WebViewFeature.STARTUP_FEATURE_SET_DATA_DIRECTORY_SUFFIX.toNativeValue(),
    ]);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('isFeatureSupported', reply: <Object?>['error', 'boom', null]);

    await expectLater(
      AndroidWebViewFeature.instance().isFeatureSupported(
        WebViewFeature.FORCE_DARK,
      ),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
