import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/proxy_controller_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.ProxyControllerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `ProxyControllerHostApi.<method>` and returns the received messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.ProxyControllerHostApi.pigeonChannelCodec,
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

  test('setProxyOverride sends the typed settings', () async {
    final received = _mock('setProxyOverride');
    final settings = ProxySettings(
      bypassRules: ['*.internal.invalid'],
      directs: ['direct.invalid'],
      proxyRules: [
        ProxyRule(url: 'http://proxy.invalid:8080'),
        ProxyRule(
          url: 'https://secure.invalid',
          schemeFilter: ProxySchemeFilter.MATCH_HTTPS,
        ),
      ],
      bypassSimpleHostnames: true,
      removeImplicitRules: false,
      reverseBypassEnabled: true,
    );

    await AndroidProxyController.instance().setProxyOverride(
      settings: settings,
    );

    final sent =
        (received.single! as List<Object?>).single!
            as pigeon.ProxyOverrideSettings;
    expect(sent.bypassRules, ['*.internal.invalid']);
    expect(sent.directs, ['direct.invalid']);
    expect(sent.bypassSimpleHostnames, isTrue);
    expect(sent.removeImplicitRules, isFalse);
    expect(sent.reverseBypassEnabled, isTrue);
    expect(sent.proxyRules, hasLength(2));
    expect(sent.proxyRules[0].url, 'http://proxy.invalid:8080');
    expect(sent.proxyRules[0].schemeFilter, isNull);
    expect(sent.proxyRules[1].url, 'https://secure.invalid');
    expect(sent.proxyRules[1].schemeFilter, 'https');
  });

  test('setProxyOverride keeps unset optional flags null', () async {
    final received = _mock('setProxyOverride');

    await AndroidProxyController.instance().setProxyOverride(
      settings: ProxySettings(),
    );

    final sent =
        (received.single! as List<Object?>).single!
            as pigeon.ProxyOverrideSettings;
    expect(sent.bypassRules, isEmpty);
    expect(sent.directs, isEmpty);
    expect(sent.proxyRules, isEmpty);
    expect(sent.bypassSimpleHostnames, isNull);
    expect(sent.removeImplicitRules, isNull);
    expect(sent.reverseBypassEnabled, isFalse);
  });

  test('clearProxyOverride sends no arguments', () async {
    final received = _mock('clearProxyOverride');

    await AndroidProxyController.instance().clearProxyOverride();

    expect(received, [null]);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('clearProxyOverride', reply: <Object?>['error', 'boom', null]);

    await expectLater(
      AndroidProxyController.instance().clearProxyOverride(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
