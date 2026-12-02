import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _origin = 'https://authorized.example.test';
final _world = ContentWorld.world(name: 'bridge_policy_test');
const _handler = 'bridgePolicyEcho';

String _probe(String context, {bool customWorld = false}) =>
    '''
  (function () {
    const host = ${customWorld ? 'window.parent' : 'window'};
    const state = host.document.documentElement.dataset;
    const bridge = window.flutter_inappwebview;
    if (typeof bridge?.callHandler !== 'function') {
      state.$context = 'absent';
      return;
    }
    state.$context = 'calling';
    bridge.callHandler('$_handler', '$context').then(
      value => state.$context = value,
      () => state.$context = 'rejected'
    );
  })();
''';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bridge origin and frame restrictions apply to custom worlds', (
    tester,
  ) async {
    await _checkBridge(
      tester,
      settings: InAppWebViewSettings(
        javaScriptBridgeOriginAllowList: {_origin},
        javaScriptBridgeForMainFrameOnly: true,
      ),
      expectedFrameResult: 'absent',
      expectedBlockedResult: 'absent',
    );
  });

  testWidgets('handler policy checks the hosting frame in custom worlds', (
    tester,
  ) async {
    await _checkBridge(
      tester,
      settings: InAppWebViewSettings(
        javaScriptHandlersOriginAllowList: {RegExp.escape(_origin)},
        javaScriptHandlersForMainFrameOnly: true,
      ),
      expectedFrameResult: 'rejected',
      expectedBlockedResult: 'rejected',
    );
  });

  testWidgets('an allowed subframe receives its own handler response', (
    tester,
  ) async {
    await _checkBridge(
      tester,
      settings: InAppWebViewSettings(
        javaScriptBridgeOriginAllowList: {_origin},
      ),
      expectedFrameResult: 'echo',
    );
  });

  testWidgets('transfers a headless WebView and keeps targets isolated', (
    tester,
  ) async {
    final transferred = await _runHeadless(tester, title: 'Transferred');
    final isolated = await _runHeadless(tester, title: 'Isolated');
    final original = transferred.webViewController!;
    original.addJavaScriptHandler(
      handlerName: 'handoff',
      callback: (JavaScriptHandlerFunctionData data) => 'headless',
    );
    Future<Object?> callHandoff(
      PlatformInAppWebViewController controller,
    ) async {
      final response = await controller.callAsyncJavaScript(
        functionBody:
            "return await window.flutter_inappwebview.callHandler('handoff');",
      );
      return response?.value;
    }

    expect(await callHandoff(original), 'headless');
    await original.evaluateJavascript(source: 'window.handoffState = 42;');

    PlatformInAppWebViewController? visible;
    final widget = AndroidInAppWebViewWidget(
      AndroidInAppWebViewWidgetCreationParams(
        headlessWebView: transferred,
        initialData: InAppWebViewInitialData(data: '<title>Reloaded</title>'),
        onWebViewCreated: (controller) => visible = controller,
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(builder: widget.build),
      ),
    );
    await _until(tester, () async => visible != null);

    expect(transferred.isRunning(), isFalse);
    expect(visible!.getViewId(), transferred.id);
    expect(await visible!.getTitle(), 'Transferred');
    expect(
      await visible!.evaluateJavascript(source: 'window.handoffState'),
      42,
    );
    visible!.addJavaScriptHandler(
      handlerName: 'handoff',
      callback: (JavaScriptHandlerFunctionData data) => 'visible',
    );
    expect(await callHandoff(visible!), 'visible');
    expect(await isolated.webViewController!.getTitle(), 'Isolated');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('creates, lists and removes cookies shared with the WebView', (
    tester,
  ) async {
    final headless = await _runHeadless(tester, title: 'Cookies');
    final webView = headless.webViewController!;
    final cookies = AndroidCookieManager.instance();
    final url = WebUri(_origin);
    const name = 'pigeon_integration';
    const value = 'shared';
    addTearDown(() => cookies.deleteCookie(url: url, name: name));

    expect(
      await cookies.setCookie(url: url, name: name, value: value, maxAge: 120),
      isTrue,
    );
    expect(
      (await cookies.getCookies(url: url))
          .singleWhere((item) => item.name == name)
          .value,
      value,
    );
    Future<bool> webViewHasCookie() async {
      final stored = await webView.evaluateJavascript(
        source: 'document.cookie',
      );
      return (stored as String).split('; ').contains('$name=$value');
    }

    await _until(tester, webViewHasCookie);
    expect(await cookies.deleteCookie(url: url, name: name), isTrue);
    expect(
      (await cookies.getCookies(url: url)).map((item) => item.name),
      isNot(contains(name)),
    );
    await _until(tester, () async => !await webViewHasCookie());
  });

  testWidgets('applies a navigation policy returned by Dart', (tester) async {
    final decisions = <String>[];
    final headless = AndroidHeadlessInAppWebView(
      AndroidHeadlessInAppWebViewCreationParams(
        initialData: InAppWebViewInitialData(
          data: '<title>Navigation start</title>',
          baseUrl: WebUri(_origin),
        ),
        shouldOverrideUrlLoading: (_, navigation) async {
          final path = navigation.request.url?.path;
          if (path != null) decisions.add(path);
          return path == '/allow'
              ? NavigationActionPolicy.ALLOW
              : NavigationActionPolicy.CANCEL;
        },
        shouldInterceptRequest: (_, request) async => WebResourceResponse(
          data: Uint8List.fromList(
            utf8.encode('<title>${request.url.path}</title>'),
          ),
          contentType: 'text/html',
          contentEncoding: 'utf-8',
        ),
      ),
    );
    addTearDown(headless.dispose);
    await headless.run();
    final webView = headless.webViewController!;
    await _until(
      tester,
      () async => await webView.getTitle() == 'Navigation start',
    );

    await webView.evaluateJavascript(source: "window.location.href = '/deny';");
    await _until(tester, () async => decisions.contains('/deny'));
    expect(await webView.getTitle(), 'Navigation start');

    await webView.evaluateJavascript(
      source: "window.location.href = '/allow';",
    );
    await _until(tester, () async => await webView.getTitle() == '/allow');
    expect(decisions, containsAllInOrder(['/deny', '/allow']));
  });
}

Future<AndroidHeadlessInAppWebView> _runHeadless(
  WidgetTester tester, {
  required String title,
}) async {
  var created = false;
  var loaded = false;
  final headless = AndroidHeadlessInAppWebView(
    AndroidHeadlessInAppWebViewCreationParams(
      initialData: InAppWebViewInitialData(
        data: '<title>$title</title>',
        baseUrl: WebUri(_origin),
        historyUrl: WebUri(_origin),
      ),
      onWebViewCreated: (_) => created = true,
      onLoadStop: (_, _) => loaded = true,
    ),
  );
  addTearDown(headless.dispose);
  await headless.run();
  await _until(tester, () async => created && loaded);
  return headless;
}

Future<void> _checkBridge(
  WidgetTester tester, {
  required InAppWebViewSettings settings,
  required String expectedFrameResult,
  String? expectedBlockedResult,
}) async {
  PlatformInAppWebViewController? controller;
  final key = UniqueKey();
  final messages = <JavaScriptHandlerFunctionData>[];
  final scriptMessages = <String>[];
  settings.useShouldInterceptRequest = true;

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => AndroidInAppWebViewWidget(
            AndroidInAppWebViewWidgetCreationParams(
              key: key,
              initialSettings: settings,
              shouldInterceptRequest: (_, request) async {
                final url = request.url;
                if (!url.host.endsWith('.example.test')) {
                  return null;
                }
                final title = url.host.startsWith('authorized')
                    ? 'allowed'
                    : 'blocked';
                final html = url.path == '/frame'
                    ? '<!doctype html><body>frame</body>'
                    : '<!doctype html><title>$title</title><iframe id="embedded" src="/frame"></iframe>';
                return WebResourceResponse(
                  data: Uint8List.fromList(utf8.encode(html)),
                  contentType: 'text/html',
                  contentEncoding: 'utf-8',
                );
              },
              onConsoleMessage: (_, message) =>
                  scriptMessages.add(message.message),
              initialUserScripts: UnmodifiableListView([
                UserScript(
                  source: _probe('page'),
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
                  forMainFrameOnly: false,
                ),
                UserScript(
                  source: _probe('world', customWorld: true),
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
                  forMainFrameOnly: false,
                  contentWorld: _world,
                ),
                UserScript(
                  source: _probe('mainOnlyWorld', customWorld: true),
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
                  contentWorld: _world,
                ),
              ]),
              onWebViewCreated: (webView) {
                webView.addJavaScriptHandler(
                  handlerName: _handler,
                  callback: (JavaScriptHandlerFunctionData data) {
                    messages.add(data);
                    return 'echo';
                  },
                );
                controller = webView;
              },
            ),
          ).build(context),
        ),
      ),
    ),
  );
  await _until(tester, () async => controller != null);
  final webView = controller!;

  Future<void> load(String origin) =>
      webView.loadUrl(urlRequest: URLRequest(url: WebUri('$origin/')));

  Future<List<dynamic>> state() async {
    final raw = await webView.evaluateJavascript(
      source: '''JSON.stringify((() => {
        const main = document.documentElement?.dataset;
        const embedded = document.querySelector('#embedded')?.contentDocument;
        const frame = embedded?.documentElement?.dataset;
        return [document.title, main?.page, main?.world, main?.mainOnlyWorld,
                frame?.page, frame?.world, frame?.mainOnlyWorld];
      })())''',
    );
    return raw is String ? jsonDecode(raw) as List<dynamic> : [];
  }

  await load(_origin);
  final expected = [
    'allowed',
    'echo',
    'echo',
    'echo',
    expectedFrameResult,
    expectedFrameResult,
    null,
  ];
  Future<void> expectPageState(List<String?> values) async {
    List<dynamic> observed = [];
    await _until(
      tester,
      () async {
        observed = await state();
        return listEquals(observed, values);
      },
      onTimeout: () =>
          expect(observed, values, reason: scriptMessages.join('\n')),
    );
  }

  await expectPageState(expected);

  await webView
      .evaluateJavascript(
        source: _probe('dynamicWorld', customWorld: true),
        contentWorld: ContentWorld.world(name: 'dynamic_bridge_policy_test'),
      )
      .timeout(const Duration(seconds: 8));
  await _until(
    tester,
    () async =>
        await webView.evaluateJavascript(
          source: 'document.documentElement.dataset.dynamicWorld',
        ) ==
        'echo',
  );

  expect(messages.map((data) => data.origin.toString()).toSet(), {_origin});
  expect(
    messages.where((data) => data.isMainFrame).map((data) => data.args.single),
    unorderedEquals(['page', 'world', 'mainOnlyWorld', 'dynamicWorld']),
  );
  expect(
    messages.where((data) => !data.isMainFrame).map((data) => data.args.single),
    unorderedEquals(expectedFrameResult == 'echo' ? ['page', 'world'] : []),
  );

  if (expectedBlockedResult != null) {
    messages.clear();
    await load('https://blocked.example.test');
    final denied = ['blocked', ...List.filled(5, expectedBlockedResult), null];
    await expectPageState(denied);
    expect(messages, isEmpty);
  }

  await tester.pumpWidget(const SizedBox.shrink());
}

Future<void> _until(
  WidgetTester tester,
  Future<bool> Function() condition, {
  void Function()? onTimeout,
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (!await condition()) {
    if (DateTime.now().isAfter(deadline)) {
      onTimeout?.call();
      fail('Timed out waiting for the WebView');
    }
    await tester.pump(const Duration(milliseconds: 40));
  }
}
