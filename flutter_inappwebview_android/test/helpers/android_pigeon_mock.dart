import 'package:flutter_inappwebview_android/src/pigeon/android_api.g.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix = 'dev.flutter.pigeon.flutter_inappwebview_android';

/// Fakes the Android side of the Pigeon adapter on the test binary messenger.
///
/// `AndroidCommands` has no command left (every command has a typed API), so
/// only the Java to Dart events (`AndroidEvents`) can be sent. It pins the
/// event wire contract (method name, target and argument keys).
class AndroidPigeonMock {
  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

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
}
