import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/in_app_browser_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix = 'dev.flutter.pigeon.flutter_inappwebview_android';
const _managerPrefix = '$_prefix.InAppBrowserManagerHostApi';
const _hostPrefix = '$_prefix.InAppBrowserHostApi';
const _eventPrefix = '$_prefix.InAppBrowserFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// One typed command received by the fake Android side.
typedef _Call = ({String method, List<Object?> arguments});

/// Fakes `InAppBrowserManagerHostApi.<method>` (singleton, no suffix).
/// Throwing a [PlatformException] from [reply] sends a Pigeon error.
void _mockManager(
  String method,
  List<_Call> calls, {
  Object? Function()? reply,
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_managerPrefix.$method',
    pigeon.InAppBrowserManagerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((
      method: method,
      arguments: (message as List<Object?>?) ?? <Object?>[],
    ));
    try {
      return <Object?>[reply?.call()];
    } on PlatformException catch (error) {
      return <Object?>[error.code, error.message, error.details];
    }
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Fakes `InAppBrowserHostApi.<method>.<id>`.
void _mockBrowser(
  String id,
  String method,
  List<_Call> calls, {
  Object? Function()? reply,
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$id',
    pigeon.InAppBrowserHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((
      method: method,
      arguments: (message as List<Object?>?) ?? <Object?>[],
    ));
    try {
      return <Object?>[reply?.call()];
    } on PlatformException catch (error) {
      return <Object?>[error.code, error.message, error.details];
    }
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `InAppBrowserFlutterApi.<method>.<id>` as Java would and returns the
/// decoded reply (`[]` for a successful void reply), or null when nobody
/// handled it.
Future<Object?> _sendEvent(
  String id,
  String method, [
  List<Object?> arguments = const <Object?>[],
]) async {
  const codec = pigeon.InAppBrowserFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.$method.$id',
    codec.encodeMessage(arguments),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

class _Events extends PlatformInAppBrowserEvents {
  final log = <String>[];

  @override
  void onBrowserCreated() => log.add('onBrowserCreated');

  @override
  void onExit() => log.add('onExit');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidInAppBrowser newBrowser({_Events? events}) {
    final browser = AndroidInAppBrowser(AndroidInAppBrowserCreationParams());
    browser.eventHandler = events;
    // An exited browser is already disposed, and one never opened has nothing
    // to release.
    addTearDown(() {
      if (browser.isOpened()) browser.dispose();
    });
    return browser;
  }

  /// Opens [browser] against a fake manager so the instance is "opened".
  Future<void> open(AndroidInAppBrowser browser) async {
    _mockManager('open', []);
    await browser.openUrlRequest(
      urlRequest: URLRequest(url: WebUri('https://example.com')),
    );
  }

  test('openUrlRequest sends the browser id and the parameters', () async {
    final calls = <_Call>[];
    _mockManager('open', calls);
    final browser = newBrowser();
    browser.addMenuItem(InAppBrowserMenuItem(id: 7, title: 'Seven'));

    await browser.openUrlRequest(
      urlRequest: URLRequest(url: WebUri('https://example.com')),
    );

    expect(browser.isOpened(), isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.arguments[0], browser.id);
    final params = calls.single.arguments[1]! as Map<Object?, Object?>;
    expect(
      params.keys.toSet(),
      containsAll(<String>{
        'urlRequest',
        'settings',
        'contextMenu',
        'windowId',
        'initialUserScripts',
        'pullToRefreshSettings',
        'menuItems',
      }),
    );
    expect(params.containsKey('id'), isFalse);
    expect(
      (params['urlRequest']! as Map<Object?, Object?>)['url'],
      'https://example.com',
    );
    expect(params['initialUserScripts'], isEmpty);
    expect(
      (params['pullToRefreshSettings']! as Map<Object?, Object?>)['enabled'],
      isFalse,
    );
    expect((params['menuItems']! as List<Object?>).single, isA<Map>());
  });

  test('openFile and openData send their own keys', () async {
    final calls = <_Call>[];
    _mockManager('open', calls);

    await newBrowser().openFile(assetFilePath: 'assets/index.html');
    await newBrowser().openData(data: '<p>x</p>');

    final file = calls[0].arguments[1]! as Map<Object?, Object?>;
    expect(file['assetFilePath'], 'assets/index.html');
    final data = calls[1].arguments[1]! as Map<Object?, Object?>;
    expect(data['data'], '<p>x</p>');
    expect(data['mimeType'], 'text/html');
    expect(data['encoding'], 'utf8');
    expect(data['baseUrl'], 'about:blank');
    expect(data['historyUrl'], 'about:blank');
  });

  test('onBrowserCreated is handled while open is still running', () async {
    final events = _Events();
    final browser = newBrowser(events: events);
    Object? reply;
    _mockManager(
      'open',
      [],
      reply: () {
        // Java sends it from onCreate, possibly before `open` returns.
        _sendEvent(browser.id, 'onBrowserCreated').then((r) => reply = r);
        return null;
      },
    );

    await browser.openUrlRequest(
      urlRequest: URLRequest(url: WebUri('https://example.com')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(events.log, ['onBrowserCreated']);
    expect(reply, isEmpty);
  });

  test('openWithSystemBrowser sends the url', () async {
    final calls = <_Call>[];
    _mockManager('openWithSystemBrowser', calls);

    await newBrowser().openWithSystemBrowser(url: WebUri('https://a.b/c'));

    expect(calls.single.arguments, ['https://a.b/c']);
  });

  test('show, hide and close use the per-browser channels', () async {
    final browser = newBrowser();
    await open(browser);
    final calls = <_Call>[];
    _mockBrowser(browser.id, 'show', calls);
    _mockBrowser(browser.id, 'hide', calls);
    _mockBrowser(browser.id, 'close', calls);

    await browser.show();
    await browser.hide();
    await browser.close();

    expect(calls.map((call) => call.method), ['show', 'hide', 'close']);
  });

  test('isHidden returns the native value', () async {
    final browser = newBrowser();
    await open(browser);
    _mockBrowser(browser.id, 'isHidden', [], reply: () => true);

    expect(await browser.isHidden(), isTrue);
  });

  test('setSettings sends the settings map', () async {
    final browser = newBrowser();
    await open(browser);
    final calls = <_Call>[];
    _mockBrowser(browser.id, 'setSettings', calls);

    await browser.setSettings(
      settings: InAppBrowserClassSettings(
        browserSettings: InAppBrowserSettings(hideUrlBar: true),
      ),
    );

    final settings = calls.single.arguments.single! as Map<Object?, Object?>;
    expect(settings['hideUrlBar'], isTrue);
  });

  test('getSettings parses the native map and defaults to null', () async {
    final browser = newBrowser();
    await open(browser);
    Object? native = <String?, Object?>{'hideUrlBar': true};
    _mockBrowser(browser.id, 'getSettings', [], reply: () => native);

    final settings = await browser.getSettings();
    expect(settings, isNotNull);
    expect(settings!.browserSettings.hideUrlBar, isTrue);

    native = null;
    expect(await browser.getSettings(), isNull);
  });

  test('a native error becomes a PlatformException', () async {
    final browser = newBrowser();
    await open(browser);
    _mockBrowser(
      browser.id,
      'show',
      [],
      reply: () => throw PlatformException(code: 'error', message: 'no show'),
    );

    await expectLater(
      browser.show(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'no show'),
      ),
    );

    _mockManager(
      'openWithSystemBrowser',
      [],
      reply: () => throw PlatformException(
        code: 'InAppBrowserManager',
        message: 'x cannot be opened!',
      ),
    );
    await expectLater(
      newBrowser().openWithSystemBrowser(url: WebUri('x://y')),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'InAppBrowserManager',
        ),
      ),
    );
  });

  test('onMenuItemClicked runs the menu item callback', () async {
    final browser = newBrowser();
    var clicked = 0;
    browser.addMenuItems([
      InAppBrowserMenuItem(id: 3, title: 'Three', onClick: () => clicked++),
      InAppBrowserMenuItem(id: 4, title: 'Four'),
    ]);
    await open(browser);

    final reply = await _sendEvent(browser.id, 'onMenuItemClicked', [3]);
    await _sendEvent(browser.id, 'onMenuItemClicked', [4]);
    await _sendEvent(browser.id, 'onMenuItemClicked', [99]);

    expect(reply, isEmpty);
    expect(clicked, 1);
  });

  test(
    'onExit closes the browser, notifies once and ignores later events',
    () async {
      final events = _Events();
      final browser = newBrowser(events: events);
      await open(browser);

      final reply = await _sendEvent(browser.id, 'onExit');
      final late = await _sendEvent(browser.id, 'onExit');

      expect(reply, isEmpty);
      expect(late, isNull);
      expect(events.log, ['onExit']);
      expect(browser.isOpened(), isFalse);
    },
  );
}
