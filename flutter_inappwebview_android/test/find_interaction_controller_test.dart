import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/find_interaction/find_interaction_controller.dart';
import 'package:flutter_inappwebview_android/src/pigeon/find_interaction_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'find-fixture';
const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.FindInteractionHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.FindInteractionFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `FindInteractionHostApi.<method>.<id>` and records its arguments.
void _mock(
  String method,
  List<(String, List<Object?>)> calls, {
  List<Object?> reply = const <Object?>[null],
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$_id',
    pigeon.FindInteractionHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((method, (message as List<Object?>?) ?? <Object?>[]));
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `FindInteractionFlutterApi.onFindResultReceived` as Java would.
Future<Object?> _sendOnFindResultReceived(
  int active,
  int total,
  bool done,
) async {
  const codec = pigeon.FindInteractionFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onFindResultReceived.$_id',
    codec.encodeMessage(<Object?>[active, total, done]),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidFindInteractionController newController({
    void Function(PlatformFindInteractionController, int, int, bool)?
    onFindResultReceived,
  }) => AndroidFindInteractionController(
    AndroidFindInteractionControllerCreationParams(
      onFindResultReceived: onFindResultReceived,
    ),
  )..init(_id);

  test('find commands send their arguments to the WebView id', () async {
    final calls = <(String, List<Object?>)>[];
    for (final method in [
      'findAll',
      'findNext',
      'clearMatches',
      'setSearchText',
    ]) {
      _mock(method, calls);
    }
    _mock('getSearchText', calls, reply: ['needle']);
    final controller = newController();
    addTearDown(controller.dispose);

    await controller.findAll(find: 'needle');
    await controller.findAll();
    await controller.findNext(forward: false);
    await controller.findNext();
    await controller.clearMatches();
    await controller.setSearchText('needle');

    expect(await controller.getSearchText(), 'needle');
    expect(calls.map((c) => c.$1), [
      'findAll',
      'findAll',
      'findNext',
      'findNext',
      'clearMatches',
      'setSearchText',
      'getSearchText',
    ]);
    expect(calls[0].$2, ['needle']);
    expect(calls[1].$2, [null]);
    expect(calls[2].$2, [false]);
    expect(calls[3].$2, [true]);
    expect(calls[4].$2, isEmpty);
    expect(calls[5].$2, ['needle']);
  });

  test('getSearchText is null when nothing was set', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('getSearchText', calls);
    final controller = newController();
    addTearDown(controller.dispose);

    expect(await controller.getSearchText(), isNull);
  });

  test('getActiveFindSession parses the session', () async {
    final calls = <(String, List<Object?>)>[];
    _mock(
      'getActiveFindSession',
      calls,
      reply: [
        pigeon.AndroidFindSession(
          resultCount: 4,
          highlightedResultIndex: 1,
          searchResultDisplayStyle: 2,
        ),
      ],
    );
    final controller = newController();
    addTearDown(controller.dispose);

    final session = await controller.getActiveFindSession();

    expect(session?.resultCount, 4);
    expect(session?.highlightedResultIndex, 1);
    expect(session?.searchResultDisplayStyle, SearchResultDisplayStyle.NONE);
  });

  test('getActiveFindSession is null when Android answers null', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('getActiveFindSession', calls);
    final controller = newController();
    addTearDown(controller.dispose);

    expect(await controller.getActiveFindSession(), isNull);
  });

  test('a native error becomes a PlatformException', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('clearMatches', calls, reply: ['error', 'boom', null]);
    final controller = newController();
    addTearDown(controller.dispose);

    await expectLater(
      controller.clearMatches(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });

  test('before init the commands do nothing', () async {
    final controller = AndroidFindInteractionController(
      AndroidFindInteractionControllerCreationParams(),
    );

    await controller.findAll(find: 'x');
    expect(await controller.getSearchText(), isNull);
    expect(await controller.getActiveFindSession(), isNull);
  });

  test('onFindResultReceived event reaches the callback', () async {
    final results = <(int, int, bool)>[];
    final controller = newController(
      onFindResultReceived: (_, active, total, done) =>
          results.add((active, total, done)),
    );
    addTearDown(controller.dispose);

    final reply = await _sendOnFindResultReceived(1, 4, true);

    expect(reply, isEmpty);
    expect(results, [(1, 4, true)]);
  });

  test('after dispose the controller stops answering events', () async {
    final results = <(int, int, bool)>[];
    final controller = newController(
      onFindResultReceived: (_, active, total, done) =>
          results.add((active, total, done)),
    );

    controller.dispose();

    final reply = await _sendOnFindResultReceived(0, 0, true);
    expect(reply, isNull);
    expect(results, isEmpty);
  });

  test('a keep-alive dispose keeps delivering events', () async {
    final results = <(int, int, bool)>[];
    final controller = newController(
      onFindResultReceived: (_, active, total, done) =>
          results.add((active, total, done)),
    );
    addTearDown(
      () => pigeon.FindInteractionFlutterApi.setUp(
        null,
        messageChannelSuffix: _id,
      ),
    );

    controller.dispose(isKeepAlive: true);

    expect(await _sendOnFindResultReceived(2, 3, false), isEmpty);
    expect(results, [(2, 3, false)]);
  });
}
