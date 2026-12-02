import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/process_global_config_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _channelName =
    'dev.flutter.pigeon.flutter_inappwebview_android.ProcessGlobalConfigHostApi.apply';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

List<Object?> _mock({List<Object?> reply = const <Object?>[true]}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    _channelName,
    pigeon.ProcessGlobalConfigHostApi.pigeonChannelCodec,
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

  test('apply sends the settings map', () async {
    final received = _mock();
    final settings = ProcessGlobalConfigSettings(
      dataDirectorySuffix: 'suffix',
      directoryBasePaths: ProcessGlobalConfigDirectoryBasePaths(
        dataDirectoryBasePath: '/data',
        cacheDirectoryBasePath: '/cache',
      ),
    );

    await AndroidProcessGlobalConfig.instance().apply(settings: settings);

    final sent = (received.single! as List<Object?>).single! as Map;
    expect(sent['dataDirectorySuffix'], 'suffix');
    expect(sent['directoryBasePaths'], {
      'dataDirectoryBasePath': '/data',
      'cacheDirectoryBasePath': '/cache',
    });
  });

  test('apply completes when native reports no activity', () async {
    _mock(reply: <Object?>[false]);

    await AndroidProcessGlobalConfig.instance().apply(
      settings: ProcessGlobalConfigSettings(dataDirectorySuffix: 'suffix'),
    );
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock(reply: <Object?>['ProcessGlobalConfigM', '', 'details']);

    await expectLater(
      AndroidProcessGlobalConfig.instance().apply(
        settings: ProcessGlobalConfigSettings(dataDirectorySuffix: 'suffix'),
      ),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'ProcessGlobalConfigM',
        ),
      ),
    );
  });
}
