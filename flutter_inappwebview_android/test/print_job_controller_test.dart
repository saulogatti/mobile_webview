import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _id = 'print-fixture';
const _target =
    'com.pichillilorenzo/flutter_inappwebview_printjobcontroller_$_id';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidPrintJobController newController() => AndroidPrintJobController(
    AndroidPrintJobControllerCreationParams(id: _id),
  );

  test('cancel, restart and getInfo use the print job target', () async {
    final mock = AndroidPigeonMock()
      ..onCommands(['cancel', 'restart', 'dispose'])
      ..onCommand(
        'getInfo',
        (_, _) => {
          'state': 5,
          'copies': 2,
          'numberOfPages': 3,
          'creationTime': 1700000000000,
          'label': 'fixture',
        },
      );
    final controller = newController();

    await controller.cancel();
    await controller.restart();
    final info = await controller.getInfo();
    await controller.dispose();

    expect(mock.calls.map((c) => c.method), [
      'cancel',
      'restart',
      'getInfo',
      'dispose',
    ]);
    expect(mock.calls.every((c) => c.target == _target), isTrue);
    expect(info?.state, PrintJobState.COMPLETED);
    expect(info?.copies, 2);
    expect(info?.numberOfPages, 3);
    expect(info?.label, 'fixture');
  });

  test('getInfo is null when Android answers null', () async {
    AndroidPigeonMock()
      ..onCommand('getInfo')
      ..onCommand('dispose');
    final controller = newController();
    addTearDown(controller.dispose);

    expect(await controller.getInfo(), isNull);
  });

  test('onComplete event reaches the callback', () async {
    final mock = AndroidPigeonMock()..onCommand('dispose');
    final controller = newController();
    addTearDown(controller.dispose);
    final completions = <(bool, String?)>[];
    controller.onComplete = (completed, error) async {
      completions.add((completed, error));
    };

    final reply = await mock.sendEvent('onComplete', _target, {
      'completed': false,
      'error': 'cancelled',
    });

    expect(reply, [null]);
    expect(completions, [(false, 'cancelled')]);
  });
}
