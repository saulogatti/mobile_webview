import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/find_interaction/find_interaction_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _id = 'find-fixture';
const _target =
    'com.pichillilorenzo/flutter_inappwebview_find_interaction_$_id';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('find commands send their arguments to the WebView target', () async {
    final mock = AndroidPigeonMock()
      ..onCommands(['findAll', 'findNext', 'clearMatches', 'setSearchText'])
      ..onCommand('getSearchText', (_, _) => 'needle');
    final controller = AndroidFindInteractionController(
      AndroidFindInteractionControllerCreationParams(),
    )..init(_id);
    addTearDown(controller.dispose);

    await controller.findAll(find: 'needle');
    await controller.findNext(forward: false);
    await controller.clearMatches();
    await controller.setSearchText('needle');

    expect(await controller.getSearchText(), 'needle');
    expect(mock.calls.every((c) => c.target == _target), isTrue);
    expect(mock.single('findAll').arguments, {'find': 'needle'});
    expect(mock.single('findNext').arguments, {'forward': false});
    expect(mock.single('clearMatches').arguments, isEmpty);
    expect(mock.single('setSearchText').arguments, {'searchText': 'needle'});
  });

  test('onFindResultReceived event reaches the callback', () async {
    final mock = AndroidPigeonMock();
    final results = <(int, int, bool)>[];
    final controller = AndroidFindInteractionController(
      AndroidFindInteractionControllerCreationParams(
        onFindResultReceived: (_, active, total, done) =>
            results.add((active, total, done)),
      ),
    )..init(_id);
    addTearDown(controller.dispose);

    final reply = await mock.sendEvent('onFindResultReceived', _target, {
      'activeMatchOrdinal': 1,
      'numberOfMatches': 4,
      'isDoneCounting': true,
    });

    expect(reply, [null]);
    expect(results, [(1, 4, true)]);
  });

  test('after dispose the controller stops answering events', () async {
    final mock = AndroidPigeonMock();
    final controller = AndroidFindInteractionController(
      AndroidFindInteractionControllerCreationParams(),
    )..init(_id);

    controller.dispose();

    final reply = await mock.sendEvent('onFindResultReceived', _target, {
      'activeMatchOrdinal': 0,
      'numberOfMatches': 0,
      'isDoneCounting': true,
    });
    expect(reply, isNot([null]));
  });
}
