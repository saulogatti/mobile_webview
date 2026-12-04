import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/src/pigeon/android_api.g.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix = 'dev.flutter.pigeon.flutter_inappwebview_android';

/// One command received by the fake Android side.
typedef AndroidCommandCall = ({
  String method,
  String target,
  Map<Object?, Object?>? arguments,
});

/// Fakes the Android side of the Pigeon adapter (`AndroidCommands` and
/// `AndroidEvents`) on the test binary messenger.
///
/// It pins today's wire contract (method name, target and argument keys), so
/// each migration slice can prove it kept the Dart behavior.
class AndroidPigeonMock {
  AndroidPigeonMock() {
    addTearDown(reset);
  }

  final calls = <AndroidCommandCall>[];
  final _mocked = <String>{};

  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Answers `AndroidCommands.<method>` with [reply]. Throwing a
  /// [PlatformException] from [reply] sends a Pigeon error back.
  void onCommand(
    String method, [
    Object? Function(String target, Map<Object?, Object?>? arguments)? reply,
  ]) {
    final channel = BasicMessageChannel<Object?>(
      '$_prefix.AndroidCommands.$method',
      AndroidCommands.pigeonChannelCodec,
    );
    _mocked.add(method);
    _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
      final list = message! as List<Object?>;
      final target = list[0]! as String;
      final arguments = list[1] as Map<Object?, Object?>?;
      calls.add((method: method, target: target, arguments: arguments));
      try {
        return <Object?>[reply?.call(target, arguments)];
      } on PlatformException catch (error) {
        return <Object?>[error.code, error.message, error.details];
      }
    });
  }

  /// Answers every listed command with `null`.
  void onCommands(Iterable<String> methods) => methods.forEach(onCommand);

  /// Sends `AndroidEvents.<method>` from the fake Android side and returns the
  /// raw Pigeon reply: `[value]` on success or `[code, message, details]`.
  Future<List<Object?>?> sendEvent(
    String method,
    String target, [
    Map<Object?, Object?>? arguments,
  ]) async {
    const codec = AndroidEvents.pigeonChannelCodec;
    final reply = await _messenger.handlePlatformMessage(
      '$_prefix.AndroidEvents.$method',
      codec.encodeMessage(<Object?>[target, arguments]),
      null,
    );
    return codec.decodeMessage(reply) as List<Object?>?;
  }

  /// The single call recorded for [method].
  AndroidCommandCall single(String method) =>
      calls.where((call) => call.method == method).single;

  void reset() {
    for (final method in _mocked) {
      _messenger.setMockDecodedMessageHandler<Object?>(
        BasicMessageChannel<Object?>(
          '$_prefix.AndroidCommands.$method',
          AndroidCommands.pigeonChannelCodec,
        ),
        null,
      );
    }
    _mocked.clear();
    calls.clear();
  }
}
