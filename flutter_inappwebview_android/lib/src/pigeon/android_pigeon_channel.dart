import 'package:flutter/services.dart';

import 'android_api.g.dart';
import 'android_routes.g.dart';

const _notImplemented = 'android-pigeon-unimplemented';

/// Preserves the controller's channel interface while sending Android messages
/// through the generated Pigeon APIs.
class AndroidPigeonChannel extends MethodChannel {
  const AndroidPigeonChannel(String name, [BinaryMessenger? messenger])
    : super(name, const StandardMethodCodec(), messenger);

  @override
  Future<T?> invokeMethod<T>(String method, [Object? arguments]) async {
    try {
      final value = await invokeAndroidCommand(
        AndroidCommands(binaryMessenger: binaryMessenger),
        method,
        name,
        (arguments as Map?)?.cast<String?, Object?>(),
      );
      return value as T?;
    } on PlatformException catch (error) {
      if (error.code == _notImplemented || error.code == 'channel-error') {
        throw MissingPluginException(
          'No implementation found for method $method on channel $name',
        );
      }
      rethrow;
    }
  }

  @override
  void setMethodCallHandler(
    Future<dynamic> Function(MethodCall call)? handler,
  ) {
    final messenger = binaryMessenger;
    if (handler == null) {
      _AndroidEventRegistry.unregister(messenger, this);
    } else {
      _AndroidEventRegistry.register(messenger, this, handler);
    }
  }
}

class _AndroidEventRegistry extends AndroidEventForwarder {
  static final _registries = Expando<_AndroidEventRegistry>();
  final _bindings = <String, _EventBinding>{};

  static void register(
    BinaryMessenger messenger,
    AndroidPigeonChannel owner,
    Future<dynamic> Function(MethodCall) handler,
  ) {
    final existing = _registries[messenger];
    final registry = existing ?? _AndroidEventRegistry();
    registry._bindings[owner.name] = (owner: owner, handler: handler);
    if (existing == null) {
      _registries[messenger] = registry;
      AndroidEvents.setUp(registry, binaryMessenger: messenger);
    }
  }

  static void unregister(
    BinaryMessenger messenger,
    AndroidPigeonChannel owner,
  ) {
    final registry = _registries[messenger];
    if (registry == null ||
        !identical(registry._bindings[owner.name]?.owner, owner)) {
      return;
    }
    registry._bindings.remove(owner.name);
    if (registry._bindings.isEmpty) {
      AndroidEvents.setUp(null, binaryMessenger: messenger);
      _registries[messenger] = null;
    }
  }

  @override
  Future<Object?> dispatch(
    String method,
    String target,
    Map<String?, Object?>? arguments,
  ) async {
    final binding = _bindings[target];
    try {
      if (binding == null) throw MissingPluginException();
      return await binding.handler(MethodCall(method, arguments));
    } on MissingPluginException {
      throw PlatformException(code: _notImplemented);
    }
  }
}

typedef _EventBinding = ({
  AndroidPigeonChannel owner,
  Future<dynamic> Function(MethodCall) handler,
});
