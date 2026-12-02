import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/chrome_safari_browser_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix = 'dev.flutter.pigeon.flutter_inappwebview_android';
const _managerPrefix = '$_prefix.ChromeSafariBrowserManagerHostApi';
const _hostPrefix = '$_prefix.ChromeSafariBrowserHostApi';
const _eventPrefix = '$_prefix.ChromeSafariBrowserFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// One typed command received by the fake Android side.
typedef _Call = ({String method, List<Object?> arguments});

void _mock(
  String channelName,
  String method,
  List<_Call> calls,
  Object? Function()? reply,
) {
  final channel = BasicMessageChannel<Object?>(
    channelName,
    pigeon.ChromeSafariBrowserHostApi.pigeonChannelCodec,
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

/// Fakes `ChromeSafariBrowserManagerHostApi.<method>` (singleton, no suffix).
/// Throwing a [PlatformException] from [reply] sends a Pigeon error.
void _mockManager(
  String method,
  List<_Call> calls, {
  Object? Function()? reply,
}) => _mock('$_managerPrefix.$method', method, calls, reply);

/// Fakes `ChromeSafariBrowserHostApi.<method>.<id>`.
void _mockBrowser(
  String id,
  String method,
  List<_Call> calls, {
  Object? Function()? reply,
}) => _mock('$_hostPrefix.$method.$id', method, calls, reply);

/// Sends `ChromeSafariBrowserFlutterApi.<method>.<id>` as Java would and
/// returns the decoded reply (`[]` for a successful void reply), or null when
/// nobody handled it.
Future<Object?> _sendEvent(
  String id,
  String method, [
  List<Object?> arguments = const <Object?>[],
]) async {
  const codec = pigeon.ChromeSafariBrowserFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.$method.$id',
    codec.encodeMessage(arguments),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

class _Events extends PlatformChromeSafariBrowserEvents {
  final log = <String>[];

  @override
  void onServiceConnected() => log.add('onServiceConnected');

  @override
  void onOpened() => log.add('onOpened');

  @override
  void onCompletedInitialLoad(bool? didLoadSuccessfully) =>
      log.add('onCompletedInitialLoad:$didLoadSuccessfully');

  @override
  void onNavigationEvent(CustomTabsNavigationEventType? navigationEvent) =>
      log.add('onNavigationEvent:${navigationEvent?.toNativeValue()}');

  @override
  void onRelationshipValidationResult(
    CustomTabsRelationType? relation,
    WebUri? requestedOrigin,
    bool result,
  ) => log.add(
    'onRelationshipValidationResult:${relation?.toNativeValue()}:'
    '$requestedOrigin:$result',
  );

  @override
  void onMessageChannelReady() => log.add('onMessageChannelReady');

  @override
  void onPostMessage(String message) => log.add('onPostMessage:$message');

  @override
  void onVerticalScrollEvent(bool isDirectionUp) =>
      log.add('onVerticalScrollEvent:$isDirectionUp');

  @override
  void onGreatestScrollPercentageIncreased(int scrollPercentage) =>
      log.add('onGreatestScrollPercentageIncreased:$scrollPercentage');

  @override
  void onSessionEnded(bool didUserInteract) =>
      log.add('onSessionEnded:$didUserInteract');

  @override
  void onClosed() => log.add('onClosed');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidChromeSafariBrowser newBrowser({_Events? events}) {
    final browser = AndroidChromeSafariBrowser(
      AndroidChromeSafariBrowserCreationParams(),
    );
    browser.eventHandler = events;
    // A closed browser is already disposed; dispose is idempotent anyway.
    addTearDown(browser.dispose);
    return browser;
  }

  /// Opens [browser] against a fake manager so the instance is "opened".
  Future<void> open(AndroidChromeSafariBrowser browser) async {
    _mockManager('open', [], reply: () => true);
    await browser.open(url: WebUri('https://example.com'));
  }

  test('open sends the browser id and the typed parameters', () async {
    final calls = <_Call>[];
    _mockManager('open', calls, reply: () => true);
    final browser = newBrowser();
    browser.setActionButton(
      ChromeSafariBrowserActionButton(
        id: 7,
        icon: Uint8List.fromList([1, 2]),
        description: 'share',
      ),
    );
    browser.addMenuItem(ChromeSafariBrowserMenuItem(id: 3, label: 'menu'));

    await browser.open(
      url: WebUri('https://example.com/a'),
      headers: {'x-a': 'b'},
      otherLikelyURLs: [WebUri('https://example.com/b')],
      referrer: WebUri('https://ref.example'),
      settings: ChromeSafariBrowserSettings(showTitle: false),
    );

    expect(browser.isOpened(), isTrue);
    final args = calls.single.arguments;
    expect(args[0], browser.id);
    expect(args[1], 'https://example.com/a');
    expect(args[2], {'x-a': 'b'});
    expect(args[3], ['https://example.com/b']);
    expect(args[4], 'https://ref.example');
    expect((args[5]! as Map)['showTitle'], isFalse);
    final actionButton = args[6]! as pigeon.AndroidChromeActionButton;
    expect(actionButton.id, 7);
    expect(actionButton.icon, Uint8List.fromList([1, 2]));
    expect(actionButton.description, 'share');
    expect(actionButton.shouldTint, isFalse);
    expect(args[7], isNull);
    final menuItems = args[8]! as List<Object?>;
    final menuItem = menuItems.single! as pigeon.AndroidChromeMenuItem;
    expect(menuItem.id, 3);
    expect(menuItem.label, 'menu');
  });

  test('open sends the typed secondary toolbar', () async {
    final calls = <_Call>[];
    _mockManager('open', calls, reply: () => true);
    final browser = newBrowser();
    browser.setSecondaryToolbar(
      ChromeSafariBrowserSecondaryToolbar(
        layout: AndroidResource(
          name: 'toolbar',
          defType: 'layout',
          defPackage: 'com.example',
        ),
        clickableIDs: [
          ChromeSafariBrowserSecondaryToolbarClickableID(
            id: AndroidResource(name: 'button', defType: 'id'),
          ),
        ],
      ),
    );

    await browser.open(url: WebUri('https://example.com'));

    final toolbar =
        calls.single.arguments[7]! as pigeon.AndroidChromeSecondaryToolbar;
    expect(toolbar.layout.name, 'toolbar');
    expect(toolbar.layout.defType, 'layout');
    expect(toolbar.layout.defPackage, 'com.example');
    expect(toolbar.clickableIDs.single.name, 'button');
    expect(toolbar.clickableIDs.single.defType, 'id');
    expect(toolbar.clickableIDs.single.defPackage, isNull);
    expect(calls.single.arguments[6], isNull);
  });

  test('open fails with the native error code when unavailable', () async {
    _mockManager(
      'open',
      [],
      reply: () => throw PlatformException(
        code: 'ChromeBrowserManager',
        message: 'ChromeCustomTabs is not available!',
      ),
    );
    final browser = newBrowser();

    await expectLater(
      browser.open(url: WebUri('https://example.com')),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'ChromeBrowserManager')
            .having(
              (e) => e.message,
              'message',
              'ChromeCustomTabs is not available!',
            ),
      ),
    );
  });

  test('the event handler exists before open reaches Java', () async {
    final events = _Events();
    final browser = newBrowser(events: events);
    late Future<Object?> early;
    _mockManager(
      'open',
      [],
      reply: () {
        early = _sendEvent(browser.id, 'onServiceConnected');
        return true;
      },
    );

    await browser.open(url: WebUri('https://example.com'));

    expect(await early, isEmpty);
    expect(events.log, ['onServiceConnected']);
  });

  test('static commands parse the native values', () async {
    final calls = <_Call>[];
    _mockManager('isAvailable', calls, reply: () => true);
    _mockManager('getMaxToolbarItems', calls, reply: () => 5);
    String? package = 'com.android.chrome';
    _mockManager('getPackageName', calls, reply: () => package);
    final browser = AndroidChromeSafariBrowser.static();

    expect(await browser.isAvailable(), isTrue);
    expect(await browser.getMaxToolbarItems(), 5);
    expect(
      await browser.getPackageName(packages: ['a', 'b'], ignoreDefault: true),
      'com.android.chrome',
    );
    expect(calls.last.arguments, [
      ['a', 'b'],
      true,
    ]);
    package = null;
    expect(await browser.getPackageName(), isNull);
    expect(calls.last.arguments, [null, false]);
  });

  test('instance commands carry the typed arguments', () async {
    final browser = newBrowser();
    await open(browser);
    final calls = <_Call>[];
    for (final (method, value) in <(String, Object?)>[
      ('launchUrl', true),
      ('mayLaunchUrl', true),
      ('updateActionButton', true),
      ('updateSecondaryToolbar', true),
      ('validateRelationship', true),
      ('requestPostMessageChannel', true),
      ('postMessage', 0),
      ('isEngagementSignalsApiAvailable', true),
      ('close', true),
    ]) {
      _mockBrowser(browser.id, method, calls, reply: () => value);
    }
    browser.setActionButton(
      ChromeSafariBrowserActionButton(
        id: 1,
        icon: Uint8List.fromList([9]),
        description: 'old',
      ),
    );

    await browser.launchUrl(
      url: WebUri('https://example.com/l'),
      headers: {'h': 'v'},
      otherLikelyURLs: [WebUri('https://example.com/o')],
      referrer: WebUri('https://ref.example'),
    );
    expect(
      await browser.mayLaunchUrl(
        url: WebUri('https://example.com/m'),
        otherLikelyURLs: [WebUri('https://example.com/o')],
      ),
      isTrue,
    );
    await browser.updateActionButton(
      icon: Uint8List.fromList([4, 5]),
      description: 'new',
    );
    await browser.updateSecondaryToolbar(
      ChromeSafariBrowserSecondaryToolbar(
        layout: AndroidResource(name: 'layout', defType: 'layout'),
        clickableIDs: [],
      ),
    );
    expect(
      await browser.validateRelationship(
        relation: CustomTabsRelationType.HANDLE_ALL_URLS,
        origin: WebUri('https://origin.example'),
      ),
      isTrue,
    );
    expect(
      await browser.requestPostMessageChannel(
        sourceOrigin: WebUri('https://source.example'),
        targetOrigin: WebUri('https://target.example'),
      ),
      isTrue,
    );
    expect(
      await browser.requestPostMessageChannel(
        sourceOrigin: WebUri('https://source.example'),
      ),
      isTrue,
    );
    expect(
      await browser.postMessage('hi'),
      CustomTabsPostMessageResultType.SUCCESS,
    );
    expect(await browser.isEngagementSignalsApiAvailable(), isTrue);
    await browser.close();

    Map<String, List<Object?>> byMethod = {
      for (final call in calls) call.method: call.arguments,
    };
    expect(byMethod['launchUrl'], [
      'https://example.com/l',
      {'h': 'v'},
      'https://ref.example',
      ['https://example.com/o'],
    ]);
    expect(byMethod['mayLaunchUrl'], [
      'https://example.com/m',
      ['https://example.com/o'],
    ]);
    expect(byMethod['updateActionButton'], [
      Uint8List.fromList([4, 5]),
      'new',
    ]);
    final toolbar =
        byMethod['updateSecondaryToolbar']!.single!
            as pigeon.AndroidChromeSecondaryToolbar;
    expect(toolbar.layout.name, 'layout');
    expect(toolbar.layout.defType, 'layout');
    expect(toolbar.clickableIDs, isEmpty);
    expect(byMethod['validateRelationship'], [2, 'https://origin.example']);
    expect(
      calls
          .where((call) => call.method == 'requestPostMessageChannel')
          .map((call) => call.arguments),
      [
        ['https://source.example', 'https://target.example'],
        ['https://source.example', null],
      ],
    );
    expect(byMethod['postMessage'], ['hi']);
    expect(byMethod['close'], isEmpty);
  });

  test('postMessage maps the native result code', () async {
    final browser = newBrowser();
    await open(browser);
    Object? native = -2;
    _mockBrowser(browser.id, 'postMessage', [], reply: () => native);

    expect(
      await browser.postMessage('m'),
      CustomTabsPostMessageResultType.FAILURE_REMOTE_ERROR,
    );
    native = 99;
    expect(
      await browser.postMessage('m'),
      CustomTabsPostMessageResultType.FAILURE_MESSAGING_ERROR,
    );
  });

  test('instance commands are no-ops with defaults before open', () async {
    final browser = newBrowser();

    await browser.launchUrl(url: WebUri('https://example.com'));
    await browser.close();
    expect(await browser.mayLaunchUrl(), isFalse);
    expect(
      await browser.validateRelationship(
        relation: CustomTabsRelationType.USE_AS_ORIGIN,
        origin: WebUri('https://origin.example'),
      ),
      isFalse,
    );
    expect(
      await browser.requestPostMessageChannel(
        sourceOrigin: WebUri('https://source.example'),
      ),
      isFalse,
    );
    expect(
      await browser.postMessage('m'),
      CustomTabsPostMessageResultType.FAILURE_MESSAGING_ERROR,
    );
    expect(await browser.isEngagementSignalsApiAvailable(), isFalse);
  });

  test('a native error becomes a PlatformException', () async {
    final browser = newBrowser();
    await open(browser);
    _mockBrowser(
      browser.id,
      'launchUrl',
      [],
      reply: () => throw PlatformException(
        code: 'error',
        message: 'boom',
        details: 'stack',
      ),
    );

    await expectLater(
      browser.launchUrl(url: WebUri('https://example.com')),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });

  test('events reach the event handler with a void reply', () async {
    final events = _Events();
    final browser = newBrowser(events: events);
    await open(browser);

    expect(await _sendEvent(browser.id, 'onServiceConnected'), isEmpty);
    expect(await _sendEvent(browser.id, 'onOpened'), isEmpty);
    expect(await _sendEvent(browser.id, 'onCompletedInitialLoad'), isEmpty);
    expect(await _sendEvent(browser.id, 'onNavigationEvent', [5]), isEmpty);
    expect(
      await _sendEvent(browser.id, 'onRelationshipValidationResult', [
        1,
        'https://origin.example',
        true,
      ]),
      isEmpty,
    );
    expect(await _sendEvent(browser.id, 'onMessageChannelReady'), isEmpty);
    expect(await _sendEvent(browser.id, 'onPostMessage', ['hello']), isEmpty);
    expect(
      await _sendEvent(browser.id, 'onVerticalScrollEvent', [true]),
      isEmpty,
    );
    expect(
      await _sendEvent(browser.id, 'onGreatestScrollPercentageIncreased', [40]),
      isEmpty,
    );
    expect(await _sendEvent(browser.id, 'onSessionEnded', [false]), isEmpty);

    expect(events.log, [
      'onServiceConnected',
      'onOpened',
      'onCompletedInitialLoad:null',
      'onNavigationEvent:5',
      'onRelationshipValidationResult:1:https://origin.example:true',
      'onMessageChannelReady',
      'onPostMessage:hello',
      'onVerticalScrollEvent:true',
      'onGreatestScrollPercentageIncreased:40',
      'onSessionEnded:false',
    ]);
  });

  test('onItemActionPerform runs the action button or the menu item', () async {
    final browser = newBrowser();
    final clicks = <String>[];
    browser.setActionButton(
      ChromeSafariBrowserActionButton(
        id: 1,
        icon: Uint8List(0),
        description: 'd',
        // ignore: deprecated_member_use
        action: (url, title) => clicks.add('action:$url:$title'),
        onClick: (url, title) => clicks.add('button:$url:$title'),
      ),
    );
    browser.addMenuItem(
      ChromeSafariBrowserMenuItem(
        id: 2,
        label: 'm',
        onClick: (url, title) => clicks.add('menu:$url:$title'),
      ),
    );
    await open(browser);

    await _sendEvent(browser.id, 'onItemActionPerform', [
      1,
      'https://a.b',
      'T',
    ]);
    await _sendEvent(browser.id, 'onItemActionPerform', [
      2,
      'https://c.d',
      'U',
    ]);
    await _sendEvent(browser.id, 'onItemActionPerform', [
      3,
      'https://e.f',
      'V',
    ]);

    expect(clicks, [
      'action:https://a.b:T',
      'button:https://a.b:T',
      'menu:https://c.d:U',
    ]);
  });

  test('onSecondaryItemActionPerform matches the clickable resource', () async {
    final browser = newBrowser();
    final clicks = <WebUri?>[];
    browser.setSecondaryToolbar(
      ChromeSafariBrowserSecondaryToolbar(
        layout: AndroidResource(name: 'layout', defType: 'layout'),
        clickableIDs: [
          ChromeSafariBrowserSecondaryToolbarClickableID(
            id: AndroidResource(
              name: 'button',
              defType: 'id',
              defPackage: 'com.example',
            ),
            onClick: clicks.add,
          ),
        ],
      ),
    );
    await open(browser);

    await _sendEvent(browser.id, 'onSecondaryItemActionPerform', [
      'com.example:id/button',
      'https://a.b',
    ]);
    await _sendEvent(browser.id, 'onSecondaryItemActionPerform', [
      'com.example:id/other',
      'https://c.d',
    ]);
    await _sendEvent(browser.id, 'onSecondaryItemActionPerform', [
      'com.example:id/button',
      null,
    ]);

    expect(clicks, [WebUri('https://a.b'), null]);
  });

  test('onClosed disposes the browser before calling the handler', () async {
    final events = _Events();
    final browser = newBrowser(events: events);
    await open(browser);
    final calls = <_Call>[];
    _mockBrowser(browser.id, 'close', calls, reply: () => true);

    expect(await _sendEvent(browser.id, 'onClosed'), isEmpty);

    expect(events.log, ['onClosed']);
    expect(browser.isOpened(), isFalse);
    expect(browser.eventHandler, isNull);

    // Disposed: commands are no-ops and later events have no handler.
    await browser.close();
    expect(calls, isEmpty);
    expect(await _sendEvent(browser.id, 'onOpened'), isNull);
    expect(events.log, ['onClosed']);
  });

  test('a closed browser can be opened again', () async {
    final events = _Events();
    final browser = newBrowser(events: events);
    await open(browser);
    await _sendEvent(browser.id, 'onClosed');

    browser.eventHandler = events;
    await open(browser);
    await _sendEvent(browser.id, 'onOpened');

    expect(events.log, ['onClosed', 'onOpened']);
  });
}
