import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/web_storage_manager_api.g.dart'
    as pigeon;
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebStorageManagerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `WebStorageManagerHostApi.<method>` and returns the received messages.
List<Object?> _mock(String method, List<Object?> reply) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.WebStorageManagerHostApi.pigeonChannelCodec,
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

  test('getOrigins maps origin, quota and usage', () async {
    final received = _mock('getOrigins', <Object?>[
      <Object?>[
        pigeon.WebStorageOriginData(
          origin: 'https://a.test',
          quota: 100,
          usage: 10,
        ),
        pigeon.WebStorageOriginData(origin: 'https://b.test'),
      ],
    ]);

    final origins = await AndroidWebStorageManager.instance().getOrigins();

    expect(received, hasLength(1));
    expect(origins, hasLength(2));
    expect(origins[0].origin, 'https://a.test');
    expect(origins[0].quota, 100);
    expect(origins[0].usage, 10);
    expect(origins[1].origin, 'https://b.test');
    expect(origins[1].quota, isNull);
    expect(origins[1].usage, isNull);
  });

  test('deleteAllData sends the command', () async {
    final received = _mock('deleteAllData', <Object?>[null]);

    await AndroidWebStorageManager.instance().deleteAllData();

    expect(received, hasLength(1));
  });

  test('deleteOrigin sends the origin', () async {
    final received = _mock('deleteOrigin', <Object?>[null]);

    await AndroidWebStorageManager.instance().deleteOrigin(
      origin: 'https://a.test',
    );

    expect(received.single, ['https://a.test']);
  });

  test('getQuotaForOrigin returns the value or 0 for null', () async {
    final received = _mock('getQuotaForOrigin', <Object?>[42]);
    final manager = AndroidWebStorageManager.instance();

    expect(await manager.getQuotaForOrigin(origin: 'https://a.test'), 42);
    expect(received.single, ['https://a.test']);

    _mock('getQuotaForOrigin', <Object?>[null]);
    expect(await manager.getQuotaForOrigin(origin: 'https://a.test'), 0);
  });

  test('getUsageForOrigin returns the value or 0 for null', () async {
    final received = _mock('getUsageForOrigin', <Object?>[7]);
    final manager = AndroidWebStorageManager.instance();

    expect(await manager.getUsageForOrigin(origin: 'https://a.test'), 7);
    expect(received.single, ['https://a.test']);

    _mock('getUsageForOrigin', <Object?>[null]);
    expect(await manager.getUsageForOrigin(origin: 'https://a.test'), 0);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('deleteAllData', <Object?>['error', 'boom', null]);

    await expectLater(
      AndroidWebStorageManager.instance().deleteAllData(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
