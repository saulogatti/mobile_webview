import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/print_job_controller_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'print-fixture';
const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.PrintJobControllerHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.PrintJobControllerFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `PrintJobControllerHostApi.<method>.<id>` and records the call.
void _mock(
  String method,
  List<String> calls, {
  List<Object?> reply = const <Object?>[null],
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$_id',
    pigeon.PrintJobControllerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add(method);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `PrintJobControllerFlutterApi.onComplete` as Java would.
Future<Object?> _sendOnComplete(bool completed, String? error) async {
  const codec = pigeon.PrintJobControllerHostApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onComplete.$_id',
    codec.encodeMessage(<Object?>[completed, error]),
    (_) {},
  );
  return codec.decodeMessage(reply);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidPrintJobController newController() => AndroidPrintJobController(
    AndroidPrintJobControllerCreationParams(id: _id),
  );

  test('cancel, restart and getInfo use the print job channels', () async {
    final calls = <String>[];
    _mock('cancel', calls);
    _mock('restart', calls);
    _mock('dispose', calls);
    _mock(
      'getInfo',
      calls,
      reply: [
        pigeon.AndroidPrintJobInfo(
          state: 5,
          copies: 2,
          numberOfPages: 3,
          creationTime: 1700000000000,
          label: 'fixture',
          printerId: 'printer-1',
        ),
      ],
    );
    final controller = newController();

    await controller.cancel();
    await controller.restart();
    final info = await controller.getInfo();
    await controller.dispose();

    expect(calls, ['cancel', 'restart', 'getInfo', 'dispose']);
    expect(info?.state, PrintJobState.COMPLETED);
    expect(info?.copies, 2);
    expect(info?.numberOfPages, 3);
    expect(info?.label, 'fixture');
    expect(info?.printer?.id, 'printer-1');
  });

  test('getInfo is null when Android answers null', () async {
    final calls = <String>[];
    _mock('getInfo', calls);
    _mock('dispose', calls);
    final controller = newController();
    addTearDown(controller.dispose);

    expect(await controller.getInfo(), isNull);
  });

  test('a native error becomes a PlatformException', () async {
    final calls = <String>[];
    _mock('dispose', calls);
    _mock('cancel', calls, reply: ['error', 'boom', null]);
    final controller = newController();
    addTearDown(controller.dispose);

    await expectLater(
      controller.cancel(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });

  test('onComplete event reaches the callback', () async {
    final calls = <String>[];
    _mock('dispose', calls);
    final controller = newController();
    addTearDown(controller.dispose);
    final completions = <(bool, String?)>[];
    controller.onComplete = (completed, error) async {
      completions.add((completed, error));
    };

    final reply = await _sendOnComplete(false, 'cancelled');

    expect(reply, isEmpty);
    expect(completions, [(false, 'cancelled')]);
  });

  test('dispose stops delivering events', () async {
    final calls = <String>[];
    _mock('dispose', calls);
    final controller = newController();
    final completions = <(bool, String?)>[];
    controller.onComplete = (completed, error) async {
      completions.add((completed, error));
    };

    await controller.dispose();
    final reply = await _messenger.handlePlatformMessage(
      '$_eventPrefix.onComplete.$_id',
      pigeon.PrintJobControllerHostApi.pigeonChannelCodec.encodeMessage(
        <Object?>[true, null],
      ),
      (_) {},
    );

    expect(reply, isNull);
    expect(completions, isEmpty);
  });

  test('calls after dispose are no-ops', () async {
    final calls = <String>[];
    _mock('dispose', calls);
    _mock('cancel', calls);
    final controller = newController();

    await controller.dispose();
    await controller.dispose();
    await controller.cancel();

    expect(calls, ['dispose']);
    expect(await controller.getInfo(), isNull);
  });

  test('a failing native dispose still unregisters the events', () async {
    final calls = <String>[];
    _mock('dispose', calls, reply: <Object?>['error', 'boom', null]);
    final controller = newController();
    final completions = <bool>[];
    controller.onComplete = (completed, _) async => completions.add(completed);

    await expectLater(controller.dispose(), throwsA(isA<PlatformException>()));
    final reply = await _messenger.handlePlatformMessage(
      '$_eventPrefix.onComplete.$_id',
      pigeon.PrintJobControllerHostApi.pigeonChannelCodec.encodeMessage(
        <Object?>[true, null],
      ),
      (_) {},
    );

    expect(reply, isNull);
    expect(completions, isEmpty);
  });
}
