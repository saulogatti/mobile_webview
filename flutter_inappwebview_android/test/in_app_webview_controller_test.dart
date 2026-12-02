import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/in_app_webview_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_android/src/pigeon/in_app_browser_api.g.dart'
    as browser_pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.InAppWebViewHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// One typed command received by the fake Android side.
typedef _Call = ({String method, List<Object?> arguments});

/// Fakes `InAppWebViewHostApi.<method>.<suffix>`. [reply] is the value sent
/// back; throwing a [PlatformException] from it sends a Pigeon error.
void _mock(
  String suffix,
  String method,
  List<_Call> calls, {
  Object? Function()? reply,
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method.$suffix',
    pigeon.InAppWebViewHostApi.pigeonChannelCodec,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const id = 7;
  const suffix = 'flutter_inappwebview_$id';

  AndroidInAppWebViewController newController() {
    final controller = AndroidInAppWebViewController(
      const AndroidInAppWebViewControllerCreationParams(id: id),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  group('part C: view, scroll, zoom, input', () {
    test('scrollTo and scrollBy send x, y and animated', () async {
      final calls = <_Call>[];
      _mock(suffix, 'scrollTo', calls);
      _mock(suffix, 'scrollBy', calls);
      final controller = newController();

      await controller.scrollTo(x: 10, y: 20, animated: true);
      await controller.scrollBy(x: -5, y: 6);

      expect(calls[0].method, 'scrollTo');
      expect(calls[0].arguments, [10, 20, true]);
      expect(calls[1].method, 'scrollBy');
      expect(calls[1].arguments, [-5, 6, false]);
    });

    test('scroll and content getters return the native values', () async {
      _mock(suffix, 'getScrollX', [], reply: () => 11);
      _mock(suffix, 'getScrollY', [], reply: () => 22);
      _mock(suffix, 'getContentHeight', [], reply: () => 900);
      _mock(suffix, 'getContentWidth', [], reply: () => 450);
      _mock(suffix, 'canScrollVertically', [], reply: () => true);
      _mock(suffix, 'canScrollHorizontally', [], reply: () => false);
      final controller = newController();

      expect(await controller.getScrollX(), 11);
      expect(await controller.getScrollY(), 22);
      expect(await controller.getContentHeight(), 900);
      expect(await controller.getContentWidth(), 450);
      expect(await controller.canScrollVertically(), isTrue);
      expect(await controller.canScrollHorizontally(), isFalse);
    });

    test('a null scroll position stays null', () async {
      _mock(suffix, 'getScrollX', []);
      _mock(suffix, 'getScrollY', []);
      _mock(suffix, 'getZoomScale', []);
      final controller = newController();

      expect(await controller.getScrollX(), isNull);
      expect(await controller.getScrollY(), isNull);
      expect(await controller.getZoomScale(), isNull);
    });

    test('a zero content size falls back to JavaScript', () async {
      final calls = <_Call>[];
      _mock(suffix, 'getContentHeight', calls, reply: () => 0);
      _mock(suffix, 'getContentWidth', calls);
      _mock(suffix, 'evaluateJavascript', calls, reply: () => '321');
      final controller = newController();

      expect(await controller.getContentHeight(), 321);
      expect(await controller.getContentWidth(), 321);
      final sources = calls
          .where((call) => call.method == 'evaluateJavascript')
          .map((call) => call.arguments.first)
          .toList();
      expect(sources, [
        'document.documentElement.scrollHeight;',
        'document.documentElement.scrollWidth;',
      ]);
    });

    test('zoomBy sends only the factor; zoomIn and zoomOut default', () async {
      final calls = <_Call>[];
      _mock(suffix, 'zoomBy', calls);
      _mock(suffix, 'zoomIn', calls, reply: () => true);
      _mock(suffix, 'zoomOut', calls, reply: () => false);
      _mock(suffix, 'getZoomScale', calls, reply: () => 1.5);
      final controller = newController();

      await controller.zoomBy(zoomFactor: 2.5, animated: true);
      expect(await controller.zoomIn(), isTrue);
      expect(await controller.getZoomScale(), 1.5);

      expect(calls.first.method, 'zoomBy');
      expect(calls.first.arguments, [2.5]);
      expect(await controller.zoomOut(), isFalse);
    });

    test('pageUp and pageDown send their flag and return the result', () async {
      final calls = <_Call>[];
      _mock(suffix, 'pageUp', calls, reply: () => true);
      _mock(suffix, 'pageDown', calls, reply: () => false);
      final controller = newController();

      expect(await controller.pageUp(top: true), isTrue);
      expect(await controller.pageDown(bottom: false), isFalse);

      expect(calls[0].arguments, [true]);
      expect(calls[1].arguments, [false]);
    });

    test('pause, resume and timers send no values', () async {
      final calls = <_Call>[];
      const methods = [
        'pause',
        'resume',
        'pauseTimers',
        'resumeTimers',
        'clearFocus',
        'showInputMethod',
        'hideInputMethod',
      ];
      for (final method in methods) {
        _mock(suffix, method, calls);
      }
      final controller = newController();

      await controller.pause();
      await controller.resume();
      await controller.pauseTimers();
      await controller.resumeTimers();
      await controller.clearFocus();
      await controller.showInputMethod();
      await controller.hideInputMethod();

      expect(calls.map((call) => call.method), methods);
      expect(calls.every((call) => call.arguments.isEmpty), isTrue);
    });

    test('requestFocus sends the direction value and the rect map', () async {
      final calls = <_Call>[];
      _mock(suffix, 'requestFocus', calls, reply: () => true);
      final controller = newController();

      final result = await controller.requestFocus(
        direction: FocusDirection.DOWN,
        previouslyFocusedRect: InAppWebViewRect(
          x: 1,
          y: 2,
          width: 30,
          height: 40,
        ),
      );
      await controller.requestFocus();

      expect(result, isTrue);
      expect(calls[0].arguments[0], FocusDirection.DOWN.toNativeValue());
      final rect = calls[0].arguments[1]! as pigeon.AndroidRect;
      expect([rect.x, rect.y, rect.width, rect.height], [1.0, 2.0, 30.0, 40.0]);
      expect(calls[1].arguments, [null, null]);
    });

    test('isInFullscreen returns the native value', () async {
      _mock(suffix, 'isInFullscreen', [], reply: () => true);
      final controller = newController();

      expect(await controller.isInFullscreen(), isTrue);
    });

    test('startSafeBrowsing returns the native result', () async {
      _mock(suffix, 'startSafeBrowsing', [], reply: () => true);
      final controller = newController();

      expect(await controller.startSafeBrowsing(), isTrue);
    });
  });

  group('part C: screenshot, print, archive, settings', () {
    test(
      'takeScreenshot sends the configuration map and returns bytes',
      () async {
        final calls = <_Call>[];
        _mock(
          suffix,
          'takeScreenshot',
          calls,
          reply: () => Uint8List.fromList([9, 8, 7]),
        );
        final controller = newController();

        final bytes = await controller.takeScreenshot(
          screenshotConfiguration: ScreenshotConfiguration(
            compressFormat: CompressFormat.JPEG,
            quality: 60,
            snapshotWidth: 120,
          ),
        );
        await controller.takeScreenshot();

        expect(bytes, Uint8List.fromList([9, 8, 7]));
        final sent =
            calls[0].arguments.single! as pigeon.AndroidScreenshotConfiguration;
        expect(sent.compressFormat, 'JPEG');
        expect(sent.quality, 60);
        expect(sent.snapshotWidth, 120.0);
        expect(sent.rect, isNull);
        expect(sent.afterScreenUpdates, isTrue);
        expect(calls[1].arguments, [null]);
      },
    );

    test('takeScreenshot sends the rect of the configuration', () async {
      final calls = <_Call>[];
      _mock(suffix, 'takeScreenshot', calls);
      final controller = newController();

      await controller.takeScreenshot(
        screenshotConfiguration: ScreenshotConfiguration(
          rect: InAppWebViewRect(x: 1, y: 2, width: 30, height: 40),
          afterScreenUpdates: false,
        ),
      );

      final sent =
          calls.single.arguments.single!
              as pigeon.AndroidScreenshotConfiguration;
      expect(sent.compressFormat, 'PNG');
      expect(sent.quality, 100);
      expect(sent.snapshotWidth, isNull);
      expect(sent.afterScreenUpdates, isFalse);
      expect(
        [sent.rect?.x, sent.rect?.y, sent.rect?.width, sent.rect?.height],
        [1.0, 2.0, 30.0, 40.0],
      );
    });

    test('takeScreenshot returns null when native returns null', () async {
      _mock(suffix, 'takeScreenshot', []);
      final controller = newController();

      expect(await controller.takeScreenshot(), isNull);
    });

    test('printCurrentPage returns a controller for the job id', () async {
      final calls = <_Call>[];
      _mock(suffix, 'printCurrentPage', calls, reply: () => 'job-1');
      final controller = newController();

      final job = await controller.printCurrentPage(
        settings: PrintJobSettings(jobName: 'doc'),
      );

      expect(job, isA<AndroidPrintJobController>());
      expect(job!.id, 'job-1');
      final sent = calls.single.arguments.single! as Map<Object?, Object?>;
      expect(sent['jobName'], 'doc');
    });

    test('printCurrentPage without a job id returns null', () async {
      final calls = <_Call>[];
      _mock(suffix, 'printCurrentPage', calls);
      final controller = newController();

      expect(await controller.printCurrentPage(), isNull);
      expect(calls.single.arguments, [null]);
    });

    test('saveWebArchive sends the path and autoname', () async {
      final calls = <_Call>[];
      _mock(suffix, 'saveWebArchive', calls, reply: () => '/tmp/page.mht');
      final controller = newController();

      final path = await controller.saveWebArchive(
        filePath: '/tmp/page.mht',
        autoname: false,
      );

      expect(path, '/tmp/page.mht');
      expect(calls.single.arguments, ['/tmp/page.mht', false]);
    });

    test('setSettings sends the settings map', () async {
      final calls = <_Call>[];
      _mock(suffix, 'setSettings', calls);
      final controller = newController();

      await controller.setSettings(
        settings: InAppWebViewSettings(javaScriptEnabled: false),
      );

      final sent = calls.single.arguments.single! as Map<Object?, Object?>;
      expect(sent['javaScriptEnabled'], false);
    });

    test('getSettings parses the native map; null stays null', () async {
      _mock(
        suffix,
        'getSettings',
        [],
        reply: () => <String?, Object?>{'javaScriptEnabled': false},
      );
      final controller = newController();

      final settings = await controller.getSettings();

      expect(settings, isNotNull);
      expect(settings!.javaScriptEnabled, isFalse);
    });

    test('getSettings without native settings returns null', () async {
      _mock(suffix, 'getSettings', []);
      final controller = newController();

      expect(await controller.getSettings(), isNull);
    });

    test('a native error becomes a PlatformException', () async {
      _mock(
        suffix,
        'setSettings',
        [],
        reply: () =>
            throw PlatformException(code: 'error', message: 'native failure'),
      );
      final controller = newController();

      await expectLater(
        controller.setSettings(settings: InAppWebViewSettings()),
        throwsA(
          isA<PlatformException>()
              .having((e) => e.code, 'code', 'error')
              .having((e) => e.message, 'message', 'native failure'),
        ),
      );
    });
  });

  group('commands without arguments', () {
    test(
      'reload, goBack, goForward, stopLoading and clears send no values',
      () async {
        final calls = <_Call>[];
        const methods = [
          'reload',
          'goBack',
          'goForward',
          'stopLoading',
          'clearHistory',
          'clearSslPreferences',
          'clearFormData',
        ];
        for (final method in methods) {
          _mock(suffix, method, calls);
        }
        final controller = newController();

        await controller.reload();
        await controller.goBack();
        await controller.goForward();
        await controller.stopLoading();
        await controller.clearHistory();
        await controller.clearSslPreferences();
        await controller.clearFormData();

        expect(calls.map((call) => call.method), methods);
        expect(calls.every((call) => call.arguments.isEmpty), isTrue);
      },
    );
  });

  group('navigation values', () {
    test('goBackOrForward and canGoBackOrForward send the steps', () async {
      final calls = <_Call>[];
      _mock(suffix, 'goBackOrForward', calls);
      _mock(suffix, 'canGoBackOrForward', calls, reply: () => true);
      final controller = newController();

      await controller.goBackOrForward(steps: -2);
      final can = await controller.canGoBackOrForward(steps: 3);

      expect(can, isTrue);
      expect(calls[0].arguments, [-2]);
      expect(calls[1].arguments, [3]);
    });

    test(
      'canGoBack, canGoForward and isLoading return the native value',
      () async {
        _mock(suffix, 'canGoBack', [], reply: () => true);
        _mock(suffix, 'canGoForward', [], reply: () => false);
        _mock(suffix, 'isLoading', [], reply: () => true);
        final controller = newController();

        expect(await controller.canGoBack(), isTrue);
        expect(await controller.canGoForward(), isFalse);
        expect(await controller.isLoading(), isTrue);
      },
    );

    test('loadUrl sends a typed request without iOS-only fields', () async {
      final calls = <_Call>[];
      _mock(suffix, 'loadUrl', calls);
      final controller = newController();

      await controller.loadUrl(
        urlRequest: URLRequest(
          url: WebUri('https://example.com/a'),
          method: 'POST',
          body: Uint8List.fromList([1, 2, 3]),
          headers: {'x-test': 'yes'},
        ),
      );

      final sent = calls.single.arguments.single! as pigeon.AndroidURLRequest;
      expect(sent.url, 'https://example.com/a');
      expect(sent.method, 'POST');
      expect(sent.body, Uint8List.fromList([1, 2, 3]));
      expect(sent.headers, {'x-test': 'yes'});
    });

    test('loadUrl sends null fields that were not set', () async {
      final calls = <_Call>[];
      _mock(suffix, 'loadUrl', calls);
      final controller = newController();

      await controller.loadUrl(
        urlRequest: URLRequest(url: WebUri('https://example.com')),
      );

      final sent = calls.single.arguments.single! as pigeon.AndroidURLRequest;
      expect(sent.url, 'https://example.com');
      expect(sent.method, isNull);
      expect(sent.body, isNull);
      expect(sent.headers, isNull);
    });

    test('postUrl sends the url and the body', () async {
      final calls = <_Call>[];
      _mock(suffix, 'postUrl', calls);
      final controller = newController();

      await controller.postUrl(
        url: WebUri('https://example.com/post'),
        postData: Uint8List.fromList([9, 8]),
      );

      expect(calls.single.arguments, [
        'https://example.com/post',
        Uint8List.fromList([9, 8]),
      ]);
    });

    test(
      'loadData sends the data and defaults the base and history url',
      () async {
        final calls = <_Call>[];
        _mock(suffix, 'loadData', calls);
        final controller = newController();

        await controller.loadData(data: '<p>hi</p>');
        await controller.loadData(
          data: 'x',
          mimeType: 'text/plain',
          encoding: 'ascii',
          baseUrl: WebUri('https://base.invalid'),
          historyUrl: WebUri('https://history.invalid'),
        );

        expect(calls[0].arguments, [
          '<p>hi</p>',
          'text/html',
          'utf8',
          'about:blank',
          'about:blank',
        ]);
        expect(calls[1].arguments, [
          'x',
          'text/plain',
          'ascii',
          'https://base.invalid',
          'https://history.invalid',
        ]);
      },
    );

    test('loadFile sends the asset path', () async {
      final calls = <_Call>[];
      _mock(suffix, 'loadFile', calls);
      final controller = newController();

      await controller.loadFile(assetFilePath: 'assets/index.html');

      expect(calls.single.arguments, ['assets/index.html']);
    });
  });

  group('page state', () {
    test('getUrl and getOriginalUrl parse the url and keep null', () async {
      _mock(suffix, 'getUrl', [], reply: () => 'https://example.com/');
      _mock(suffix, 'getOriginalUrl', []);
      final controller = newController();

      expect(await controller.getUrl(), WebUri('https://example.com/'));
      expect(await controller.getOriginalUrl(), isNull);
    });

    test('getTitle and getProgress return the native values', () async {
      _mock(suffix, 'getTitle', [], reply: () => 'A title');
      _mock(suffix, 'getProgress', [], reply: () => 80);
      final controller = newController();

      expect(await controller.getTitle(), 'A title');
      expect(await controller.getProgress(), 80);
    });

    test('getTitle and getProgress keep null', () async {
      _mock(suffix, 'getTitle', []);
      _mock(suffix, 'getProgress', []);
      final controller = newController();

      expect(await controller.getTitle(), isNull);
      expect(await controller.getProgress(), isNull);
    });

    test('getCopyBackForwardList parses the history', () async {
      _mock(
        suffix,
        'getCopyBackForwardList',
        [],
        reply: () => pigeon.AndroidWebHistory(
          currentIndex: 1,
          list: [
            pigeon.AndroidWebHistoryItem(
              originalUrl: 'https://a.invalid/',
              title: 'A',
              url: 'https://a.invalid/',
              index: 0,
              offset: -1,
            ),
            pigeon.AndroidWebHistoryItem(
              originalUrl: 'https://b.invalid/',
              title: 'B',
              url: 'https://b.invalid/',
              index: 1,
              offset: 0,
            ),
          ],
        ),
      );
      final controller = newController();

      final history = await controller.getCopyBackForwardList();

      expect(history?.currentIndex, 1);
      expect(history?.list?.map((item) => item.title), ['A', 'B']);
      expect(history?.list?.last.offset, 0);
      expect(history?.list?.first.index, 0);
      expect(history?.list?.first.url, WebUri('https://a.invalid/'));
      expect(history?.list?.first.originalUrl, WebUri('https://a.invalid/'));
    });

    test('getCopyBackForwardList keeps null fields of an item', () async {
      _mock(
        suffix,
        'getCopyBackForwardList',
        [],
        reply: () => pigeon.AndroidWebHistory(
          list: [pigeon.AndroidWebHistoryItem(title: 'T')],
        ),
      );
      final controller = newController();

      final history = await controller.getCopyBackForwardList();

      expect(history?.currentIndex, isNull);
      expect(history?.list?.single.title, 'T');
      expect(history?.list?.single.url, isNull);
      expect(history?.list?.single.originalUrl, isNull);
    });

    test('getCopyBackForwardList keeps null', () async {
      _mock(suffix, 'getCopyBackForwardList', []);
      final controller = newController();

      expect(await controller.getCopyBackForwardList(), isNull);
    });

    test('getCertificate parses the names and dates and keeps null', () async {
      _mock(
        suffix,
        'getCertificate',
        [],
        reply: () => pigeon.AndroidSslCertificate(
          issuedBy: pigeon.AndroidSslCertificateDName(
            cName: 'issuer',
            dName: 'CN=issuer',
            oName: 'org',
            uName: 'unit',
          ),
          issuedTo: pigeon.AndroidSslCertificateDName(
            cName: 'subject',
            dName: 'CN=subject',
            oName: 'org2',
            uName: 'unit2',
          ),
          validNotAfterDate: 2000,
          validNotBeforeDate: 1000,
        ),
      );
      final controller = newController();

      final certificate = await controller.getCertificate();

      expect(certificate?.issuedBy?.CName, 'issuer');
      expect(certificate?.issuedBy?.DName, 'CN=issuer');
      expect(certificate?.issuedBy?.OName, 'org');
      expect(certificate?.issuedBy?.UName, 'unit');
      expect(certificate?.issuedTo?.CName, 'subject');
      expect(certificate?.issuedTo?.DName, 'CN=subject');
      expect(certificate?.issuedTo?.OName, 'org2');
      expect(certificate?.issuedTo?.UName, 'unit2');
      expect(certificate?.x509Certificate, isNull);
      expect(
        certificate?.validNotAfterDate,
        DateTime.fromMillisecondsSinceEpoch(2000),
      );
      expect(
        certificate?.validNotBeforeDate,
        DateTime.fromMillisecondsSinceEpoch(1000),
      );

      _mock(suffix, 'getCertificate', []);
      expect(await controller.getCertificate(), isNull);
    });

    test('isSecureContext returns the native value', () async {
      _mock(suffix, 'isSecureContext', [], reply: () => true);
      final controller = newController();

      expect(await controller.isSecureContext(), isTrue);
    });
  });

  group('state', () {
    test('saveState returns the bytes or null', () async {
      _mock(suffix, 'saveState', [], reply: () => Uint8List.fromList([4, 5]));
      final controller = newController();

      expect(await controller.saveState(), Uint8List.fromList([4, 5]));

      _mock(suffix, 'saveState', []);
      expect(await controller.saveState(), isNull);
    });

    test('restoreState sends the bytes and returns the result', () async {
      final calls = <_Call>[];
      _mock(suffix, 'restoreState', calls, reply: () => true);
      final controller = newController();

      final restored = await controller.restoreState(Uint8List.fromList([1]));

      expect(restored, isTrue);
      expect(calls.single.arguments, [
        Uint8List.fromList([1]),
      ]);
    });

    test('restoreState sends null state', () async {
      final calls = <_Call>[];
      _mock(suffix, 'restoreState', calls, reply: () => false);
      final controller = newController();

      expect(await controller.restoreState(null), isFalse);
      expect(calls.single.arguments, [null]);
    });
  });

  group('JavaScript', () {
    test('evaluateJavascript sends the source and the content world', () async {
      final calls = <_Call>[];
      _mock(suffix, 'evaluateJavascript', calls, reply: () => '1');
      final controller = newController();

      await controller.evaluateJavascript(source: 'a()');
      await controller.evaluateJavascript(
        source: 'b()',
        contentWorld: ContentWorld.world(name: 'isolated'),
      );

      expect(calls[0].arguments, ['a()', null]);
      expect(calls[1].arguments[0], 'b()');
      expect(
        (calls[1].arguments[1]! as pigeon.AndroidContentWorld).name,
        'isolated',
      );
    });

    test('evaluateJavascript decodes JSON and keeps other text', () async {
      var reply = '{"a":[1,2],"b":null}';
      _mock(suffix, 'evaluateJavascript', [], reply: () => reply);
      final controller = newController();

      expect(await controller.evaluateJavascript(source: 'x'), {
        'a': [1, 2],
        'b': null,
      });
      reply = '"text"';
      expect(await controller.evaluateJavascript(source: 'x'), 'text');
      reply = 'not json {';
      expect(await controller.evaluateJavascript(source: 'x'), 'not json {');
    });

    test('evaluateJavascript keeps a null result', () async {
      _mock(suffix, 'evaluateJavascript', []);
      final controller = newController();

      expect(await controller.evaluateJavascript(source: 'x'), isNull);
    });

    test('callAsyncJavaScript sends the body, arguments and world', () async {
      final calls = <_Call>[];
      _mock(
        suffix,
        'callAsyncJavaScript',
        calls,
        reply: () => '{"value":3,"error":null,"resultUuid":"u"}',
      );
      final controller = newController();

      final result = await controller.callAsyncJavaScript(
        functionBody: 'return a + 1;',
        arguments: {
          'a': 2,
          'nested': {'k': 1},
        },
        contentWorld: ContentWorld.PAGE,
      );
      await controller.callAsyncJavaScript(functionBody: 'return 1;');

      expect(result?.value, 3);
      expect(result?.error, isNull);
      expect(calls[0].arguments[0], 'return a + 1;');
      expect(calls[0].arguments[1], {
        'a': 2,
        'nested': {'k': 1},
      });
      expect(
        (calls[0].arguments[2]! as pigeon.AndroidContentWorld).name,
        'page',
      );
      expect(calls[1].arguments, ['return 1;', <String?, Object?>{}, null]);
    });

    test('callAsyncJavaScript returns the error and keeps null', () async {
      String? reply = '{"value":null,"error":"boom"}';
      _mock(suffix, 'callAsyncJavaScript', [], reply: () => reply);
      final controller = newController();

      final result = await controller.callAsyncJavaScript(functionBody: 'x');
      expect(result?.error, 'boom');
      expect(result?.value, isNull);

      reply = null;
      expect(await controller.callAsyncJavaScript(functionBody: 'x'), isNull);
    });

    test('evaluateJavascript turns a native error into an exception', () async {
      _mock(
        suffix,
        'evaluateJavascript',
        [],
        reply: () => throw PlatformException(code: 'error', message: 'bad'),
      );
      final controller = newController();

      await expectLater(
        controller.evaluateJavascript(source: 'x'),
        throwsA(
          isA<PlatformException>().having((e) => e.code, 'code', 'error'),
        ),
      );
    });

    test(
      'injectJavascriptFileFromUrl sends the url and the tag attributes',
      () async {
        final calls = <_Call>[];
        _mock(suffix, 'injectJavascriptFileFromUrl', calls);
        final controller = newController();

        await controller.injectJavascriptFileFromUrl(
          urlFile: WebUri('https://example.com/a.js'),
        );
        await controller.injectJavascriptFileFromUrl(
          urlFile: WebUri('https://example.com/b.js'),
          scriptHtmlTagAttributes: ScriptHtmlTagAttributes(
            id: 'b',
            async: true,
          ),
        );
        await controller.injectJavascriptFileFromUrl(
          urlFile: WebUri('https://example.com/c.js'),
          scriptHtmlTagAttributes: ScriptHtmlTagAttributes(
            type: 'module',
            id: 'c',
            async: false,
            defer: true,
            crossOrigin: CrossOrigin.ANONYMOUS,
            integrity: 'sha-1',
            noModule: true,
            nonce: 'n',
            referrerPolicy: ReferrerPolicy.NO_REFERRER,
          ),
        );

        expect(calls[0].arguments, ['https://example.com/a.js', null]);
        expect(calls[1].arguments[0], 'https://example.com/b.js');
        final attributes =
            calls[1].arguments[1]! as pigeon.AndroidScriptHtmlTagAttributes;
        expect(attributes.id, 'b');
        expect(attributes.async, isTrue);
        expect(attributes.type, 'text/javascript');
        expect(attributes.defer, isNull);
        expect(attributes.crossOrigin, isNull);
        final full =
            calls[2].arguments[1]! as pigeon.AndroidScriptHtmlTagAttributes;
        expect(full.type, 'module');
        expect(full.id, 'c');
        expect(full.async, isFalse);
        expect(full.defer, isTrue);
        expect(full.crossOrigin, CrossOrigin.ANONYMOUS.toNativeValue());
        expect(full.integrity, 'sha-1');
        expect(full.noModule, isTrue);
        expect(full.nonce, 'n');
        expect(full.referrerPolicy, ReferrerPolicy.NO_REFERRER.toNativeValue());
      },
    );

    test('injectCSSCode and injectCSSFileFromUrl send their values', () async {
      final calls = <_Call>[];
      _mock(suffix, 'injectCSSCode', calls);
      _mock(suffix, 'injectCSSFileFromUrl', calls);
      final controller = newController();

      await controller.injectCSSCode(source: 'body{}');
      await controller.injectCSSFileFromUrl(
        urlFile: WebUri('https://example.com/a.css'),
        cssLinkHtmlTagAttributes: CSSLinkHtmlTagAttributes(id: 'css'),
      );
      await controller.injectCSSFileFromUrl(
        urlFile: WebUri('https://example.com/b.css'),
      );
      await controller.injectCSSFileFromUrl(
        urlFile: WebUri('https://example.com/c.css'),
        cssLinkHtmlTagAttributes: CSSLinkHtmlTagAttributes(
          alternate: true,
          crossOrigin: CrossOrigin.USE_CREDENTIALS,
          disabled: true,
          id: 'c',
          integrity: 'sha-2',
          media: 'print',
          referrerPolicy: ReferrerPolicy.ORIGIN,
          title: 'T',
        ),
      );

      expect(calls[0].arguments, ['body{}']);
      expect(calls[1].arguments[0], 'https://example.com/a.css');
      final css =
          calls[1].arguments[1]! as pigeon.AndroidCSSLinkHtmlTagAttributes;
      expect(css.id, 'css');
      expect(css.media, isNull);
      expect(calls[2].arguments, ['https://example.com/b.css', null]);
      final full =
          calls[3].arguments[1]! as pigeon.AndroidCSSLinkHtmlTagAttributes;
      expect(full.alternate, isTrue);
      expect(full.crossOrigin, CrossOrigin.USE_CREDENTIALS.toNativeValue());
      expect(full.disabled, isTrue);
      expect(full.id, 'c');
      expect(full.integrity, 'sha-2');
      expect(full.media, 'print');
      expect(full.referrerPolicy, ReferrerPolicy.ORIGIN.toNativeValue());
      expect(full.title, 'T');
    });

    test('getSelectedText returns the text and keeps null', () async {
      String? reply = 'picked';
      _mock(suffix, 'getSelectedText', [], reply: () => reply);
      final controller = newController();

      expect(await controller.getSelectedText(), 'picked');
      reply = null;
      expect(await controller.getSelectedText(), isNull);
    });
  });

  group('user scripts', () {
    UserScript script(String name, {String? group}) => UserScript(
      groupName: group,
      source: name,
      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
    );

    test('addUserScript sends the script map once per script', () async {
      final calls = <_Call>[];
      _mock(suffix, 'addUserScript', calls);
      final controller = newController();
      final first = script('a()', group: 'g');

      await controller.addUserScript(userScript: first);
      await controller.addUserScript(userScript: first);

      expect(calls, hasLength(1));
      final sent = calls.single.arguments.single! as pigeon.AndroidUserScript;
      expect(sent.source, 'a()');
      expect(sent.groupName, 'g');
      expect(
        sent.injectionTime,
        UserScriptInjectionTime.AT_DOCUMENT_END.toNativeValue(),
      );
      expect(sent.forMainFrameOnly, isTrue);
      // The defaults of `UserScript`: every origin, the page world.
      expect(sent.allowedOriginRules, ['*']);
      expect(sent.contentWorld.name, 'page');
    });

    test(
      'addUserScript sends the content world and the origin rules',
      () async {
        final calls = <_Call>[];
        _mock(suffix, 'addUserScript', calls);
        final controller = newController();

        await controller.addUserScript(
          userScript: UserScript(
            source: 's()',
            injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
            contentWorld: ContentWorld.world(name: 'isolated'),
            allowedOriginRules: {'https://a.invalid', 'https://b.invalid'},
            forMainFrameOnly: false,
          ),
        );

        final sent = calls.single.arguments.single! as pigeon.AndroidUserScript;
        expect(sent.groupName, isNull);
        expect(
          sent.injectionTime,
          UserScriptInjectionTime.AT_DOCUMENT_START.toNativeValue(),
        );
        expect(sent.contentWorld.name, 'isolated');
        expect(sent.allowedOriginRules, [
          'https://a.invalid',
          'https://b.invalid',
        ]);
        expect(sent.forMainFrameOnly, isFalse);
      },
    );

    test('addUserScripts sends one command per script', () async {
      final calls = <_Call>[];
      _mock(suffix, 'addUserScript', calls);
      final controller = newController();

      await controller.addUserScripts(
        userScripts: [script('a()'), script('b()')],
      );

      expect(
        calls.map(
          (call) => (call.arguments.single! as pigeon.AndroidUserScript).source,
        ),
        ['a()', 'b()'],
      );
    });

    test('removeUserScript sends the script and its index', () async {
      final calls = <_Call>[];
      _mock(suffix, 'addUserScript', []);
      _mock(suffix, 'removeUserScript', calls);
      final controller = newController();
      final a = script('a()');
      final b = script('b()');
      await controller.addUserScript(userScript: a);
      await controller.addUserScript(userScript: b);

      final removed = await controller.removeUserScript(userScript: b);
      final removedAgain = await controller.removeUserScript(userScript: b);

      expect(removed, isTrue);
      expect(removedAgain, isFalse);
      expect(calls, hasLength(1));
      expect(
        (calls.single.arguments[0]! as pigeon.AndroidUserScript).source,
        'b()',
      );
      expect(calls.single.arguments[1], 1);
    });

    test('removeUserScriptsByGroupName sends the group name', () async {
      final calls = <_Call>[];
      _mock(suffix, 'removeUserScriptsByGroupName', calls);
      final controller = newController();

      await controller.removeUserScriptsByGroupName(groupName: 'g');

      expect(calls.single.arguments, ['g']);
    });

    test('removeAllUserScripts sends no values', () async {
      final calls = <_Call>[];
      _mock(suffix, 'removeAllUserScripts', calls);
      final controller = newController();

      await controller.removeAllUserScripts();

      expect(calls.single.arguments, isEmpty);
    });
  });

  group('web messaging', () {
    test('createWebMessageChannel builds the channel from the id', () async {
      _mock(
        suffix,
        'createWebMessageChannel',
        [],
        reply: () => pigeon.AndroidWebMessageChannelInfo(id: 'channel-1'),
      );
      final controller = newController();

      final channel = await controller.createWebMessageChannel();

      expect(channel?.id, 'channel-1');
    });

    test('createWebMessageChannel keeps null', () async {
      _mock(suffix, 'createWebMessageChannel', []);
      final controller = newController();

      expect(await controller.createWebMessageChannel(), isNull);
    });

    test('addWebMessageListener sends the listener map', () async {
      final calls = <_Call>[];
      _mock(suffix, 'addWebMessageListener', calls);
      final controller = newController();
      final listener = AndroidWebMessageListener(
        PlatformWebMessageListenerCreationParams(
          jsObjectName: 'bridge',
          allowedOriginRules: {'https://example.com'},
        ),
      );
      addTearDown(listener.dispose);

      await controller.addWebMessageListener(listener);

      final sent =
          calls.single.arguments.single!
              as pigeon.AndroidWebMessageListenerParams;
      expect(sent.jsObjectName, 'bridge');
      expect(sent.allowedOriginRules, ['https://example.com']);
      expect(sent.id, isNotEmpty);
    });

    test('postWebMessage sends the message and the origin', () async {
      final calls = <_Call>[];
      _mock(suffix, 'postWebMessage', calls);
      final controller = newController();

      await controller.postWebMessage(
        message: WebMessage(data: 'hello'),
        targetOrigin: WebUri('https://example.com'),
      );
      await controller.postWebMessage(message: WebMessage(data: 'x'));

      final first = calls[0].arguments[0]! as pigeon.AndroidWebMessage;
      expect(first.data, 'hello');
      expect(first.arrayBuffer, isNull);
      expect(first.type, 0);
      expect(first.ports, isEmpty);
      expect(calls[0].arguments[1], 'https://example.com');
      expect(calls[1].arguments[1], '');
    });

    test('postWebMessage sends the bytes and the ports', () async {
      final calls = <_Call>[];
      _mock(suffix, 'postWebMessage', calls);
      final controller = newController();
      final channel = AndroidWebMessageChannel.static().fromMap({
        'id': 'channel-9',
      })!;
      addTearDown(channel.dispose);

      await controller.postWebMessage(
        message: WebMessage(
          data: Uint8List.fromList([1, 2, 3]),
          type: WebMessageType.ARRAY_BUFFER,
          ports: [channel.port2],
        ),
        targetOrigin: WebUri('https://example.com'),
      );

      final sent = calls.single.arguments[0]! as pigeon.AndroidWebMessage;
      expect(sent.data, isNull);
      expect(sent.arrayBuffer, Uint8List.fromList([1, 2, 3]));
      expect(sent.type, WebMessageType.ARRAY_BUFFER.toNativeValue());
      expect(sent.ports, hasLength(1));
      expect(sent.ports.single.index, 1);
      expect(sent.ports.single.webMessageChannelId, 'channel-9');
    });

    test('postWebMessage turns a native error into an exception', () async {
      _mock(
        suffix,
        'postWebMessage',
        [],
        reply: () => throw PlatformException(
          code: 'WebViewChannelDelegate',
          message: 'bad origin',
        ),
      );
      final controller = newController();

      await expectLater(
        controller.postWebMessage(message: WebMessage(data: 'x')),
        throwsA(
          isA<PlatformException>()
              .having((e) => e.code, 'code', 'WebViewChannelDelegate')
              .having((e) => e.message, 'message', 'bad origin'),
        ),
      );
    });
  });

  group('context menu and hit test', () {
    test('setContextMenu sends the menu map or null', () async {
      final calls = <_Call>[];
      _mock(suffix, 'setContextMenu', calls);
      final controller = newController();

      await controller.setContextMenu(
        ContextMenu(
          settings: ContextMenuSettings(
            hideDefaultSystemContextMenuItems: true,
          ),
        ),
      );
      await controller.setContextMenu(null);

      final sent = calls[0].arguments.single! as pigeon.AndroidContextMenu;
      expect(sent.settings?.hideDefaultSystemContextMenuItems, isTrue);
      expect(sent.menuItems, isEmpty);
      expect(calls[1].arguments, [null]);
    });

    test('setContextMenu sends the items and a null settings', () async {
      final calls = <_Call>[];
      _mock(suffix, 'setContextMenu', calls);
      final controller = newController();

      await controller.setContextMenu(
        ContextMenu(
          menuItems: [
            ContextMenuItem(id: 5, title: 'Five'),
            ContextMenuItem(id: 6, title: 'Six'),
          ],
        ),
      );

      final sent = calls.single.arguments.single! as pigeon.AndroidContextMenu;
      expect(sent.settings, isNull);
      expect(sent.menuItems.map((item) => item.id), [5, 6]);
      expect(sent.menuItems.map((item) => item.title), ['Five', 'Six']);
      expect(sent.menuItems.first.androidId, isNull);
      expect(sent.menuItems.first.iosId, isNull);
    });

    test('getHitTestResult parses the type and the extra', () async {
      _mock(
        suffix,
        'getHitTestResult',
        [],
        reply: () => pigeon.AndroidHitTestResult(
          type: InAppWebViewHitTestResultType.SRC_ANCHOR_TYPE.toNativeValue(),
          extra: 'https://example.com',
        ),
      );
      final controller = newController();

      final result = await controller.getHitTestResult();

      expect(result?.type, InAppWebViewHitTestResultType.SRC_ANCHOR_TYPE);
      expect(result?.extra, 'https://example.com');
    });

    test('getHitTestResult keeps null', () async {
      _mock(suffix, 'getHitTestResult', []);
      final controller = newController();

      expect(await controller.getHitTestResult(), isNull);
    });

    test('requestFocusNodeHref parses the result and keeps null', () async {
      Object? reply = pigeon.AndroidRequestFocusNodeHrefResult(
        url: 'https://example.com/a',
        title: 'Title',
        src: 'https://example.com/i.png',
      );
      _mock(suffix, 'requestFocusNodeHref', [], reply: () => reply);
      final controller = newController();

      final result = await controller.requestFocusNodeHref();
      expect(result?.url, WebUri('https://example.com/a'));
      expect(result?.title, 'Title');
      expect(result?.src, 'https://example.com/i.png');

      reply = pigeon.AndroidRequestFocusNodeHrefResult();
      final empty = await controller.requestFocusNodeHref();
      expect(empty?.url, isNull);
      expect(empty?.title, isNull);

      reply = null;
      expect(await controller.requestFocusNodeHref(), isNull);
    });

    test('requestImageRef parses the url and keeps null', () async {
      Object? reply = pigeon.AndroidRequestImageRefResult(
        url: 'https://example.com/i.png',
      );
      _mock(suffix, 'requestImageRef', [], reply: () => reply);
      final controller = newController();

      expect(
        (await controller.requestImageRef())?.url,
        WebUri('https://example.com/i.png'),
      );

      reply = pigeon.AndroidRequestImageRefResult();
      expect((await controller.requestImageRef())?.url, isNull);

      reply = null;
      expect(await controller.requestImageRef(), isNull);
    });
  });

  group('errors', () {
    test('a native error becomes a PlatformException', () async {
      _mock(
        suffix,
        'loadFile',
        [],
        reply: () => throw PlatformException(
          code: 'WebViewChannelDelegate',
          message: 'missing asset',
        ),
      );
      final controller = newController();

      await expectLater(
        controller.loadFile(assetFilePath: 'assets/missing.html'),
        throwsA(
          isA<PlatformException>()
              .having((e) => e.code, 'code', 'WebViewChannelDelegate')
              .having((e) => e.message, 'message', 'missing asset'),
        ),
      );
    });
  });

  group('channel suffix', () {
    test('a WebView with another id does not receive the commands', () async {
      final calls = <_Call>[];
      _mock('flutter_inappwebview_8', 'reload', calls);
      _mock('flutter_inappbrowser_7', 'reload', calls);
      final controller = newController();
      _mock(suffix, 'reload', []);

      await controller.reload();

      expect(calls, isEmpty);
    });

    test(
      'an InAppBrowser WebView uses the flutter_inappbrowser suffix',
      () async {
        final browser = AndroidInAppBrowser(
          AndroidInAppBrowserCreationParams(),
        );
        final browserSuffix = 'flutter_inappbrowser_${browser.id}';
        final calls = <_Call>[];
        _mock(
          browserSuffix,
          'getUrl',
          calls,
          reply: () => 'https://browser.invalid/',
        );
        _mock(browserSuffix, 'goBackOrForward', calls);
        // The same id as a plain WebView must not be used.
        _mock('flutter_inappwebview_${browser.id}', 'getUrl', calls);
        _messenger.setMockDecodedMessageHandler<Object?>(
          BasicMessageChannel<Object?>(
            'dev.flutter.pigeon.flutter_inappwebview_android.InAppBrowserManagerHostApi.open',
            browser_pigeon.InAppBrowserManagerHostApi.pigeonChannelCodec,
          ),
          (message) async => <Object?>[null],
        );
        addTearDown(() {
          _messenger.setMockDecodedMessageHandler<Object?>(
            BasicMessageChannel<Object?>(
              'dev.flutter.pigeon.flutter_inappwebview_android.InAppBrowserManagerHostApi.open',
              browser_pigeon.InAppBrowserManagerHostApi.pigeonChannelCodec,
            ),
            null,
          );
          if (browser.isOpened()) browser.dispose();
        });
        await browser.openUrlRequest(
          urlRequest: URLRequest(url: WebUri('https://example.com')),
        );
        final controller = browser.webViewController!;

        final url = await controller.getUrl();
        await controller.goBackOrForward(steps: 1);

        expect(url, WebUri('https://browser.invalid/'));
        expect(calls.map((call) => call.method), ['getUrl', 'goBackOrForward']);
        expect(calls[1].arguments, [1]);
      },
    );
  });
}
