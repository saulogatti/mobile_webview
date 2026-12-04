import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _target = 'com.pichillilorenzo/flutter_inappwebview_proxycontroller';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('setProxyOverride sends the settings map', () async {
    final mock = AndroidPigeonMock()..onCommand('setProxyOverride');
    final settings = ProxySettings(
      bypassRules: ['*.internal.invalid'],
      directs: ['direct.invalid'],
      proxyRules: [ProxyRule(url: 'http://proxy.invalid:8080')],
      bypassSimpleHostnames: true,
      removeImplicitRules: false,
      reverseBypassEnabled: true,
    );

    await AndroidProxyController.instance().setProxyOverride(
      settings: settings,
    );

    final call = mock.single('setProxyOverride');
    expect(call.target, _target);
    final sent = call.arguments!['settings']! as Map<Object?, Object?>;
    expect(sent['bypassRules'], ['*.internal.invalid']);
    expect(sent['directs'], ['direct.invalid']);
    expect(sent['bypassSimpleHostnames'], isTrue);
    expect(sent['removeImplicitRules'], isFalse);
    expect(sent['reverseBypassEnabled'], isTrue);
    final rule = (sent['proxyRules']! as List).single as Map<Object?, Object?>;
    expect(rule['url'], 'http://proxy.invalid:8080');
  });

  test('clearProxyOverride sends no arguments', () async {
    final mock = AndroidPigeonMock()..onCommand('clearProxyOverride');

    await AndroidProxyController.instance().clearProxyOverride();

    final call = mock.single('clearProxyOverride');
    expect(call.target, _target);
    expect(call.arguments, isEmpty);
  });
}
