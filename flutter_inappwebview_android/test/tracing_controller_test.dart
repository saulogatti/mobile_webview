import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/tracing_controller_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.TracingControllerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

List<Object?> _mock(String method, List<Object?> reply) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.TracingControllerHostApi.pigeonChannelCodec,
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

  test('start sends the settings map', () async {
    final received = _mock('start', <Object?>[true]);

    await AndroidTracingController.instance().start(
      settings: TracingSettings(
        categories: [TracingCategory.CATEGORIES_ALL],
        tracingMode: TracingMode.RECORD_UNTIL_FULL,
      ),
    );

    final sent = (received.single! as List<Object?>).single! as Map;
    expect(sent['categories'], [
      TracingCategory.CATEGORIES_ALL.toNativeValue(),
    ]);
    expect(sent['tracingMode'], TracingMode.RECORD_UNTIL_FULL.toNativeValue());
  });

  test('stop sends the file path and returns the result', () async {
    final received = _mock('stop', <Object?>[true]);

    final result = await AndroidTracingController.instance().stop(
      filePath: '/tmp/trace.json',
    );

    expect(result, isTrue);
    expect(received.single, <Object?>['/tmp/trace.json']);
  });

  test('stop without a file path sends null', () async {
    final received = _mock('stop', <Object?>[false]);

    final result = await AndroidTracingController.instance().stop();

    expect(result, isFalse);
    expect(received.single, <Object?>[null]);
  });

  test('isTracing returns the native value', () async {
    _mock('isTracing', <Object?>[true]);

    expect(await AndroidTracingController.instance().isTracing(), isTrue);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('isTracing', <Object?>['error', 'boom', null]);

    await expectLater(
      AndroidTracingController.instance().isTracing(),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'error')),
    );
  });
}
