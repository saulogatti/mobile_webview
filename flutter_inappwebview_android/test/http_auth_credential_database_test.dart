import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/http_auth_credential_database_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.HttpAuthCredentialDatabaseHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `HttpAuthCredentialDatabaseHostApi.<method>` and returns the received
/// messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.HttpAuthCredentialDatabaseHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    received.add(message);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
  return received;
}

void _expectSpace(Object? sent) {
  final space = sent! as pigeon.HttpAuthProtectionSpace;
  expect(space.host, 'auth-fixture.invalid');
  expect(space.protocol, 'https');
  expect(space.realm, 'fixture-realm');
  expect(space.port, 443);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AndroidHttpAuthCredentialDatabase database;
  final space = URLProtectionSpace(
    host: 'auth-fixture.invalid',
    protocol: 'https',
    realm: 'fixture-realm',
    port: 443,
  );
  final credential = URLCredential(username: 'user', password: 'secret');

  setUp(() => database = AndroidHttpAuthCredentialDatabase.instance());

  test(
    'getAllAuthCredentials maps protection spaces and credentials',
    () async {
      final received = _mock(
        'getAllAuthCredentials',
        reply: [
          [
            pigeon.HttpAuthCredentialGroup(
              protectionSpace: pigeon.HttpAuthProtectionSpace(
                host: 'auth-fixture.invalid',
                protocol: 'https',
                realm: 'fixture-realm',
                port: 443,
              ),
              credentials: [
                pigeon.HttpAuthCredential(username: 'user', password: 'secret'),
              ],
            ),
          ],
        ],
      );

      final all = await database.getAllAuthCredentials();

      expect(received, [null]);
      expect(all.single.protectionSpace?.host, 'auth-fixture.invalid');
      expect(all.single.protectionSpace?.port, 443);
      expect(all.single.credentials?.single.username, 'user');
      expect(all.single.credentials?.single.password, 'secret');
    },
  );

  test('getAllAuthCredentials returns an empty list when empty', () async {
    _mock('getAllAuthCredentials', reply: [<Object?>[]]);

    expect(await database.getAllAuthCredentials(), isEmpty);
  });

  test('getHttpAuthCredentials sends the protection space', () async {
    final received = _mock(
      'getHttpAuthCredentials',
      reply: [
        [pigeon.HttpAuthCredential(username: 'user', password: 'secret')],
      ],
    );

    final result = await database.getHttpAuthCredentials(
      protectionSpace: space,
    );

    _expectSpace((received.single! as List<Object?>).single);
    expect(result.single.username, 'user');
    expect(result.single.password, 'secret');
  });

  test('setHttpAuthCredential sends the space and credential', () async {
    final received = _mock('setHttpAuthCredential');

    await database.setHttpAuthCredential(
      protectionSpace: space,
      credential: credential,
    );

    final args = received.single! as List<Object?>;
    _expectSpace(args[0]);
    expect(args[1], 'user');
    expect(args[2], 'secret');
  });

  test('removeHttpAuthCredential sends the space and credential', () async {
    final received = _mock('removeHttpAuthCredential');

    await database.removeHttpAuthCredential(
      protectionSpace: space,
      credential: credential,
    );

    final args = received.single! as List<Object?>;
    _expectSpace(args[0]);
    expect(args[1], 'user');
    expect(args[2], 'secret');
  });

  test('removeHttpAuthCredentials sends the protection space', () async {
    final received = _mock('removeHttpAuthCredentials');

    await database.removeHttpAuthCredentials(protectionSpace: space);

    _expectSpace((received.single! as List<Object?>).single);
  });

  test('clearAllAuthCredentials sends no arguments', () async {
    final received = _mock('clearAllAuthCredentials');

    await database.clearAllAuthCredentials();

    expect(received, [null]);
  });

  test('a protection space without optional fields keeps them null', () async {
    final received = _mock('removeHttpAuthCredentials');

    await database.removeHttpAuthCredentials(
      protectionSpace: URLProtectionSpace(host: 'only-host.invalid'),
    );

    final sent =
        (received.single! as List<Object?>).single!
            as pigeon.HttpAuthProtectionSpace;
    expect(sent.host, 'only-host.invalid');
    expect(sent.protocol, isNull);
    expect(sent.realm, isNull);
    expect(sent.port, isNull);
  });

  test('native errors surface as PlatformException', () async {
    _mock('clearAllAuthCredentials', reply: ['error', 'boom', null]);

    await expectLater(
      database.clearAllAuthCredentials(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
