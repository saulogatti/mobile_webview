import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _target = 'com.pichillilorenzo/flutter_inappwebview_credential_database';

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
  const spaceArgs = {
    'host': 'auth-fixture.invalid',
    'protocol': 'https',
    'realm': 'fixture-realm',
    'port': 443,
  };

  setUp(() => database = AndroidHttpAuthCredentialDatabase.instance());

  test(
    'getAllAuthCredentials maps protection spaces and credentials',
    () async {
      final mock = AndroidPigeonMock()
        ..onCommand(
          'getAllAuthCredentials',
          (_, _) => [
            {
              'protectionSpace': {
                'host': 'auth-fixture.invalid',
                'protocol': 'https',
                'realm': 'fixture-realm',
                'port': 443,
              },
              'credentials': [
                {'username': 'user', 'password': 'secret'},
              ],
            },
          ],
        );

      final all = await database.getAllAuthCredentials();

      expect(mock.single('getAllAuthCredentials').target, _target);
      expect(all.single.protectionSpace?.host, 'auth-fixture.invalid');
      expect(all.single.credentials?.single.username, 'user');
    },
  );

  test('getHttpAuthCredentials sends the protection space', () async {
    final mock = AndroidPigeonMock()
      ..onCommand(
        'getHttpAuthCredentials',
        (_, _) => [
          {'username': 'user', 'password': 'secret'},
        ],
      );

    final result = await database.getHttpAuthCredentials(
      protectionSpace: space,
    );

    expect(mock.single('getHttpAuthCredentials').arguments, spaceArgs);
    expect(result.single.password, 'secret');
  });

  test('set, remove and clear send the expected arguments', () async {
    final mock = AndroidPigeonMock()
      ..onCommands([
        'setHttpAuthCredential',
        'removeHttpAuthCredential',
        'removeHttpAuthCredentials',
        'clearAllAuthCredentials',
      ]);

    await database.setHttpAuthCredential(
      protectionSpace: space,
      credential: credential,
    );
    await database.removeHttpAuthCredential(
      protectionSpace: space,
      credential: credential,
    );
    await database.removeHttpAuthCredentials(protectionSpace: space);
    await database.clearAllAuthCredentials();

    const withCredential = {
      ...spaceArgs,
      'username': 'user',
      'password': 'secret',
    };
    expect(mock.single('setHttpAuthCredential').arguments, withCredential);
    expect(mock.single('removeHttpAuthCredential').arguments, withCredential);
    expect(mock.single('removeHttpAuthCredentials').arguments, spaceArgs);
    expect(mock.single('clearAllAuthCredentials').arguments, isEmpty);
    expect(mock.calls.every((c) => c.target == _target), isTrue);
  });
}
