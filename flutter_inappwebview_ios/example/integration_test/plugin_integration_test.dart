import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io'
    show
        ContentType,
        Directory,
        File,
        HttpHeaders,
        HttpRequest,
        HttpServer,
        HttpStatus,
        InternetAddress,
        SecurityContext,
        ServerSocket,
        Socket,
        SocketException;
import 'dart:typed_data';
import 'dart:ui' show Color, Size;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart'
    show Align, Alignment, Builder, Directionality, SizedBox, TextDirection;
import 'package:flutter_inappwebview_ios/flutter_inappwebview_ios.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _origin = 'https://portal.example';
const _page = '''
<!doctype html>
<script>
window.received = [];
window.addEventListener('message', (event) => {
  const data = event.data instanceof ArrayBuffer
    ? Array.from(new Uint8Array(event.data))
    : event.data;
  window.received.push(data);
  const port = event.ports[0];
  if (port) {
    port.postMessage('ack');
    port.onmessage = (event) => event.ports[0]?.postMessage('nested ack');
  }
});
</script>
''';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('postWebMessage routes typed payloads to each iOS WebView', (
    tester,
  ) async {
    final first = await _openWebView();
    final second = await _openWebView();
    const message = 'Olá, "WebKit"!\n';
    final bytes = Uint8List.fromList([0, 127, 255]);

    await first.postWebMessage(
      message: WebMessage(data: message),
      targetOrigin: WebUri(_origin),
    );
    await second.postWebMessage(
      message: WebMessage(data: bytes, type: WebMessageType.ARRAY_BUFFER),
    );
    expect(await _received(first, 1), jsonEncode([message]));
    expect(await _received(second, 1), jsonEncode([bytes.toList()]));

    await expectLater(
      first.postWebMessage(
        message: WebMessage(data: 'invalid origin'),
        targetOrigin: WebUri('relative/path'),
      ),
      throwsA(
        isA<PlatformException>().having(
          (error) => error.message,
          'message',
          'Invalid targetOrigin',
        ),
      ),
    );

    final channel = (await first.createWebMessageChannel())!;
    await expectLater(
      second.postWebMessage(
        message: WebMessage(data: 'wrong WebView', ports: [channel.port1]),
      ),
      throwsA(isA<PlatformException>()),
    );

    final ack = Completer<Object?>();
    await channel.port2.setWebMessageCallback((message) {
      if (!ack.isCompleted) ack.complete(message?.data);
    });
    await first.postWebMessage(
      message: WebMessage(data: null, ports: [channel.port1]),
    );
    expect(await ack.future.timeout(const Duration(seconds: 10)), 'ack');
    expect(await _received(first, 2), jsonEncode([message, null]));
    expect(await _received(second, 1), jsonEncode([bytes.toList()]));

    final nested = (await first.createWebMessageChannel())!;
    final foreign = (await second.createWebMessageChannel())!;
    await expectLater(
      channel.port2.postMessage(WebMessage(ports: [foreign.port1])),
      throwsA(_portError('Unknown web message port')),
    );
    final nestedAck = Completer<WebMessage?>();
    await nested.port2.setWebMessageCallback(nestedAck.complete);
    await channel.port2.postMessage(WebMessage(ports: [nested.port1]));
    expect((await nestedAck.future.timeout(_timeout))?.data, 'nested ack');
    await expectLater(
      nested.port1.close(),
      throwsA(_portError('Port is already transferred')),
    );
  });

  testWidgets(
    'ports deliver queued messages in order and reject use after close',
    (tester) async {
      final view = await _openWebView();
      final channel = (await view.createWebMessageChannel())!;
      final sender = channel.port1;
      final receiver = channel.port2;
      const text = 'Olá, "porta"!\n';
      final bytes = Uint8List.fromList([0, 128, 255]);

      await sender.postMessage(WebMessage(data: text));
      await sender.postMessage(
        WebMessage(data: bytes, type: WebMessageType.ARRAY_BUFFER),
      );
      final messages = <WebMessage?>[];
      final received = Completer<void>();
      await receiver.setWebMessageCallback((message) {
        messages.add(message);
        if (messages.length == 3) received.complete();
      });
      await sender.postMessage(WebMessage());
      await received.future.timeout(_timeout);
      expect(messages.map((message) => message?.type), [
        WebMessageType.STRING,
        WebMessageType.ARRAY_BUFFER,
        WebMessageType.STRING,
      ]);
      expect(messages.map((message) => message?.data), [text, bytes, null]);

      final next = Completer<WebMessage?>();
      final clearCallback = receiver.setWebMessageCallback(null);
      final replaceCallback = receiver.setWebMessageCallback(next.complete);
      await Future.wait([clearCallback, replaceCallback]);
      await sender.postMessage(WebMessage(data: 'replacement'));
      expect((await next.future.timeout(_timeout))?.data, 'replacement');
      expect(messages, hasLength(3));

      await receiver.close();
      await receiver.close();
      await expectLater(
        receiver.postMessage(WebMessage(data: 'closed')),
        throwsA(_portError('Port is already closed or transferred')),
      );
      await expectLater(
        receiver.setWebMessageCallback(null),
        throwsA(_portError('Port is already closed or transferred')),
      );
      channel.dispose();
    },
  );

  testWidgets(
    'navigation invalidates the previous document’s message channels',
    (tester) async {
      final navigated = Completer<void>();
      final nextOrigin = WebUri('https://next.example');
      final view = await _openWebView(
        onLoadStop: (url) {
          if (!navigated.isCompleted && url?.host == nextOrigin.host) {
            navigated.complete();
          }
        },
      );
      final oldChannel = (await view.createWebMessageChannel())!;

      await view.loadData(data: _page, baseUrl: nextOrigin);
      await navigated.future.timeout(_timeout);
      await expectLater(
        oldChannel.port1.postMessage(WebMessage(data: 'previous document')),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'channel-error',
          ),
        ),
      );

      final newChannel = (await view.createWebMessageChannel())!;
      expect(newChannel.id, isNot(oldChannel.id));
      final message = Completer<WebMessage?>();
      await newChannel.port1.setWebMessageCallback(message.complete);
      await newChannel.port2.postMessage(WebMessage(data: 'new document'));
      expect((await message.future.timeout(_timeout))?.data, 'new document');
    },
  );

  testWidgets(
    'listener exchanges typed messages and invalidates replies on navigation',
    (tester) async {
      final blocked = Completer<void>();
      final view = await _openWebView(
        onLoadStop: (url) {
          if (url?.host == 'blocked.example' && !blocked.isCompleted) {
            blocked.complete();
          }
        },
      );
      const origin = 'https://portal.example:8443';
      const name = "portal'\\listener";
      final object = 'window[${jsonEncode(name)}]';
      await expectLater(
        view.addWebMessageListener(
          IOSWebMessageListener(
            const IOSWebMessageListenerCreationParams(
              jsObjectName: name,
              allowedOriginRules: {'$origin/path'},
            ),
          ),
        ),
        throwsA(_platformError('WebViewChannelDelegate')),
      );

      final events =
          StreamController<
            (WebMessage?, WebUri?, bool, PlatformJavaScriptReplyProxy)
          >();
      final messages = StreamIterator(events.stream);
      addTearDown(() async {
        await messages.cancel();
        unawaited(events.close());
      });
      final listener = IOSWebMessageListener(
        IOSWebMessageListenerCreationParams(
          jsObjectName: name,
          allowedOriginRules: {origin},
          onPostMessage: (message, source, isMainFrame, reply) {
            events.add((message, source, isMainFrame, reply));
          },
        ),
      );
      final manualReply = IOSJavaScriptReplyProxy(
        IOSJavaScriptReplyProxyCreationParams(webMessageListener: listener),
      );
      await expectLater(
        manualReply.postMessage(WebMessage()),
        throwsStateError,
      );
      await view.addWebMessageListener(listener);

      const text = 'Olá, "WebKit"!\n';
      final bytes = Uint8List.fromList([0, 128, 255]);
      await view.loadData(
        baseUrl: WebUri(origin),
        data:
            '''
<script>
window.received = [];
const listener = $object;
listener.onmessage = ({data}) => {
  window.received.push(data instanceof ArrayBuffer ? Array.from(new Uint8Array(data)) : data);
};
listener.addEventListener('message', () => window.received.push('event'));
listener.postMessage(${jsonEncode(text)});
listener.postMessage(new Uint8Array(${jsonEncode(bytes)}).buffer);
listener.postMessage(null);
</script>
''',
      );
      for (final (data, type) in [
        (text, WebMessageType.STRING),
        (bytes, WebMessageType.ARRAY_BUFFER),
        (null, WebMessageType.STRING),
      ]) {
        expect(await messages.moveNext().timeout(_timeout), isTrue);
        final (message, source, isMainFrame, _) = messages.current;
        expect(message?.type, type);
        expect(message?.data, data);
        expect(source?.toString(), origin);
        expect(isMainFrame, isTrue);
      }

      final reply = messages.current.$4;
      await reply.postMessage(WebMessage(data: text));
      await reply.postMessage(
        WebMessage(data: bytes, type: WebMessageType.ARRAY_BUFFER),
      );
      await reply.postMessage(WebMessage());
      expect(
        await _received(view, 6),
        jsonEncode([text, 'event', bytes, 'event', null, 'event']),
      );

      await view.loadData(
        baseUrl: WebUri(origin),
        data:
            '<script>window.received = []; $object.postMessage("next");</script>',
      );
      expect(await messages.moveNext().timeout(_timeout), isTrue);
      expect(messages.current.$1?.data, 'next');
      await expectLater(
        reply.postMessage(WebMessage(data: 'old document')),
        throwsA(_platformError('web_message_reply_unavailable')),
      );
      expect(
        await view.evaluateJavascript(
          source: 'JSON.stringify(window.received)',
        ),
        '[]',
      );

      await view.loadData(
        baseUrl: WebUri('https://blocked.example:8443'),
        data: '<script>window.received = [typeof $object];</script>',
      );
      await blocked.future.timeout(_timeout);
      expect(await _received(view, 1), jsonEncode(['undefined']));
      listener.dispose();
      await expectLater(reply.postMessage(WebMessage()), throwsStateError);
    },
  );

  testWidgets('listener replies to the originating iframe', (tester) async {
    final view = await _openWebView(
      settings: InAppWebViewSettings(
        pluginScriptsForMainFrameOnly: false,
        javaScriptBridgeForMainFrameOnly: false,
      ),
    );
    final callback =
        Completer<(WebMessage?, bool, PlatformJavaScriptReplyProxy)>();
    await view.addWebMessageListener(
      IOSWebMessageListener(
        IOSWebMessageListenerCreationParams(
          jsObjectName: 'portal',
          allowedOriginRules: {'*'},
          onPostMessage: (message, _, isMainFrame, reply) {
            if (!callback.isCompleted) {
              callback.complete((message, isMainFrame, reply));
            }
          },
        ),
      ),
    );
    const frame = '''
<script>
window.portal.onmessage = ({data}) => parent.postMessage(data, '*');
window.portal.postMessage('from iframe');
</script>
''';
    await view.loadData(
      baseUrl: WebUri(_origin),
      data:
          '''
<script>
window.received = [];
window.portal.onmessage = () => window.received.push('main frame');
window.addEventListener('message', ({data}) => window.received.push(data));
</script>
${_iframe(frame)}
''',
    );

    final (message, isMainFrame, reply) = await callback.future.timeout(
      _timeout,
    );
    expect(message?.data, 'from iframe');
    expect(isMainFrame, isFalse);
    await reply.postMessage(WebMessage(data: 'reply to iframe'));
    expect(await _received(view, 1), jsonEncode(['reply to iframe']));
  });

  testWidgets('callHandler returns JSON and rejects errors in JavaScript', (
    tester,
  ) async {
    final view = await _openWebView();
    const text = "Olá, 'WK' \\ \n\u2028";
    final WebUri document = WebUri('$_origin/form');
    List<dynamic> echo(List<dynamic> args) => args;
    view.addJavaScriptHandler(handlerName: 'echo', callback: echo);
    view.addJavaScriptHandler(
      handlerName: 'metadata',
      callback: (JavaScriptHandlerFunctionData data) async => {
        'args': data.args,
        'main': data.isMainFrame,
        'origin': data.origin.toString(),
        'url': data.requestUrl.toString(),
      },
    );
    view.addJavaScriptHandler(
      handlerName: 'failure',
      callback: () async {
        throw Exception(text);
      },
    );
    view.addJavaScriptHandler(
      handlerName: 'unsupported',
      callback: () => Object(),
    );
    expect(
      () => view.addJavaScriptHandler(
        handlerName: 'onPrintRequest',
        callback: echo,
      ),
      throwsArgumentError,
    );

    await _loadBridgePage(view, '''
const call = window.flutter_inappwebview.callHandler;
async function run() {
  window.received.push(await call('echo', ${jsonEncode(text)}, {items: [1, true, null]}));
  window.received.push(await call('metadata', 'form'));
  window.received.push(await call('missing'));
  window.received.push(await call('failure').catch((error) => [error.name, error.message]));
  window.received.push(await call('unsupported').catch((error) => error instanceof Error));
  const circular = {};
  circular.self = circular;
  window.received.push(await call('echo', circular).catch((error) => error instanceof TypeError));
}
run();
''', url: document);

    expect(jsonDecode(await _received(view, 6) as String), [
      [
        text,
        {
          'items': [1, true, null],
        },
      ],
      {
        'args': ['form'],
        'main': true,
        'origin': _origin,
        'url': document.toString(),
      },
      null,
      ['Error', text],
      true,
      true,
    ]);
    expect(view.removeJavaScriptHandler(handlerName: 'echo'), same(echo));
    await view.evaluateJavascript(
      source: "window.flutter_inappwebview.callHandler('echo').then((value) => window.received.push(value)); true;",
    );
    expect(
      (jsonDecode(await _received(view, 7) as String) as List).last,
      isNull,
    );
  });

  testWidgets(
    'callHandler resolves concurrent requests in their original frames',
    (tester) async {
      final view = await _openWebView(
        settings: InAppWebViewSettings(
          pluginScriptsForMainFrameOnly: false,
          javaScriptBridgeForMainFrameOnly: false,
        ),
      );
      final parentStarted = Completer<void>();
      final frameStarted = Completer<void>();
      final parentReply = Completer<String>();
      final frameReply = Completer<String>();
      view.addJavaScriptHandler(
        handlerName: 'identify',
        callback: (JavaScriptHandlerFunctionData data) {
          if (data.isMainFrame) {
            parentStarted.complete();
            return parentReply.future;
          }
          frameStarted.complete();
          return frameReply.future;
        },
      );
      const frame = '''
<script>
window.flutter_inappwebview.callHandler('identify').then((value) => parent.postMessage(['iframe', value], '*'));
</script>
''';
      await view.loadData(
        baseUrl: WebUri(_origin),
        data:
            '''
<script>
window.received = [];
window.addEventListener('message', ({data}) => window.received.push(data));
window.flutter_inappwebview.callHandler('identify').then((value) => window.received.push(['main', value]));
</script>
${_iframe(frame)}
''',
      );

      await Future.wait([parentStarted.future, frameStarted.future])
          .timeout(_timeout);
      frameReply.complete('child');
      expect(
        await _received(view, 1),
        jsonEncode([
          ['iframe', 'child'],
        ]),
      );
      parentReply.complete('parent');
      expect(
        await _received(view, 2),
        jsonEncode([
          ['iframe', 'child'],
          ['main', 'parent'],
        ]),
      );
    },
  );

  testWidgets('callHandler isolates navigation and rejects a blocked origin', (
    tester,
  ) async {
    final blockedLoaded = Completer<void>();
    final view = await _openWebView(
      settings: InAppWebViewSettings(
        javaScriptHandlersOriginAllowList: {_origin},
      ),
      onLoadStop: (url) {
        if (url?.host == 'blocked.example' && !blockedLoaded.isCompleted) {
          blockedLoaded.complete();
        }
      },
    );
    final previousStarted = Completer<void>();
    final currentStarted = Completer<void>();
    final previousReply = Completer<String>();
    final currentReply = Completer<String>();
    final requests = <String>[];
    view.addJavaScriptHandler(
      handlerName: 'document',
      callback: (List<dynamic> args) {
        final id = args.single as String;
        requests.add(id);
        if (id == 'previous') {
          previousStarted.complete();
          return previousReply.future;
        }
        currentStarted.complete();
        return currentReply.future;
      },
    );
    Future<void> openDocument(String id, String origin) =>
        _loadBridgePage(view, '''
window.flutter_inappwebview.callHandler('document', ${jsonEncode(id)}).then(
  (value) => window.received.push(value),
  (error) => window.received.push(error.message)
);
''', url: WebUri(origin));

    await openDocument('previous', _origin);
    await previousStarted.future.timeout(_timeout);
    await openDocument('current', _origin);
    await currentStarted.future.timeout(_timeout);
    previousReply.complete('previous document');
    currentReply.complete('current document');
    expect(await _received(view, 1), jsonEncode(['current document']));

    await openDocument('blocked', 'https://blocked.example');
    await blockedLoaded.future.timeout(_timeout);
    expect(
      await _received(view, 1),
      jsonEncode(['The JavaScript bridge call is not allowed.']),
    );
    expect(requests, ['previous', 'current']);
  });

  testWidgets('callHandler retains the built-in fetch interception callback', (
    tester,
  ) async {
    final intercepted = Completer<WebUri?>();
    final view = await _openWebView(
      interceptFetch: (request) {
        intercepted.complete(request.url);
        return request..action = FetchRequestAction.ABORT;
      },
    );
    const url = 'data:text/plain,request';
    await _loadBridgePage(view, '''
fetch('$url').then(
  (response) => window.received.push(response.status),
  (error) => window.received.push(error.name)
);
''');
    expect((await intercepted.future.timeout(_timeout))?.toString(), url);
    expect(await _received(view, 1), jsonEncode(['AbortError']));
  });

  testWidgets(
    'evaluateJavascript preserves value types and reports WebKit errors',
    (tester) async {
      final console = <ConsoleMessage>[];
      final view = await _openWebView(onConsoleMessage: console.add);
      expect(await view.evaluateJavascript(source: 'true'), isTrue);
      expect(await view.evaluateJavascript(source: '42'), 42);
      expect(await view.evaluateJavascript(source: '1.25'), 1.25);
      expect(
        await view.evaluateJavascript(
          source: "({text: 'Olá', items: [false, null, {number: 7}]})",
        ),
        {
          'text': 'Olá',
          'items': [
            false,
            null,
            {'number': 7},
          ],
        },
      );
      expect(await view.evaluateJavascript(source: 'null'), isNull);
      expect(await view.evaluateJavascript(source: 'void 0'), isNull);

      final messagesBeforeError = console.length;
      expect(
        await view.evaluateJavascript(
          source: "throw new Error('evaluation failed')",
        ),
        isNull,
      );
      final errors = console
          .skip(messagesBeforeError)
          .where((message) => message.message.contains('evaluation failed'));
      expect(errors, hasLength(1));
      expect(errors.single.messageLevel, ConsoleMessageLevel.ERROR);
    },
  );

  testWidgets(
    'callAsyncJavaScript preserves named arguments, worlds and errors',
    (tester) async {
      final console = <ConsoleMessage>[];
      final view = await _openWebView(onConsoleMessage: console.add);
      final world = ContentWorld.world(name: 'pigeonEvaluation');
      expect(
        await view.evaluateJavascript(
          source: "window.evaluationMarker = 'isolated'",
          contentWorld: world,
        ),
        'isolated',
      );
      expect(
        await view.evaluateJavascript(
          source: 'typeof window.evaluationMarker',
          contentWorld: ContentWorld.PAGE,
        ),
        'undefined',
      );

      final input = {
        'items': [
          7,
          false,
          null,
          {'key': 'value'},
        ],
      };
      final result = await view.callAsyncJavaScript(
        functionBody: '''
const items = await Promise.resolve(input.items);
return {marker: window.evaluationMarker, items, explicitNull: absent === null};
''',
        arguments: {'input': input, 'absent': null},
        contentWorld: world,
      );
      expect(result?.error, isNull);
      expect(result?.value, {
        'marker': 'isolated',
        'items': input['items'],
        'explicitNull': true,
      });

      final messagesBeforeEmpty = console.length;
      expect(
        await view.evaluateJavascript(source: 'void 0', contentWorld: world),
        isNull,
      );
      for (final body in ['return;', 'return null;']) {
        final empty = (await view.callAsyncJavaScript(functionBody: body))!;
        expect(empty.value, isNull);
        expect(empty.error, isNull);
      }
      expect(console.length, messagesBeforeEmpty);

      final failure = (await view.callAsyncJavaScript(
        functionBody: "return Promise.reject(new Error('async rejected'));",
        contentWorld: world,
      ))!;
      expect(failure.value, isNull);
      expect(failure.error, contains('async rejected'));
      expect(
        console.where(
          (message) =>
              message.messageLevel == ConsoleMessageLevel.ERROR &&
              message.message == failure.error,
        ),
        hasLength(1),
      );
    },
  );

  testWidgets('Apple Pay completes blocked JavaScript calls', (tester) async {
    final view = await _openWebView(
      settings: InAppWebViewSettings(applePayAPIEnabled: true),
    );
    expect(
      await view.evaluateJavascript(source: '42').timeout(_timeout),
      isNull,
    );
    expect(
      await view
          .evaluateJavascript(
            source: '42',
            contentWorld: ContentWorld.DEFAULT_CLIENT,
          )
          .timeout(_timeout),
      isNull,
    );
    final result = (await view
        .callAsyncJavaScript(functionBody: 'return 42;')
        .timeout(_timeout))!;
    expect(result.value, isNull);
    expect(result.error, contains('Apple Pay'));
    await expectLater(
      view
          .injectJavascriptFileFromUrl(
            urlFile: WebUri('data:text/javascript,42'),
          )
          .timeout(_timeout),
      throwsA(_platformError('javascript_execution_disabled')),
    );
  });

  testWidgets('JavaScript files load by URL with the configured bridge name', (
    tester,
  ) async {
    final configuration = IOSInAppWebViewController.static();
    final originalName = await configuration.getJavaScriptBridgeName();
    addTearDown(() => configuration.setJavaScriptBridgeName(originalName));
    const bridgeName = 'pigeonScriptBridge';
    await configuration.setJavaScriptBridgeName(bridgeName);
    expect(await configuration.getJavaScriptBridgeName(), bridgeName);
    for (final invalidName in ['9bridge', 'bridge\n']) {
      await expectLater(
        configuration.setJavaScriptBridgeName(invalidName),
        throwsA(_platformError('invalid_javascript_bridge_name')),
      );
    }
    expect(await configuration.getJavaScriptBridgeName(), bridgeName);

    final view = await _openWebView();
    expect(
      await view.evaluateJavascript(
        source: 'typeof window.$bridgeName.callHandler',
      ),
      'function',
    );
    const id = "pigeon'\\script";
    const nonce = "nonce'\\value";
    final loaded = Completer<String>();
    final failed = Completer<String>();
    const source = '''
window.received.push([document.currentScript.id, document.currentScript.nonce]);
''';
    await Future.wait([
      view.injectJavascriptFileFromUrl(
        urlFile: WebUri('data:text/javascript,${Uri.encodeComponent(source)}'),
        scriptHtmlTagAttributes: ScriptHtmlTagAttributes(
          id: id,
          nonce: nonce,
          onLoad: () => loaded.complete('loaded'),
          onError: () => loaded.complete('error'),
        ),
      ),
      view.injectJavascriptFileFromUrl(
        urlFile: WebUri('data:text/plain,not-a-javascript-module'),
        scriptHtmlTagAttributes: ScriptHtmlTagAttributes(
          id: id,
          type: 'module',
          onLoad: () => failed.complete('loaded'),
          onError: () => failed.complete('error'),
        ),
      ),
    ]);
    expect(
      await Future.wait([loaded.future, failed.future]).timeout(_timeout),
      ['loaded', 'error'],
    );
    expect(
      await _received(view, 1),
      jsonEncode([
        [id, nonce],
      ]),
    );
    await view.injectJavascriptFileFromUrl(
      urlFile: WebUri(
        "data:text/javascript,${Uri.encodeComponent("window.received.push('default')")}",
      ),
    );
    expect(
      await _received(view, 2),
      jsonEncode([
        [id, nonce],
        'default',
      ]),
    );
  });

  testWidgets(
    'UserScript updates preserve order, origin rules and content worlds',
    (tester) async {
      const start = UserScriptInjectionTime.AT_DOCUMENT_START;
      const end = UserScriptInjectionTime.AT_DOCUMENT_END;
      UserScript marker(
        String value,
        UserScriptInjectionTime time, {
        String? group,
      }) => UserScript(
        groupName: group,
        injectionTime: time,
        source: '(window.scriptRuns ??= []).push(${jsonEncode(value)});',
      );
      final initial = marker('initial', start);
      final groupStart = marker('start', start, group: 'remove');
      final groupEnd = marker('end', end, group: 'remove');
      final keep = marker('keep', end);
      final isolated = ContentWorld.world(name: 'userScriptWorld');
      final isolatedScript = UserScript(
        source: "window.isolatedMarker = 'allowed'; // end of user script",
        injectionTime: start,
        contentWorld: isolated,
        allowedOriginRules: {r'^https://portal\.example$'},
      );
      final pendingLoads = <String, Completer<void>>{};
      final view = await _openWebView(
        initialUserScripts: [initial],
        onLoadStop: (url) {
          final pending = pendingLoads[url?.path];
          if (pending != null && !pending.isCompleted) pending.complete();
        },
      );
      Future<void> openPage(String path, {String origin = _origin}) async {
        final loaded = Completer<void>();
        pendingLoads[path] = loaded;
        await view.loadData(
          data: '<script>window.scriptAtParse = [...(window.scriptRuns ?? [])];</script>',
          baseUrl: WebUri('$origin$path'),
        );
        await loaded.future.timeout(_timeout);
        pendingLoads.remove(path);
      }

      expect(await view.evaluateJavascript(source: 'window.scriptRuns'), [
        'initial',
      ]);
      await Future.wait<Object?>([
        view.addUserScript(userScript: groupStart),
        view.addUserScript(userScript: groupStart),
        view.addUserScript(userScript: groupEnd),
        view.addUserScript(userScript: keep),
        view.addUserScript(userScript: isolatedScript),
        expectLater(
          view.removeUserScript(userScript: initial),
          completion(isTrue),
        ),
      ]);
      expect(await view.removeUserScript(userScript: initial), isFalse);
      expect(await view.evaluateJavascript(source: 'window.scriptRuns'), [
        'initial',
      ]);

      await openPage('/registered');
      expect(await view.evaluateJavascript(source: 'window.scriptAtParse'), [
        'start',
      ]);
      expect(await view.evaluateJavascript(source: 'window.scriptRuns'), [
        'start',
        'end',
        'keep',
      ]);
      expect(
        await view.evaluateJavascript(
          source: 'window.isolatedMarker',
          contentWorld: isolated,
        ),
        'allowed',
      );
      expect(
        await view.evaluateJavascript(source: 'typeof window.isolatedMarker'),
        'undefined',
      );

      await openPage('/blocked', origin: 'https://portalxexample');
      expect(
        await view.evaluateJavascript(
          source: 'typeof window.isolatedMarker',
          contentWorld: isolated,
        ),
        'undefined',
      );
      await view.removeUserScriptsByGroupName(groupName: 'remove');
      await openPage('/after-group-removal');
      expect(
        await view.evaluateJavascript(source: 'window.scriptAtParse'),
        isEmpty,
      );
      expect(await view.evaluateJavascript(source: 'window.scriptRuns'), [
        'keep',
      ]);
      expect(
        await view.evaluateJavascript(
          source: 'window.isolatedMarker',
          contentWorld: isolated,
        ),
        'allowed',
      );

      await view.removeAllUserScripts();
      await openPage('/after-remove-all');
      expect(
        await view.evaluateJavascript(source: 'typeof window.scriptRuns'),
        'undefined',
      );
      expect(
        await view.evaluateJavascript(
          source: 'typeof window.isolatedMarker',
          contentWorld: isolated,
        ),
        'undefined',
      );
      expect(
        await view.evaluateJavascript(
          source: 'typeof window.flutter_inappwebview.callHandler',
        ),
        'function',
      );
    },
  );

  testWidgets('navigation policies and load events travel through Pigeon', (
    tester,
  ) async {
    final (origin, requests) = await _navigationServer();
    final steps = <String>[];
    final stops = <String>[];
    final actions = <String, NavigationAction>{};
    final responses = <String, NavigationResponse>{};
    final notified = <String, Completer<void>>{};
    final loaded = <String, Completer<void>>{};
    final view = await _openWebView(
      onLoadStart: (_) => steps.add('start'),
      onLoadStop: (url) {
        final path = url?.path ?? '';
        stops.add(path);
        steps.add('stop:$path');
        loaded[path]?.complete();
      },
      shouldOverride: (action) {
        final path = action.request.url?.path ?? '';
        actions[path] = action;
        steps.add('action:$path');
        notified[path]?.complete();
        return switch (path) {
          '/action-cancel' => NavigationActionPolicy.CANCEL,
          '/action-error' => throw StateError('Action policy unavailable'),
          '/action-null' => null,
          _ => NavigationActionPolicy.ALLOW,
        };
      },
      decideResponse: (navigation) {
        final path = navigation.response?.url?.path ?? '';
        responses[path] = navigation;
        steps.add('response:$path');
        notified[path]?.complete();
        return switch (path) {
          '/response-cancel' => NavigationResponseAction.CANCEL,
          '/response-error' => throw PlatformException(
            code: 'policy-unavailable',
            details: {'operation': 'navigation'},
          ),
          '/response-null' => null,
          _ => NavigationResponseAction.ALLOW,
        };
      },
    );
    steps.clear();
    stops.clear();

    Future<void> navigate(String path) => view.loadUrl(
      urlRequest: URLRequest(
        url: WebUri('$origin$path'),
        headers: {'X-Navigation-Request': 'pigeon'},
      ),
    );

    Future<void> waitForLoad(String path) async {
      final completion = Completer<void>();
      loaded[path] = completion;
      await navigate(path);
      await completion.future.timeout(_timeout);
    }

    await waitForLoad('/allowed');
    expect(steps, [
      'action:/allowed',
      'start',
      'response:/allowed',
      'stop:/allowed',
    ]);
    final request = actions['/allowed']!;
    expect(request.request.method, 'GET');
    expect(_header(request.request.headers, 'x-navigation-request'), 'pigeon');
    expect(request.isForMainFrame, isTrue);
    expect(request.sourceFrame, isNotNull);
    expect(request.targetFrame?.isMainFrame, isTrue);
    expect(request.shouldPerformDownload, isFalse);
    final navigation = responses['/allowed']!;
    expect(navigation.isForMainFrame, isTrue);
    expect(navigation.canShowMIMEType, isTrue);
    expect(navigation.response?.statusCode, 200);
    expect(navigation.response?.mimeType, 'text/html');
    expect(
      _header(navigation.response?.headers, 'x-navigation-response'),
      '/allowed',
    );

    const denied = [
      '/action-cancel',
      '/action-null',
      '/action-error',
      '/response-cancel',
      '/response-null',
      '/response-error',
    ];
    for (final path in denied) {
      final completion = Completer<void>();
      notified[path] = completion;
      await navigate(path);
      await completion.future.timeout(_timeout);
      await _waitForIdle(view);
      expect((await view.getUrl())?.path, '/allowed');
    }
    expect(requests, [
      '/allowed',
      '/response-cancel',
      '/response-null',
      '/response-error',
    ]);
    expect(stops, ['/allowed']);

    await view.setSettings(
      settings: InAppWebViewSettings(
        useShouldOverrideUrlLoading: false,
        useOnNavigationResponse: false,
      ),
    );
    steps.clear();
    await waitForLoad('/disabled-policies');
    expect(steps, ['start', 'stop:/disabled-policies']);
  });

  testWidgets('Pigeon preserves download policy and request metadata', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer(
      onRequest: (request) {
        if (request.uri.path == '/download') {
          request.response.headers.set(
            'Content-Disposition',
            'attachment; filename="pigeon-fixture.html"',
          );
        }
      },
    );
    final started = Completer<DownloadStartRequest>();
    final view = await _openWebView(
      settings: InAppWebViewSettings(useOnDownloadStart: true),
      decideResponse: (navigation) =>
          navigation.response?.url?.path == '/download'
          ? NavigationResponseAction.DOWNLOAD
          : NavigationResponseAction.ALLOW,
      onDownload: (request) {
        if (!started.isCompleted) started.complete(request);
      },
    );
    await view.loadUrl(urlRequest: URLRequest(url: WebUri('$origin/download')));
    final request = await started.future.timeout(_timeout);
    expect(request.url, WebUri('$origin/download'));
    expect(request.mimeType, 'text/html');
    expect(request.suggestedFilename, 'pigeon-fixture.html');
    expect(request.userAgent, isNull);
    expect(request.contentDisposition, isNull);
  });

  testWidgets(
    'Pigeon reports progress, title and console messages from WebKit',
    (tester) async {
      const firstTitle = 'Pigeon event fixture';
      final (origin, _) = await _navigationServer(
        titles: {'/observed': firstTitle},
      );
      final progress = <int>[];
      final titles = <String?>[];
      final console = <ConsoleMessage>[];
      final view = await _openWebView(
        initialUrl: WebUri('$origin/observed'),
        onProgressChanged: progress.add,
        onTitleChanged: titles.add,
        onConsoleMessage: console.add,
      );
      await _expectViewportState(() async => progress, contains(100));
      expect(progress, everyElement(inInclusiveRange(0, 100)));
      await _expectViewportState(() async => titles, contains(firstTitle));

      const updatedTitle = 'Título atualizado';
      const warning = 'Atenção, WebKit!';
      await view.evaluateJavascript(
        source:
            '''
      document.title = ${jsonEncode(updatedTitle)};
      console.warn(${jsonEncode(warning)});
    ''',
      );
      await _expectViewportState(() async => titles, contains(updatedTitle));
      await _expectViewportState(
        () async => console,
        contains(
          isA<ConsoleMessage>()
              .having((message) => message.message, 'message', warning)
              .having(
                (message) => message.messageLevel,
                'level',
                ConsoleMessageLevel.WARNING,
              ),
        ),
      );
    },
  );

  testWidgets('Pigeon completes JavaScript dialogs with client decisions', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer();
    final url = WebUri('$origin/dialogs');
    final requests = <(String?, WebUri?, bool?)>[];
    final defaults = <String?>[];
    final view = await _openWebView(
      initialUrl: url,
      onJsAlert: (request) {
        requests.add((request.message, request.url, request.isMainFrame));
        return JsAlertResponse(handledByClient: true);
      },
      onJsConfirm: (request) {
        requests.add((request.message, request.url, request.isMainFrame));
        if (request.message == 'callback error') {
          throw PlatformException(
            code: 'fixture_error',
            message: 'Confirmation failed',
            details: {'fixture': true},
          );
        }
        return JsConfirmResponse(
          handledByClient: true,
          action: JsConfirmResponseAction.CONFIRM,
        );
      },
      onJsPrompt: (request) {
        requests.add((request.message, request.url, request.isMainFrame));
        defaults.add(request.defaultValue);
        return JsPromptResponse(
          handledByClient: true,
          action: JsPromptResponseAction.CONFIRM,
          value: 'resposta "Pigeon" ☕',
        );
      },
    );
    final result = await view
        .evaluateJavascript(
          source: '''
      (() => {
        alert('Alerta');
        const confirmed = confirm('Confirmar?');
        const failed = confirm('callback error');
        const answer = prompt('Seu nome?', 'valor inicial');
        return JSON.stringify([confirmed, failed, answer]);
      })();
    ''',
        )
        .timeout(_timeout);

    expect(jsonDecode(result as String), [true, false, 'resposta "Pigeon" ☕']);
    expect(requests, [
      ('Alerta', url, true),
      ('Confirmar?', url, true),
      ('callback error', url, true),
      ('Seu nome?', url, true),
    ]);
    expect(defaults, ['valor inicial']);
  });

  testWidgets('Pigeon serves a custom scheme and rejects missing resources', (
    tester,
  ) async {
    const scheme = 'pigeon-resource';
    final url = WebUri('$scheme://fixture/document');
    final requests = <WebResourceRequest>[];
    const message = 'Olá, armazenamento local ☕';
    final view = await _openWebView(
      initialUrl: url,
      settings: InAppWebViewSettings(resourceCustomSchemes: [scheme]),
      onLoadResourceWithCustomScheme: (request) {
        requests.add(request);
        if (request.url != url) return null;
        return CustomSchemeResponse(
          contentType: 'text/html',
          data: Uint8List.fromList(utf8.encode('<p id="fixture">$message</p>')),
        );
      },
    );
    expect(
      await view.evaluateJavascript(
        source: "document.getElementById('fixture').textContent",
      ),
      message,
    );
    expect(requests.first.url, url);
    expect(requests.first.method, 'GET');

    final missingUrl = WebUri('$scheme://fixture/missing.png');
    final outcome = await view
        .callAsyncJavaScript(
          functionBody:
              '''
        return await new Promise(resolve => {
          const image = document.createElement('img');
          image.onload = () => resolve('loaded');
          image.onerror = () => resolve('failed');
          image.src = ${jsonEncode(missingUrl.toString())};
          document.body.append(image);
        });
      ''',
        )
        .timeout(_timeout);
    expect(outcome?.value, 'failed');
    expect(requests.map((request) => request.url), contains(missingUrl));
  });

  testWidgets('Pigeon opens a popup that can close through its own channel', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer();
    final openerUrl = WebUri('$origin/opener');
    final popupUrl = WebUri('$origin/popup');
    final opening = Completer<CreateWindowAction>();
    final closed = Completer<void>();
    final opener = await _openWebView(
      initialUrl: openerUrl,
      settings: InAppWebViewSettings(
        javaScriptCanOpenWindowsAutomatically: true,
      ),
      onCreateWindow: (request) {
        if (!opening.isCompleted) opening.complete(request);
        return true;
      },
    );

    await opener
        .evaluateJavascript(
          source: 'void window.open(${jsonEncode(popupUrl.toString())});',
        )
        .timeout(_timeout);
    final request = await opening.future.timeout(_timeout);
    expect(request.request.url, popupUrl);
    expect(request.sourceFrame?.isMainFrame, isTrue);
    expect(request.windowId, greaterThan(0));
    expect(request.windowFeatures, isNotNull);

    final popup = await _openWebView(
      windowId: request.windowId,
      onCloseWindow: () {
        if (!closed.isCompleted) closed.complete();
      },
    );
    expect(await popup.getUrl(), popupUrl);
    await popup
        .evaluateJavascript(source: 'setTimeout(() => window.close(), 0);')
        .timeout(_timeout);
    await closed.future.timeout(_timeout);
    expect(await opener.getUrl(), openerUrl);
  });

  testWidgets('Pigeon dismisses the print job and delivers its completion', (
    tester,
  ) async {
    final ready = Completer<IOSInAppWebViewController>();
    final widget = IOSInAppWebViewWidget(
      IOSInAppWebViewWidgetCreationParams(
        layoutDirection: TextDirection.ltr,
        initialData: InAppWebViewInitialData(data: '<p>Print fixture</p>'),
        onLoadStop: (controller, _) {
          if (!ready.isCompleted) {
            ready.complete(controller as IOSInAppWebViewController);
          }
        },
      ),
    );
    addTearDown(widget.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(builder: widget.build),
      ),
    );
    final view = await ready.future.timeout(_timeout);
    await tester.pumpAndSettle();
    final job = await view.printCurrentPage(
      settings: PrintJobSettings(
        handledByClient: true,
        animated: false,
        jobName: 'Pigeon controller print',
      ),
    );
    expect(job, isA<IOSPrintJobController>());
    final printJob = job!;
    addTearDown(printJob.dispose);

    final completed = Completer<(bool, String?)>();
    var callbackCount = 0;
    printJob.onComplete = (success, error) async {
      callbackCount += 1;
      if (!completed.isCompleted) completed.complete((success, error));
    };
    final info = (await printJob.getInfo())!;
    expect(info.label, 'Pigeon controller print');
    expect(info.creationTime, greaterThan(0));
    expect(info.state, anyOf(PrintJobState.CREATED, PrintJobState.STARTED));

    await printJob.dismiss(animated: false);
    expect(await completed.future.timeout(_timeout), (false, null));
    expect((await printJob.getInfo())?.state, PrintJobState.CANCELED);
    expect(callbackCount, 1);

    final host = pigeon.PrintJobHostApi(
      messageChannelSuffix:
          'com.pichillilorenzo/flutter_inappwebview_printjobcontroller_${printJob.id}',
    );
    await Future.wait([printJob.dispose(), printJob.dispose()]);
    await expectLater(host.getInfo(), throwsA(_platformError('channel-error')));
  });

  testWidgets('Pigeon delivers the print request and its native job', (
    tester,
  ) async {
    const title = 'Pigeon print fixture';
    final (origin, _) = await _navigationServer(titles: {'/print': title});
    final url = WebUri('$origin/print');
    final pending = Completer<(WebUri?, PlatformPrintJobController?)>();
    final view = await _openWebView(
      initialUrl: url,
      onPrintRequest: (url, job) {
        if (!pending.isCompleted) pending.complete((url, job));
        return true;
      },
    );

    await view.evaluateJavascript(source: 'window.print();').timeout(_timeout);
    final (requestUrl, job) = await pending.future.timeout(_timeout);
    expect(requestUrl, url);
    expect(job, isA<IOSPrintJobController>());
    addTearDown(job!.dispose);
    expect((await job.getInfo())?.label, '$title Document');
  });

  testWidgets('Pigeon stores, lists and removes native HTTP credentials', (
    tester,
  ) async {
    final database = IOSHttpAuthCredentialDatabase.instance();
    final realm = 'storage-fixture-${DateTime.now().microsecondsSinceEpoch}';
    final primary = URLCredential(
      username: 'fixture-user',
      password: 'fixture-password',
    );
    final secondary = URLCredential(
      username: 'second-fixture-user',
      password: 'second-fixture-password',
    );
    const title = 'Native stored credential accepted';
    final expectedHeader =
        'Basic ${base64Encode(utf8.encode('${primary.username}:${primary.password}'))}';
    var authorized = false;
    final (origin, _) = await _navigationServer(
      titles: {'/protected': title},
      onRequest: (request) {
        if (request.uri.path != '/protected') return;
        if (request.headers.value(HttpHeaders.authorizationHeader) ==
            expectedHeader) {
          authorized = true;
        } else {
          _requireBasicAuth(request, realm);
        }
      },
    );
    final server = Uri.parse(origin);
    final space = URLProtectionSpace(
      host: server.host,
      protocol: server.scheme,
      port: server.port,
      realm: realm,
    );
    final otherSpace = URLProtectionSpace(
      host: server.host,
      protocol: server.scheme,
      port: server.port,
      realm: '$realm-other',
    );
    addTearDown(() async {
      await database.removeHttpAuthCredentials(protectionSpace: space);
      await database.removeHttpAuthCredentials(protectionSpace: otherSpace);
    });

    await expectLater(
      database.setHttpAuthCredential(
        protectionSpace: space,
        credential: URLCredential(username: 'missing-password'),
      ),
      throwsArgumentError,
    );
    await database.setHttpAuthCredential(
      protectionSpace: space,
      credential: primary,
    );
    await database.setHttpAuthCredential(
      protectionSpace: otherSpace,
      credential: secondary,
    );

    final stored = (await database.getHttpAuthCredentials(
      protectionSpace: space,
    )).single;
    expect(stored.username, primary.username);
    expect(stored.password, primary.password);
    expect(stored.persistence, URLCredentialPersistence.PERMANENT);
    final groups = await database.getAllAuthCredentials();
    final storedGroup = groups.singleWhere(
      (group) => group.protectionSpace?.realm == realm,
    );
    final listedSpace = storedGroup.protectionSpace!;
    expect(listedSpace.host, server.host);
    expect(listedSpace.protocol, server.scheme);
    expect(listedSpace.port, server.port);
    expect(
      listedSpace.authenticationMethod,
      URLProtectionSpaceAuthenticationMethod
          .NSURL_AUTHENTICATION_METHOD_HTTP_BASIC,
    );
    expect(storedGroup.credentials?.single.username, primary.username);
    expect(
      await database.getHttpAuthCredentials(
        protectionSpace: URLProtectionSpace(
          host: server.host,
          protocol: server.scheme,
          port: server.port + 1,
          realm: realm,
        ),
      ),
      isEmpty,
    );

    final view = await _openWebView(
      onReceivedHttpAuthRequest: (challenge) {
        expect(challenge.protectionSpace.realm, realm);
        return HttpAuthResponse(
          action: HttpAuthResponseAction.USE_SAVED_HTTP_AUTH_CREDENTIALS,
        );
      },
    );
    await view.loadUrl(
      urlRequest: URLRequest(url: WebUri('$origin/protected')),
    );
    await _expectViewportState(view.getTitle, title);
    expect(authorized, isTrue);

    await database.setHttpAuthCredential(
      protectionSpace: space,
      credential: secondary,
    );
    await database.removeHttpAuthCredential(
      protectionSpace: space,
      credential: URLCredential(
        username: primary.username,
        password: 'different-fixture-password',
      ),
    );
    expect(
      await database.getHttpAuthCredentials(protectionSpace: space),
      hasLength(2),
    );

    await database.removeHttpAuthCredential(
      protectionSpace: space,
      credential: primary,
    );
    expect(
      (await database.getHttpAuthCredentials(protectionSpace: space))
          .single
          .username,
      secondary.username,
    );
    await database.removeHttpAuthCredentials(protectionSpace: space);
    expect(
      await database.getHttpAuthCredentials(protectionSpace: space),
      isEmpty,
    );
    expect(
      (await database.getHttpAuthCredentials(protectionSpace: otherSpace))
          .single
          .username,
      secondary.username,
    );
  });

  testWidgets('Pigeon retries HTTP Basic with the supplied credentials', (
    tester,
  ) async {
    const realm = 'Pigeon auth fixture';
    const username = 'fixture-user';
    const password = 'fixture-password';
    const invalidPassword = 'wrong-fixture-password';
    const title = 'Authorized fixture';
    String authorization(String value) =>
        'Basic ${base64Encode(utf8.encode('$username:$value'))}';
    final authorizations = <String?>[];
    final (origin, _) = await _navigationServer(
      titles: {'/protected': title},
      onRequest: (request) {
        if (request.uri.path != '/protected') return;
        final received = request.headers.value(HttpHeaders.authorizationHeader);
        authorizations.add(received);
        if (received != authorization(password)) {
          _requireBasicAuth(request, realm);
        }
      },
    );
    final challenges = <HttpAuthenticationChallenge>[];
    final view = await _openWebView(
      onReceivedHttpAuthRequest: (challenge) {
        challenges.add(challenge);
        return HttpAuthResponse(
          username: username,
          password: challenge.previousFailureCount == 0
              ? invalidPassword
              : password,
          action: HttpAuthResponseAction.PROCEED,
        );
      },
    );
    await view.loadUrl(
      urlRequest: URLRequest(url: WebUri('$origin/protected')),
    );
    await _expectViewportState(
      () async => authorizations,
      contains(authorization(password)),
    );
    await _expectViewportState(view.getTitle, title);

    expect(authorizations, [
      null,
      authorization(invalidPassword),
      authorization(password),
    ]);
    expect(challenges.map((challenge) => challenge.previousFailureCount), [
      0,
      1,
    ]);
    final space = challenges.first.protectionSpace;
    expect(space.host, '127.0.0.1');
    expect(space.port, Uri.parse(origin).port);
    expect(space.protocol, 'http');
    expect(space.realm, realm);
    expect(
      space.authenticationMethod,
      URLProtectionSpaceAuthenticationMethod
          .NSURL_AUTHENTICATION_METHOD_HTTP_BASIC,
    );
  });

  testWidgets('Pigeon handles null and failing HTTP authentication callbacks', (
    tester,
  ) async {
    const paths = ['/null-auth', '/error-auth'];
    final headersByPath = {for (final path in paths) path: <String?>[]};
    final (origin, _) = await _navigationServer(
      onRequest: (request) {
        final path = request.uri.path;
        final headers = headersByPath[path];
        if (headers == null) return;
        headers.add(request.headers.value(HttpHeaders.authorizationHeader));
        _requireBasicAuth(request, path);
      },
    );
    final realms = <String?>[];
    final view = await _openWebView(
      onReceivedHttpAuthRequest: (challenge) {
        final realm = challenge.protectionSpace.realm;
        realms.add(realm);
        if (realm == '/error-auth') {
          throw PlatformException(
            code: 'fixture_failure',
            message: 'HTTP callback failed',
            details: {'source': 'integration_test'},
          );
        }
        return null;
      },
    );
    for (final path in paths) {
      await view.loadUrl(urlRequest: URLRequest(url: WebUri('$origin$path')));
      await _expectViewportState(() async => realms, contains(path));
      await _waitForIdle(view);
      expect(headersByPath[path], isNotEmpty);
      expect(headersByPath[path], everyElement(isNull));
    }
  });

  testWidgets('Pigeon preserves default trust for an untrusted certificate', (
    tester,
  ) async {
    final (origin, requests) = await _navigationServer(
      tls: SecurityContext()
        ..useCertificateChainBytes(ascii.encode(_loopbackCertificate))
        ..usePrivateKeyBytes(ascii.encode(_loopbackTestKey)),
    );
    final target = WebUri('$origin/certificate');
    final trust = Completer<ServerTrustChallenge>();
    final failure = Completer<WebResourceError>();
    final view = await _openWebView(
      onReceivedServerTrustAuthRequest: (challenge) {
        if (!trust.isCompleted) trust.complete(challenge);
        return null;
      },
      onReceivedError: (request, error) {
        if (request.url == target && !failure.isCompleted) {
          failure.complete(error);
        }
      },
    );
    await view.loadUrl(urlRequest: URLRequest(url: target));

    final space = (await trust.future.timeout(_timeout)).protectionSpace;
    expect(space.host, '127.0.0.1');
    expect(space.port, Uri.parse(origin).port);
    expect(space.protocol, 'https');
    expect(
      space.authenticationMethod,
      URLProtectionSpaceAuthenticationMethod
          .NSURL_AUTHENTICATION_METHOD_SERVER_TRUST,
    );
    expect(space.sslCertificate?.x509Certificate, isNotNull);

    final error = await failure.future.timeout(_timeout);
    expect(
      error.type,
      anyOf(
        WebResourceErrorType.SERVER_CERTIFICATE_UNTRUSTED,
        WebResourceErrorType.SERVER_CERTIFICATE_HAS_UNKNOWN_ROOT,
      ),
    );
    expect(requests, isEmpty);
  });

  testWidgets('Pigeon returns the certificate of the loaded HTTPS page', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer(
      tls: SecurityContext()
        ..useCertificateChainBytes(ascii.encode(_loopbackCertificate))
        ..usePrivateKeyBytes(ascii.encode(_loopbackTestKey)),
    );
    final view = await _openWebView(
      initialUrl: WebUri('$origin/certificate'),
      onReceivedServerTrustAuthRequest: (_) => ServerTrustAuthResponse(
        action: ServerTrustAuthResponseAction.PROCEED,
      ),
    );
    await _expectViewportState(
      () async => (await view.getCertificate())?.x509Certificate,
      isNotNull,
    );
    expect(await view.hasOnlySecureContent(), isTrue);
    expect(await view.isSecureContext(), isTrue);
  });

  testWidgets('Pigeon reports the failing URL and native navigation error', (
    tester,
  ) async {
    final url = await _unreachableUrl();
    final received = Completer<(WebResourceRequest, WebResourceError)>();
    final view = await _openWebView(
      onReceivedError: (request, error) {
        if (request.url == url && !received.isCompleted) {
          received.complete((request, error));
        }
      },
    );

    await view.loadUrl(urlRequest: URLRequest(url: url));

    final (request, error) = await received.future.timeout(_timeout);
    expect(request.url, url);
    expect(request.isForMainFrame, isTrue);
    expect(request.method, 'GET');
    expect(request.headers, isNull);
    expect(error.type, WebResourceErrorType.CANNOT_CONNECT_TO_HOST);
    expect(error.description, isNotEmpty);
  });

  testWidgets('Pigeon delivers HTTP error metadata before response policy', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer(statuses: {'/missing': 404});
    final url = WebUri('$origin/missing');
    final received = Completer<(WebResourceRequest, WebResourceResponse)>();
    final loaded = Completer<void>();
    final steps = <String>[];
    final view = await _openWebView(
      onReceivedHttpError: (request, response) {
        if (request.url != url) return;
        steps.add('http-error');
        if (!received.isCompleted) received.complete((request, response));
      },
      decideResponse: (navigation) {
        if (navigation.response?.url == url) steps.add('policy');
        return NavigationResponseAction.ALLOW;
      },
      onLoadStop: (finished) {
        if (finished == url && !loaded.isCompleted) loaded.complete();
      },
    );

    await view.loadUrl(urlRequest: URLRequest(url: url));

    final (request, response) = await received.future.timeout(_timeout);
    await loaded.future.timeout(_timeout);
    expect(steps, ['http-error', 'policy']);
    expect(request.isForMainFrame, isTrue);
    expect(request.method, 'GET');
    expect(_header(request.headers, 'x-navigation-response'), '/missing');
    expect(response.statusCode, 404);
    expect(response.contentType, 'text/html');
    expect(response.contentEncoding, 'utf-8');
    expect(_header(response.headers, 'x-navigation-response'), '/missing');
    expect(response.data, isNull);
    expect(response.reasonPhrase, isNull);
  });

  testWidgets('Pigeon delivers same-document history updates in order', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer();
    final loaded = Completer<void>();
    final visited = <(WebUri?, bool?)>[];
    final history = Completer<void>();
    final start = WebUri('$origin/history');
    final pushed = WebUri('$origin/pushed');
    final replaced = WebUri('$origin/replaced');
    final view = await _openWebView(
      onLoadStop: (url) {
        if (url == start && !loaded.isCompleted) loaded.complete();
      },
      onUpdateVisitedHistory: (url, isReload) {
        if (url == pushed || url == replaced) visited.add((url, isReload));
        if (url == replaced && !history.isCompleted) history.complete();
      },
    );

    await view.loadUrl(urlRequest: URLRequest(url: start));
    await loaded.future.timeout(_timeout);
    await view.evaluateJavascript(
      source: '''
        history.pushState(null, '', '/pushed');
        history.replaceState(null, '', '/replaced');
      ''',
    );
    await history.future.timeout(_timeout);

    expect(visited, [(pushed, null), (replaced, null)]);
    expect(await view.getUrl(), replaced);
  });

  testWidgets('Pigeon sends the redirect before commit and stop', (
    tester,
  ) async {
    final (origin, requests) = await _navigationServer(
      redirects: {'/redirect': '/destination'},
    );
    final destination = WebUri('$origin/destination');
    final loaded = Completer<void>();
    final events = <String>[];
    final view = IOSHeadlessInAppWebView(
      IOSHeadlessInAppWebViewCreationParams(
        initialUrlRequest: URLRequest(url: WebUri('$origin/redirect')),
        onLoadStart: (_, _) => events.add('start'),
        onDidReceiveServerRedirectForProvisionalNavigation: (_) =>
            events.add('redirect'),
        onPageCommitVisible: (_, url) => events.add('commit:${url?.path}'),
        onLoadStop: (_, url) {
          events.add('stop:${url?.path}');
          if (url == destination && !loaded.isCompleted) loaded.complete();
        },
      ),
    );
    addTearDown(view.dispose);
    await view.run();
    await loaded.future.timeout(_timeout);

    expect(requests, ['/redirect', '/destination']);
    expect(events, [
      'start',
      'redirect',
      'commit:/destination',
      'stop:/destination',
    ]);
  });

  testWidgets('Pigeon preserves HTTP request headers and POST bytes', (
    tester,
  ) async {
    final received =
        <
          String,
          ({String method, String? header, String? mime, List<int> body})
        >{};
    final (origin, _) = await _navigationServer(
      onRequest: (request) async {
        received[request.uri.path] = (
          method: request.method,
          header: request.headers.value('x-navigation-request'),
          mime: request.headers.contentType?.mimeType,
          body: await request.expand((chunk) => chunk).toList(),
        );
      },
    );
    final (view, load) = await _openNavigationFixture();
    final body = Uint8List.fromList([0, 127, 128, 255]);
    final requestUrl = await load(
      () => view.loadUrl(
        urlRequest: URLRequest(
          url: WebUri('$origin/request'),
          method: 'POST',
          body: body,
          headers: {'X-Navigation-Request': 'pigeon'},
        ),
      ),
    );
    expect(requestUrl?.path, '/request');
    final request = received['/request']!;
    expect(request.method, 'POST');
    expect(request.header, 'pigeon');
    expect(request.body, body);

    final form = Uint8List.fromList(utf8.encode('query=Ol%C3%A1+Pigeon&n=1'));
    final postUrl = await load(
      () => view.postUrl(url: WebUri('$origin/form'), postData: form),
    );
    expect(postUrl?.path, '/form');
    final post = received['/form']!;
    expect(post.method, 'POST');
    expect(post.mime, 'application/x-www-form-urlencoded');
    expect(post.body, form);
  });

  testWidgets('Pigeon loads data and simulated responses inside WebKit', (
    tester,
  ) async {
    final (origin, requests) = await _navigationServer();
    final (view, load) = await _openNavigationFixture();
    final dataUrl = '$origin/inline';
    await load(
      () => view.loadData(
        data: '<!doctype html><title>Olá, Pigeon</title><p>Dados da página</p>',
        mimeType: 'text/html',
        encoding: 'utf-8',
        baseUrl: WebUri(dataUrl),
      ),
    );
    expect(await view.getTitle(), 'Olá, Pigeon');
    expect(await view.evaluateJavascript(source: 'document.baseURI'), dataUrl);

    final htmlUrl = WebUri('$origin/simulated-html');
    await load(
      () => view.loadSimulatedRequest(
        urlRequest: URLRequest(url: htmlUrl),
        data: Uint8List.fromList(
          utf8.encode('<!doctype html><title>HTML simulada</title>'),
        ),
      ),
    );
    expect(await view.getUrl(), htmlUrl);
    expect(await view.getTitle(), 'HTML simulada');

    const plainText = '<b>Olá</b>';
    final bytes = Uint8List.fromList(latin1.encode(plainText));
    final responseUrl = WebUri('$origin/simulated-response');
    await load(
      () => view.loadSimulatedRequest(
        urlRequest: URLRequest(url: responseUrl),
        data: bytes,
        urlResponse: URLResponse(
          url: responseUrl,
          mimeType: 'text/plain',
          expectedContentLength: bytes.length,
          textEncodingName: 'iso-8859-1',
        ),
      ),
    );
    expect(await view.getUrl(), responseUrl);
    expect(
      await view.evaluateJavascript(source: 'document.contentType'),
      'text/plain',
    );
    expect(
      await view.evaluateJavascript(source: 'document.body.innerText'),
      plainText,
    );
    expect(requests, isEmpty);
  });

  testWidgets('Pigeon loads a bundled file and reports missing assets', (
    tester,
  ) async {
    final (view, load) = await _openNavigationFixture();
    const asset = 'integration_test/assets/navigation_page.html';
    const title = 'Pigeon navigation asset';
    final url = await load(() => view.loadFile(assetFilePath: asset));
    expect(url?.scheme, 'file');
    expect(url?.path, endsWith(asset));
    expect(await view.getTitle(), title);

    const missing = 'integration_test/assets/missing_navigation_page.html';
    await expectLater(
      view.loadFile(assetFilePath: missing),
      throwsA(
        _platformError('WebViewChannelDelegate').having(
          (error) => error.message,
          'message',
          '$missing asset file cannot be found!',
        ),
      ),
    );
    expect(await view.getTitle(), title);
  });

  testWidgets('Pigeon reports invalid URLs and leaves the document usable', (
    tester,
  ) async {
    final view = await _openWebView();
    final currentUrl = await view.getUrl();
    final invalid = WebUri('http://[', forceToStringRawValue: true);
    final bytes = Uint8List(0);

    for (final attempt in [
      () => view.postUrl(url: invalid, postData: bytes),
      () => view.loadData(data: '', baseUrl: invalid),
      () => view.loadSimulatedRequest(
        urlRequest: URLRequest(url: WebUri(_origin)),
        data: bytes,
        urlResponse: URLResponse(url: invalid, expectedContentLength: 0),
      ),
    ]) {
      await expectLater(attempt(), throwsA(_platformError('invalid_url')));
    }

    expect(await view.getUrl(), currentUrl);
    expect(await view.evaluateJavascript(source: '1 + 1'), 2);
  });

  testWidgets('Pigeon navigates native history and reloads the current page', (
    tester,
  ) async {
    final (origin, requests) = await _navigationServer(
      onRequest: (request) {
        request.response.headers.set('Cache-Control', 'no-store');
      },
    );
    final (view, load) = await _openNavigationFixture();
    for (final path in ['/first', '/second', '/third']) {
      final url = await load(
        () => view.loadUrl(urlRequest: URLRequest(url: WebUri('$origin$path'))),
      );
      expect(url?.path, path);
    }

    expect(await view.canGoBack(), isTrue);
    expect(await view.canGoForward(), isFalse);
    expect(await view.canGoBackOrForward(steps: -2), isTrue);
    expect(await view.canGoBackOrForward(steps: -10), isFalse);
    expect(await view.canGoBackOrForward(steps: 1), isFalse);

    expect((await load(view.goBack))?.path, '/second');
    expect(await view.canGoForward(), isTrue);
    expect((await load(view.goForward))?.path, '/third');
    expect((await load(() => view.goBackOrForward(steps: -2)))?.path, '/first');
    expect(await view.canGoBackOrForward(steps: 2), isTrue);
    expect((await load(() => view.goBackOrForward(steps: 2)))?.path, '/third');

    final previousLoads = requests.where((path) => path == '/third').length;
    expect((await load(view.reload))?.path, '/third');
    expect((await load(view.reloadFromOrigin))?.path, '/third');
    expect(
      requests.where((path) => path == '/third'),
      hasLength(previousLoads + 2),
    );
  });

  testWidgets('Pigeon reports and stops a pending page load', (tester) async {
    final started = Completer<void>();
    const heldPath = '/held-response';
    final (origin, _) = await _navigationServer(
      onRequest: (request) {
        if (request.uri.path == heldPath && !started.isCompleted) {
          started.complete();
        }
      },
      holdPaths: {heldPath},
    );
    final (view, load) = await _openNavigationFixture();
    expect(await view.isLoading(), isFalse);
    await view.loadUrl(urlRequest: URLRequest(url: WebUri('$origin$heldPath')));
    await started.future.timeout(_timeout);
    expect(await view.isLoading(), isTrue);
    expect(await view.getProgress(), inInclusiveRange(0, 100));

    await view.stopLoading();
    await _waitForIdle(view);
    expect(await view.isLoading(), isFalse);

    final recovered = await load(
      () => view.loadUrl(
        urlRequest: URLRequest(url: WebUri('$origin/recovered')),
      ),
    );
    expect(recovered?.path, '/recovered');
  });

  testWidgets('Pigeon returns page metadata and the ordered WebKit history', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer(
      redirects: {'/history-redirect': '/history-final'},
      titles: {
        '/history-first': 'First history entry',
        '/history-final': 'Redirected history entry',
        '/history-last': 'Last history entry',
      },
    );
    final first = WebUri('$origin/history-first');
    final redirect = WebUri('$origin/history-redirect');
    final destination = WebUri('$origin/history-final');
    final last = WebUri('$origin/history-last');
    final starts = <WebUri?>[];
    final (view, load) = await _openNavigationFixture(
      initialUrl: first,
      onLoadStart: starts.add,
    );

    starts.clear();
    expect(
      await load(() => view.loadUrl(urlRequest: URLRequest(url: redirect))),
      destination,
    );
    expect(starts, hasLength(1));
    expect(starts.single, isNotNull);
    expect(await view.getOriginalUrl(), starts.single);
    expect(await view.getUrl(), destination);
    expect(await view.getTitle(), 'Redirected history entry');
    expect(await view.getProgress(), 100);

    await load(() => view.loadUrl(urlRequest: URLRequest(url: last)));
    expect(await load(view.goBack), destination);
    final history = (await view.getCopyBackForwardList())!;
    expect(history.currentIndex, 1);
    final items = history.list!;
    expect(items.map((item) => item.url), [first, destination, last]);
    expect(items.map((item) => item.originalUrl), [first, redirect, last]);
    expect(items.map((item) => item.title), [
      'First history entry',
      'Redirected history entry',
      'Last history entry',
    ]);
    expect(items.map((item) => item.index), [0, 1, 2]);
    expect(items.map((item) => item.offset), [-1, 0, 1]);
    expect(items.map((item) => item.entryId), everyElement(isNull));
  });

  testWidgets('Pigeon restores WebKit state into another WebView', (
    tester,
  ) async {
    final (origin, _) = await _navigationServer();
    final pages = [
      WebUri('$origin/state-first'),
      WebUri('$origin/state-current'),
      WebUri('$origin/state-last'),
    ];
    final (source, load) = await _openNavigationFixture(
      initialUrl: pages.first,
    );
    for (final url in pages.skip(1)) {
      await load(() => source.loadUrl(urlRequest: URLRequest(url: url)));
    }
    final currentUrl = pages[1];
    expect(await load(source.goBack), currentUrl);

    final state = await source.saveState();
    expect(state, isNotNull);
    expect(state, isNotEmpty);

    final previousUrl = WebUri('$origin/state-unrelated');
    final destination = await _openWebView(initialUrl: previousUrl);
    expect(await destination.getUrl(), previousUrl);
    expect(await destination.restoreState(null), isFalse);
    expect(await destination.restoreState(Uint8List(0)), isFalse);
    expect(await destination.getUrl(), previousUrl);

    expect(await destination.restoreState(state), isTrue);
    final timer = Stopwatch()..start();
    WebHistory? restored;
    WebUri? restoredUrl;
    do {
      restored = await destination.getCopyBackForwardList();
      restoredUrl = await destination.getUrl();
      if (restoredUrl == currentUrl &&
          restored?.currentIndex == 1 &&
          restored?.list?.length == pages.length) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 25));
    } while (timer.elapsed < _timeout);

    expect(restoredUrl, currentUrl);
    expect(restored?.currentIndex, 1);
    expect(restored?.list?.map((item) => item.url), pages);
    expect(restored?.list?.map((item) => item.offset), [-1, 0, 1]);
    expect(await destination.canGoBack(), isTrue);
    expect(await destination.canGoForward(), isTrue);
  });

  testWidgets(
    'Pigeon preserves omitted WebView settings and rejects incognito changes',
    (tester) async {
      const originRule = r'https://portal\.example';
      final view = await _openWebView(
        settings: InAppWebViewSettings(
          javaScriptBridgeEnabled: false,
          javaScriptBridgeForMainFrameOnly: true,
          javaScriptBridgeOriginAllowList: {originRule},
          javaScriptHandlersForMainFrameOnly: true,
          javaScriptHandlersOriginAllowList: {originRule},
          pluginScriptsForMainFrameOnly: true,
          pluginScriptsOriginAllowList: {originRule},
        ),
      );

      await view.setSettings(
        settings: InAppWebViewSettings.fromMap({
          'alpha': 0.75,
          'isUserInteractionEnabled': false,
        })!,
      );

      final settings = (await view.getSettings())!;
      expect(settings.alpha, 0.75);
      expect(settings.isUserInteractionEnabled, isFalse);
      expect(settings.javaScriptBridgeEnabled, isFalse);
      expect(settings.javaScriptBridgeForMainFrameOnly, isTrue);
      expect(settings.javaScriptBridgeOriginAllowList, {originRule});
      expect(settings.javaScriptHandlersForMainFrameOnly, isTrue);
      expect(settings.javaScriptHandlersOriginAllowList, {originRule});
      expect(settings.pluginScriptsForMainFrameOnly, isTrue);
      expect(settings.pluginScriptsOriginAllowList, {originRule});

      await expectLater(
        view.setSettings(
          settings: InAppWebViewSettings.fromMap({'incognito': true})!,
        ),
        throwsA(
          _platformError(
            'invalid_settings',
          ).having((error) => error.message, 'message', contains('incognito')),
        ),
      );
      final afterError = (await view.getSettings())!;
      expect(afterError.incognito, isFalse);
      expect(afterError.isUserInteractionEnabled, isFalse);
    },
  );

  testWidgets('Pigeon reads and updates settings on the InAppBrowser channel', (
    tester,
  ) async {
    final events = _ConfigurationBrowserEvents();
    final browser = IOSInAppBrowser(const IOSInAppBrowserCreationParams())
      ..eventHandler = events;
    addTearDown(() async {
      if (events.created.isCompleted && browser.isOpened()) {
        await browser.close().timeout(_timeout);
        await events.closed.future.timeout(_timeout);
      }
    });
    await browser.openData(
      data: '<!doctype html><title>Pigeon browser configuration</title>',
      settings: InAppBrowserClassSettings(
        browserSettings: InAppBrowserSettings(
          hidden: true,
          closeButtonCaption: 'Close fixture',
        ),
      ),
    );
    await events.created.future.timeout(_timeout);
    final settings = (await browser.getSettings())!;
    expect(settings.browserSettings.closeButtonCaption, 'Close fixture');

    settings.browserSettings.hidden = true;
    settings.browserSettings.closeButtonCaption = 'Close Pigeon fixture';
    settings.browserSettings.hideProgressBar = true;
    settings.webViewSettings.isUserInteractionEnabled = false;
    await browser.setSettings(settings: settings);

    final updated = (await browser.getSettings())!;
    expect(updated.browserSettings.closeButtonCaption, 'Close Pigeon fixture');
    expect(updated.browserSettings.hideProgressBar, isTrue);
    expect(updated.webViewSettings.isUserInteractionEnabled, isFalse);
  });

  testWidgets('InAppBrowser shows, hides, and closes through Pigeon', (
    tester,
  ) async {
    final events = _ConfigurationBrowserEvents();
    final browser = IOSInAppBrowser(const IOSInAppBrowserCreationParams())
      ..eventHandler = events;
    addTearDown(() async {
      if (browser.isOpened()) await browser.close().timeout(_timeout);
    });
    await browser.openData(
      data: '<title>Browser visibility fixture</title>',
      settings: _hiddenBrowserSettings(),
    );
    await events.created.future.timeout(_timeout);
    expect(await browser.isHidden(), isTrue);
    await browser.show().timeout(_timeout);
    expect(await browser.isHidden(), isFalse);
    await browser.show().timeout(_timeout);
    await browser.hide().timeout(_timeout);
    expect(await browser.isHidden(), isTrue);
    await browser.hide().timeout(_timeout);
    expect(events.exitCount, 0);
    await browser.show().timeout(_timeout);
    await browser.close().timeout(_timeout);
    expect(browser.isOpened(), isFalse);
    expect(browser.webViewController, isNull);
    expect(events.createdCount, 1);
    expect(events.exitCount, 1);
  });

  testWidgets(
    'InAppBrowser opens a URL and can reopen a bundled file through Pigeon',
    (tester) async {
      final received = Completer<(String, String?, List<int>)>();
      final (origin, _) = await _navigationServer(
        titles: {'/browser': 'Browser URL fixture'},
        onRequest: (request) async {
          if (request.uri.path != '/browser') return;
          received.complete((
            request.method,
            request.headers.value('x-browser'),
            await request.expand((c) => c).toList(),
          ));
        },
      );
      final events = _ConfigurationBrowserEvents();
      final browser = IOSInAppBrowser(const IOSInAppBrowserCreationParams())
        ..eventHandler = events;
      addTearDown(() async {
        if (browser.isOpened()) await browser.close().timeout(_timeout);
      });
      final body = Uint8List.fromList([0, 127, 128, 255]);
      await browser.openUrlRequest(
        urlRequest: URLRequest(
          url: WebUri('$origin/browser'),
          method: 'POST',
          headers: {'X-Browser': 'pigeon'},
          body: body,
        ),
        settings: _hiddenBrowserSettings(),
      );
      final (method, header, receivedBody) = await received.future.timeout(
        _timeout,
      );
      expect(method, 'POST');
      expect(header, 'pigeon');
      expect(receivedBody, body);
      await _expectViewportState(
        () async => browser.webViewController?.getTitle(),
        'Browser URL fixture',
      );
      await browser.close().timeout(_timeout);

      const asset = 'integration_test/assets/navigation_page.html';
      await browser.openFile(
        assetFilePath: asset,
        settings: _hiddenBrowserSettings(),
      );
      await _expectViewportState(
        () async => browser.webViewController?.getTitle(),
        'Pigeon navigation asset',
      );
      expect((await browser.webViewController?.getUrl())?.scheme, 'file');
      expect(events.createdCount, 2);
      await browser.close().timeout(_timeout);
      expect(events.exitCount, 2);
    },
  );

  testWidgets('InAppBrowser keeps menu callbacks isolated by browser ID', (
    tester,
  ) async {
    const menuId = 9007199254740993;
    const codec = pigeon.InAppBrowserFlutterApi.pigeonChannelCodec;
    final clicks = <String>[];
    final browsers = <IOSInAppBrowser>[];
    for (final name in ['first', 'second']) {
      final events = _ConfigurationBrowserEvents();
      final browser = IOSInAppBrowser(const IOSInAppBrowserCreationParams())
        ..eventHandler = events
        ..addMenuItem(
          InAppBrowserMenuItem(
            id: menuId,
            title: name,
            onClick: () => clicks.add(name),
          ),
        );
      browsers.add(browser);
      addTearDown(() async {
        if (browser.isOpened()) await browser.close().timeout(_timeout);
      });
      await browser.openData(
        data: '<title>$name</title>',
        settings: _hiddenBrowserSettings(),
      );
      await events.created.future.timeout(_timeout);
    }
    Future<void> deliverMenuClick(IOSInAppBrowser browser) async {
      final reply = await tester.binding.defaultBinaryMessenger
          .handlePlatformMessage(
            'dev.flutter.pigeon.flutter_inappwebview_ios.InAppBrowserFlutterApi.onMenuItemClicked'
            '.com.pichillilorenzo/flutter_inappbrowser_${browser.id}',
            codec.encodeMessage([menuId]),
            null,
          );
      expect(codec.decodeMessage(reply), isEmpty);
    }

    await deliverMenuClick(browsers.last);
    await deliverMenuClick(browsers.first);
    expect(clicks, ['second', 'first']);
  });

  testWidgets('InAppBrowser reports unsupported system URLs through Pigeon', (
    tester,
  ) async {
    final browser = IOSInAppBrowser.static();
    await expectLater(
      browser.openWithSystemBrowser(
        url: WebUri('pigeon-inappbrowser-fixture://unsupported'),
      ),
      throwsA(_platformError('InAppBrowserManager')),
    );
  });

  testWidgets(
    'Pigeon opens, loads, closes, and reopens the native Safari browser',
    (tester) async {
      final (origin, requests) = await _navigationServer(
        redirects: {'/safari-start': '/safari-destination'},
        titles: {'/safari-destination': 'Safari Pigeon fixture'},
      );
      final events = _SafariTestEvents();
      final browser = IOSChromeSafariBrowser(
        const IOSChromeSafariBrowserCreationParams(),
      )..eventHandler = events;
      addTearDown(() async {
        if (browser.isOpened()) await browser.close().timeout(_timeout);
      });
      final host = pigeon.SafariBrowserHostApi(
        messageChannelSuffix:
            'com.pichillilorenzo/flutter_chromesafaribrowser_${browser.id}',
      );
      const menuId = 9007199254740993;
      final actions = <(WebUri?, String)>[];
      browser.addMenuItem(
        ChromeSafariBrowserMenuItem(
          id: menuId,
          label: 'Safari action',
          onClick: (url, title) => actions.add((url, title)),
        ),
      );
      final start = WebUri('$origin/safari-start');
      final destination = WebUri('$origin/safari-destination');
      expect(await browser.isAvailable(), isTrue);

      await browser.open(url: start).timeout(_timeout);
      expect(browser.isOpened(), isTrue);
      await _expectViewportState(() async => events.openCount, 1);
      await _expectViewportState(() async => events.loads, [true]);
      expect(
        requests,
        containsAllInOrder(['/safari-start', '/safari-destination']),
      );
      expect(events.redirects, [destination]);

      const codec = pigeon.SafariBrowserFlutterApi.pigeonChannelCodec;
      final reply = await tester.binding.defaultBinaryMessenger
          .handlePlatformMessage(
            'dev.flutter.pigeon.flutter_inappwebview_ios.SafariBrowserFlutterApi.onItemActionPerform'
            '.com.pichillilorenzo/flutter_chromesafaribrowser_${browser.id}',
            codec.encodeMessage([menuId, destination.toString(), null]),
            null,
          );
      expect(codec.decodeMessage(reply), isEmpty);
      expect(actions, [(destination, '')]);

      await Future.wait([browser.close(), browser.close()]).timeout(_timeout);
      expect(events.closeCount, 1);
      expect(browser.isOpened(), isFalse);
      await expectLater(host.close(), throwsA(_platformError('channel-error')));

      final reopened = browser.open(url: destination);
      final closedAgain = browser.close();
      await Future.wait([reopened, closedAgain]).timeout(_timeout);
      expect(events.openCount, 2);
      expect(events.closeCount, 2);
      expect(browser.isOpened(), isFalse);
    },
  );

  testWidgets(
    'Pigeon returns and invalidates a native Safari prewarming token',
    (tester) async {
      final (origin, _) = await _navigationServer();
      final browser = IOSChromeSafariBrowser.static();
      final token = await browser.prewarmConnections([WebUri(origin)]);
      expect(token?.id, isNotEmpty);
      await browser.invalidatePrewarmingToken(token!);
      await browser.invalidatePrewarmingToken(token);
    },
  );

  testWidgets('Pigeon returns the native web authentication callback', (
    tester,
  ) async {
    const scheme = 'pigeon-auth-fixture';
    const callback = '$scheme://callback?code=fixture-code&state=fixture-state';
    final (origin, requests) = await _navigationServer(
      redirects: {'/authenticate': callback},
    );
    final completed = Completer<(WebUri?, WebAuthenticationSessionError?)>();
    final manager = IOSWebAuthenticationSession.static();
    expect(await manager.isAvailable(), isTrue);
    final session = await manager.create(
      url: WebUri('$origin/authenticate'),
      callbackURLScheme: scheme,
      initialSettings: WebAuthenticationSessionSettings(
        prefersEphemeralWebBrowserSession: true,
      ),
      onComplete: (url, error) async => completed.complete((url, error)),
    );
    addTearDown(session.dispose);

    expect(await session.canStart(), isTrue);
    expect(await session.start(), isTrue);
    expect(await session.canStart(), isFalse);
    expect(await completed.future.timeout(_timeout), (WebUri(callback), null));
    expect(requests, contains('/authenticate'));
    expect(await session.start(), isFalse);
  });

  testWidgets(
    'Pigeon cancels a native web authentication session once and disposes its channels',
    (tester) async {
      final requested = Completer<void>();
      final (origin, _) = await _navigationServer(
        titles: {'/pending-authentication': 'Pending authentication fixture'},
        onRequest: (request) {
          if (request.uri.path == '/pending-authentication' &&
              !requested.isCompleted) {
            requested.complete();
          }
        },
      );
      final results = <(WebUri?, WebAuthenticationSessionError?)>[];
      final completed = Completer<void>();
      final session = await IOSWebAuthenticationSession.static().create(
        url: WebUri('$origin/pending-authentication'),
        callbackURLScheme: 'pigeon-auth-fixture',
        initialSettings: WebAuthenticationSessionSettings(
          prefersEphemeralWebBrowserSession: true,
        ),
        onComplete: (url, error) async {
          results.add((url, error));
          if (!completed.isCompleted) completed.complete();
        },
      );
      addTearDown(session.dispose);
      expect(await session.start(), isTrue);
      await requested.future.timeout(_timeout);

      await Future.wait([session.cancel(), session.cancel()]);
      await completed.future.timeout(_timeout);
      expect(results, [(null, WebAuthenticationSessionError.CANCELED_LOGIN)]);
      expect(await session.canStart(), isFalse);
      expect(await session.start(), isFalse);

      await Future.wait([session.dispose(), session.dispose()]);
      expect(await session.canStart(), isFalse);
      final suffix =
          'com.pichillilorenzo/flutter_webauthenticationsession_${session.id}';
      final host = pigeon.WebAuthenticationSessionHostApi(
        messageChannelSuffix: suffix,
      );
      await expectLater(
        host.canStart(),
        throwsA(_platformError('channel-error')),
      );
      final reply = await tester.binding.defaultBinaryMessenger
          .handlePlatformMessage(
            'dev.flutter.pigeon.flutter_inappwebview_ios.WebAuthenticationSessionFlutterApi.onComplete.$suffix',
            null,
            null,
          );
      expect(reply, isNull);
      expect(results, hasLength(1));
    },
  );

  testWidgets('Pigeon applies inline CSS and keeps its source literal', (
    tester,
  ) async {
    final view = await _openWebView();
    const source = r'''/* Pigeon inline: quotes ' ", path \ and 100% */
html { --pigeon-inline: inline-applied; }''';

    await view.injectCSSCode(source: source);

    final observation = await _awaitCssObservation(view, '''
      (() => {
        const style = Array.from(document.querySelectorAll('style'))
          .find((node) => node.textContent.includes('--pigeon-inline'));
        if (!style) return null;
        const value = getComputedStyle(document.documentElement)
          .getPropertyValue('--pigeon-inline').trim();
        return value ? JSON.stringify([style.textContent, value]) : null;
      })()
    ''');
    expect(jsonDecode(observation), [source, 'inline-applied']);
  });

  testWidgets('Pigeon applies a local CSS file and preserves link attributes', (
    tester,
  ) async {
    const path = '/pigeon-theme.css';
    final (origin, requests) = await _navigationServer(
      stylesheets: {path: 'html { --pigeon-file: file-applied; }'},
    );
    final view = await _openWebView(initialUrl: WebUri('$origin/css-fixture'));
    const id = r'''Pigeon \ style ' " 100%''';
    const title = r'''Tema \ "Pigeon" ' 100%''';
    final stylesheet = WebUri('$origin$path');

    await view.injectCSSFileFromUrl(
      urlFile: stylesheet,
      cssLinkHtmlTagAttributes: CSSLinkHtmlTagAttributes(
        id: id,
        media: 'all',
        title: title,
        referrerPolicy: ReferrerPolicy.NO_REFERRER,
      ),
    );
    final observation = await _awaitCssObservation(view, '''
      (() => {
        const link = document.getElementById(${jsonEncode(id)});
        if (!link) return null;
        const value = getComputedStyle(document.documentElement)
          .getPropertyValue('--pigeon-file').trim();
        return value ? JSON.stringify([
          link.id, link.media, link.title, link.referrerPolicy, link.rel,
          link.disabled, link.href, value,
        ]) : null;
      })()
    ''');
    expect(jsonDecode(observation), [
      id,
      'all',
      title,
      'no-referrer',
      'stylesheet',
      false,
      stylesheet.toString(),
      'file-applied',
    ]);
    expect(requests, contains(path));

    await view.injectCSSFileFromUrl(
      urlFile: stylesheet,
      cssLinkHtmlTagAttributes: CSSLinkHtmlTagAttributes(
        id: 'alternate-theme',
        title: 'Alternate theme',
        alternate: true,
        disabled: true,
      ),
    );
    final alternate = await _awaitCssObservation(view, '''
      (() => {
        const link = document.getElementById('alternate-theme');
        return link ? JSON.stringify([link.rel, link.disabled, link.title]) : null;
      })()
    ''');
    expect(jsonDecode(alternate), [
      'alternate stylesheet',
      true,
      'Alternate theme',
    ]);
  });

  testWidgets('Pigeon isolates long-press and fullscreen events by WebView', (
    tester,
  ) async {
    final events = <Object>[];
    final first = await _openWebView(
      onLongPressHitTestResult: (hit) =>
          events.add(('first', hit.type, hit.extra)),
      onEnterFullscreen: () => events.add('first entered'),
      onExitFullscreen: () => events.add('first exited'),
    );
    final second = await _openWebView(
      onLongPressHitTestResult: (hit) =>
          events.add(('second', hit.type, hit.extra)),
      onEnterFullscreen: () => events.add('second entered'),
      onExitFullscreen: () => events.add('second exited'),
    );

    const anchor = 'https://portal.example/ação?x=1&y=2';
    await _deliverInterfaceEvent(tester, first, 'onLongPressHitTestResult', [
      pigeon.WebViewHitTestResult(type: 7, extra: anchor),
    ]);
    await _deliverInterfaceEvent(tester, second, 'onLongPressHitTestResult', [
      pigeon.WebViewHitTestResult(type: 0),
    ]);
    await _deliverInterfaceEvent(tester, first, 'onEnterFullscreen');
    await _deliverInterfaceEvent(tester, second, 'onEnterFullscreen');
    await _deliverInterfaceEvent(tester, first, 'onExitFullscreen');
    await _deliverInterfaceEvent(tester, second, 'onExitFullscreen');

    expect(events, [
      ('first', InAppWebViewHitTestResultType.SRC_ANCHOR_TYPE, anchor),
      ('second', InAppWebViewHitTestResultType.UNKNOWN_TYPE, null),
      'first entered',
      'second entered',
      'first exited',
      'second exited',
    ]);
  });

  testWidgets('Pigeon preserves context menu IDs and callback order', (
    tester,
  ) async {
    final callbacks = <Object>[];
    final clicked = <ContextMenuItem>[];
    final integerItem = ContextMenuItem(
      id: 7,
      title: 'Numeric action',
      action: () => callbacks.add('numeric action'),
    );
    final stringItem = ContextMenuItem(
      id: '7',
      title: 'Text action',
      action: () => callbacks.add('text action'),
    );
    final view = await _openWebView(
      contextMenu: ContextMenu(
        menuItems: [integerItem, stringItem],
        onCreateContextMenu: (hit) => callbacks.add((hit.type, hit.extra)),
        onHideContextMenu: () => callbacks.add('menu hidden'),
        onContextMenuActionItemClicked: (item) {
          clicked.add(item);
          callbacks.add(('clicked', item.id, item.title));
        },
      ),
    );

    const image = 'https://portal.example/imagem.png';
    await _deliverInterfaceEvent(tester, view, 'onCreateContextMenu', [
      pigeon.WebViewHitTestResult(type: 5, extra: image),
    ]);
    await _deliverInterfaceEvent(
      tester,
      view,
      'onContextMenuActionItemClicked',
      [pigeon.WebViewContextMenuIntegerId(value: 7), 'Native numeric action'],
    );
    await _deliverInterfaceEvent(
      tester,
      view,
      'onContextMenuActionItemClicked',
      [pigeon.WebViewContextMenuStringId(value: '7'), 'Native text action'],
    );
    await _deliverInterfaceEvent(
      tester,
      view,
      'onContextMenuActionItemClicked',
      [pigeon.WebViewContextMenuStringId(value: '9911111212158'), 'copy:'],
    );
    await _deliverInterfaceEvent(tester, view, 'onHideContextMenu');

    expect(callbacks, [
      (InAppWebViewHitTestResultType.IMAGE_TYPE, image),
      'numeric action',
      ('clicked', 7, 'Numeric action'),
      'text action',
      ('clicked', '7', 'Text action'),
      ('clicked', '9911111212158', 'copy:'),
      'menu hidden',
    ]);
    expect(clicked[0], same(integerItem));
    expect(clicked[1], same(stringItem));
    expect(clicked[2].action, isNull);
  });

  testWidgets('Pigeon scrolls and measures the native iOS viewport', (
    tester,
  ) async {
    const size = Size(320, 300);
    final compact = await _openWebView(
      initialSize: size,
      initialHtml: _viewportPage(width: 100, height: 100),
    );
    await _expectViewportState(
      () async => (
        await compact.canScrollHorizontally(),
        await compact.canScrollVertically(),
      ),
      (false, false),
    );

    final scrollOffsets = <(int, int)>[];
    final overScrolls = <(int, int, bool, bool)>[];
    final contentSizes = <(Size, Size)>[];
    final view = await _openWebView(
      initialSize: size,
      initialHtml: _viewportPage(width: 800, height: 1000),
      onScrollChanged: (x, y) => scrollOffsets.add((x, y)),
      onOverScrolled: (x, y, clampedX, clampedY) =>
          overScrolls.add((x, y, clampedX, clampedY)),
      onContentSizeChanged: (oldSize, newSize) =>
          contentSizes.add((oldSize, newSize)),
    );
    await _expectViewportState(
      () async => (await view.getContentWidth(), await view.getContentHeight()),
      isA<(int?, int?)>()
          .having((size) => size.$1, 'width', closeTo(800, 1))
          .having((size) => size.$2, 'height', closeTo(1000, 1)),
    );
    expect(await view.canScrollHorizontally(), isTrue);
    expect(await view.canScrollVertically(), isTrue);

    Future<(int?, int?)> readOffset() async =>
        (await view.getScrollX(), await view.getScrollY());
    await view.scrollTo(x: 90, y: 130, animated: false);
    await _expectViewportState(readOffset, (90, 130));
    await _expectViewportState(() async => scrollOffsets, contains((90, 130)));
    await view.scrollBy(x: -30, y: 40, animated: true);
    await _expectViewportState(readOffset, (60, 170));
    await _expectViewportState(() async => scrollOffsets, contains((60, 170)));

    await view.scrollTo(x: -90, y: 120, animated: false);
    await _expectViewportState(
      () async => overScrolls,
      contains((-90, 120, true, false)),
    );
    await view.scrollTo(x: 90, y: -120, animated: false);
    await _expectViewportState(
      () async => overScrolls,
      contains((90, -120, false, true)),
    );

    await view.evaluateJavascript(
      source: '''
      const content = document.getElementById('viewport-content');
      content.style.width = '920px';
      content.style.height = '1150px';
    ''',
    );
    await _expectViewportState(
      () async => contentSizes,
      contains((const Size(800, 1000), const Size(920, 1150))),
    );
  });

  testWidgets('Pigeon changes the iOS zoom scale and rejects invalid factors', (
    tester,
  ) async {
    final zoomChanges = <(double, double)>[];
    final view = await _openWebView(
      initialSize: const Size(320, 300),
      initialHtml: _viewportPage(width: 320, height: 600),
      settings: InAppWebViewSettings(minimumZoomScale: 1, maximumZoomScale: 3),
      onZoomScaleChanged: (oldScale, newScale) =>
          zoomChanges.add((oldScale, newScale)),
    );
    await _expectViewportState(view.getZoomScale, closeTo(1, 0.01));
    await view.zoomBy(zoomFactor: 1.5, animated: true);
    await _expectViewportState(view.getZoomScale, closeTo(1.5, 0.01));

    for (final factor in [0.0, -1.0, double.nan, double.infinity]) {
      await expectLater(
        view.zoomBy(zoomFactor: factor),
        throwsA(_platformError('invalid_zoom_factor')),
        reason: 'zoomFactor: $factor',
      );
    }
    expect(await view.getZoomScale(), closeTo(1.5, 0.01));

    await view.zoomBy(zoomFactor: 1.5);
    await _expectViewportState(view.getZoomScale, closeTo(2.25, 0.01));
    await _expectViewportState(
      () async => zoomChanges,
      contains(
        isA<(double, double)>()
            .having((change) => change.$1, 'old scale', closeTo(1.5, 0.01))
            .having((change) => change.$2, 'new scale', closeTo(2.25, 0.01)),
      ),
    );
  });

  testWidgets('Pigeon inspects the current page and its last touched link', (
    tester,
  ) async {
    const image =
        'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==';
    final view = await _openWebView(
      initialHtml:
          '''
<!doctype html>
<meta name="theme-color" content="#123456">
<p id="selected">Seleção iOS</p>
<a href="/next">Link<img id="image" src="$image"></a>
''',
    );
    final other = await _openWebView();
    expect(await view.requestFocusNodeHref(), isNull);
    expect(await view.requestImageRef(), isNull);
    await view.evaluateJavascript(
      source: '''
const range = document.createRange();
range.selectNodeContents(document.querySelector('#selected'));
window.getSelection().addRange(range);
document.querySelector('#image').dispatchEvent(new Event('touchstart', {bubbles: true}));
''',
    );
    expect(await view.getSelectedText(), 'Seleção iOS');
    expect(await other.getSelectedText(), isEmpty);
    final node = await view.requestFocusNodeHref();
    expect(node?.url, WebUri('$_origin/next'));
    expect(node?.title, 'Link');
    expect(node?.src, image);
    expect((await view.requestImageRef())?.url, WebUri(image));
    expect(await other.requestImageRef(), isNull);
    expect(
      (await view.getHitTestResult())?.type,
      InAppWebViewHitTestResultType.UNKNOWN_TYPE,
    );
    expect((await view.getMetaThemeColor())?.toARGB32(), 0xff123456);
    expect(await view.isInFullscreen(), isFalse);
    expect(await view.isSecureContext(), isTrue);
    expect(await view.getCertificate(), isNull);
  });

  testWidgets('Pigeon returns native screenshot, PDF and web archive bytes', (
    tester,
  ) async {
    final view = await _openWebView(
      initialSize: const Size(320, 300),
      initialHtml: '<p>Pigeon export fixture</p>',
    );
    final rect = InAppWebViewRect(x: 0, y: 0, width: 80, height: 60);
    final screenshot = await view.takeScreenshot(
      screenshotConfiguration: ScreenshotConfiguration(
        rect: rect,
        snapshotWidth: 40,
        afterScreenUpdates: false,
        compressFormat: CompressFormat.JPEG,
        quality: 80,
      ),
    );
    expect(screenshot?.take(3), [0xff, 0xd8, 0xff]);
    final pdf = await view.createPdf(
      pdfConfiguration: PDFConfiguration(rect: rect),
    );
    expect(pdf?.take(5), ascii.encode('%PDF-'));
    final archive = await view.createWebArchiveData();
    expect(archive, isNotEmpty);

    final directory = await Directory.systemTemp.createTemp('pigeon_archive_');
    addTearDown(() => directory.delete(recursive: true));
    final archivePath = '${directory.path}/fixture.webarchive';
    expect(await view.saveWebArchive(filePath: archivePath), archivePath);
    expect(await File(archivePath).length(), greaterThan(0));
    final automaticPath = await view.saveWebArchive(
      filePath: directory.path,
      autoname: true,
    );
    expect(automaticPath, endsWith('.webarchive'));
    expect(await File(automaticPath!).length(), greaterThan(0));
  });

  testWidgets('Pigeon controls focus, timers and media on iOS', (tester) async {
    final alerts = <String?>[];
    final view = await _openWebView(
      onJsAlert: (request) {
        alerts.add(request.message);
        return JsAlertResponse(handledByClient: true);
      },
    );
    await view.setContextMenu(
      ContextMenu(
        menuItems: [
          ContextMenuItem(id: 7, title: 'Numeric action'),
          ContextMenuItem(id: '7', title: 'Text action'),
        ],
      ),
    );
    await view.setContextMenu(null);
    await view.setInputMethodEnabled(false);
    expect(await view.requestFocus(), isA<bool>());
    await view.hideInputMethod();
    await view.clearFocus();
    await view.setInputMethodEnabled(true);
    await view.pauseTimers();
    await view.resumeTimers();
    expect(await view.evaluateJavascript(source: '2 + 2').timeout(_timeout), 4);
    expect(alerts, isEmpty);

    await view.pauseAllMediaPlayback();
    await view.setAllMediaPlaybackSuspended(suspended: true);
    await view.setAllMediaPlaybackSuspended(suspended: false);
    await view.closeAllMediaPresentations();
    expect(await view.requestMediaPlaybackState(), MediaPlaybackState.NONE);
    await view.setCameraCaptureState(state: MediaCaptureState.NONE);
    await view.setMicrophoneCaptureState(state: MediaCaptureState.NONE);
    expect(await view.getCameraCaptureState(), MediaCaptureState.NONE);
    expect(await view.getMicrophoneCaptureState(), MediaCaptureState.NONE);
  });

  testWidgets('Pigeon serves the static WebView commands without an instance', (
    tester,
  ) async {
    final manager = IOSInAppWebViewController.static();
    final agents = await Future.wait([
      manager.getDefaultUserAgent(),
      manager.getDefaultUserAgent(),
    ]);
    expect(agents.first, contains('AppleWebKit'));
    expect(agents.last, agents.first);
    expect(await manager.handlesURLScheme('https'), isTrue);
    expect(await manager.handlesURLScheme('pigeon-fixture'), isFalse);
    await manager.clearAllCache(includeDiskFiles: false);
  });

  testWidgets('Pigeon runs, resizes, and disposes a headless WebView', (
    tester,
  ) async {
    late final IOSHeadlessInAppWebView headless;
    final initialSize = Completer<Size?>();
    var created = 0;
    headless = IOSHeadlessInAppWebView(
      IOSHeadlessInAppWebViewCreationParams(
        initialSize: const Size(180, 140),
        onWebViewCreated: (_) {
          created++;
          if (!initialSize.isCompleted) {
            initialSize.complete(headless.getSize());
          }
        },
      ),
    );
    addTearDown(headless.dispose);
    final suffix =
        'com.pichillilorenzo/flutter_headless_inappwebview_${headless.id}';
    final host = pigeon.HeadlessWebViewHostApi(messageChannelSuffix: suffix);
    await Future.wait([headless.run(), headless.run()]).timeout(_timeout);
    expect(headless.isRunning(), isTrue);
    expect(await initialSize.future.timeout(_timeout), const Size(180, 140));
    expect(created, 1);

    await headless.setSize(const Size(220, 175));
    expect(await headless.getSize(), const Size(220, 175));
    await headless.setSize(const Size(-1, 150));
    final screenWidth = (await headless.getSize())!.width;
    expect(screenWidth, greaterThan(0));
    expect(await headless.getSize(), Size(screenWidth, 150));

    await Future.wait([headless.dispose(), headless.dispose()])
        .timeout(_timeout);
    expect(headless.isRunning(), isFalse);
    expect(headless.webViewController, isNull);
    expect(await headless.getSize(), isNull);
    await expectLater(host.getSize(), throwsA(_platformError('channel-error')));

    final run = headless.run();
    final dispose = headless.dispose();
    await Future.wait([run, dispose]).timeout(_timeout);
    expect(headless.isRunning(), isFalse);
    expect(created, 2);
    await expectLater(host.getSize(), throwsA(_platformError('channel-error')));
  });

  testWidgets('Pigeon transfers the same headless WebView to a visible widget', (
    tester,
  ) async {
    final loaded = Completer<void>();
    var headlessCreations = 0;
    final headless = IOSHeadlessInAppWebView(
      IOSHeadlessInAppWebViewCreationParams(
        initialSize: const Size(180, 140),
        initialData: InAppWebViewInitialData(
          data:
              '<meta name="viewport" content="width=device-width, initial-scale=1">'
              '<title>Headless handoff</title><p>Same document after transfer.</p>',
          baseUrl: WebUri(_origin),
        ),
        onWebViewCreated: (_) => headlessCreations++,
        onLoadStop: (_, _) {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    );
    addTearDown(headless.dispose);
    final transferredId = headless.id;
    await headless.run();
    await loaded.future.timeout(_timeout);
    final original = headless.webViewController!;
    await original.evaluateJavascript(source: 'window.handoffState = 42;');
    original.addJavaScriptHandler(
      handlerName: 'handoff',
      callback: (JavaScriptHandlerFunctionData data) => 'Dart handler retained',
    );
    const callHandler =
        "return await window.flutter_inappwebview.callHandler('handoff');";
    expect(
      (await original.callAsyncJavaScript(functionBody: callHandler))?.value,
      'Dart handler retained',
    );
    expect(await original.evaluateJavascript(source: 'window.innerWidth'), 180);

    final visibleCreated = Completer<IOSInAppWebViewController>();
    final widget = IOSInAppWebViewWidget(
      IOSInAppWebViewWidgetCreationParams(
        headlessWebView: headless,
        layoutDirection: TextDirection.ltr,
        initialData: InAppWebViewInitialData(
          data: '<title>Unexpected reload</title>',
        ),
        onWebViewCreated: (controller) =>
            visibleCreated.complete(controller as IOSInAppWebViewController),
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 240,
            child: Builder(builder: widget.build),
          ),
        ),
      ),
    );
    final visible = await visibleCreated.future.timeout(_timeout);
    await tester.pumpAndSettle();
    expect(visible.getViewId(), transferredId);
    expect(await visible.getTitle(), 'Headless handoff');
    expect(await visible.evaluateJavascript(source: 'window.handoffState'), 42);
    expect(
      (await visible.callAsyncJavaScript(functionBody: callHandler))?.value,
      'Dart handler retained',
    );
    await _expectViewportState(
      () async => await visible.evaluateJavascript(source: 'window.innerWidth'),
      300,
    );
    expect(headlessCreations, 1);
    expect(headless.isRunning(), isFalse);
    expect(headless.webViewController, isNull);

    final headlessSuffix =
        'com.pichillilorenzo/flutter_headless_inappwebview_$transferredId';
    final oldHost = pigeon.HeadlessWebViewHostApi(
      messageChannelSuffix: headlessSuffix,
    );
    await expectLater(
      oldHost.getSize(),
      throwsA(_platformError('channel-error')),
    );
    final reply = await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'dev.flutter.pigeon.flutter_inappwebview_ios.HeadlessWebViewFlutterApi.onWebViewCreated.$headlessSuffix',
      null,
      null,
    );
    expect(reply, isNull);
    await headless.dispose();
    expect(await visible.getTitle(), 'Headless handoff');

    await headless.run();
    await _expectViewportState(() async => headlessCreations, 2);
    expect(headless.id, isNot(transferredId));
    expect(await visible.evaluateJavascript(source: 'window.handoffState'), 42);
    await headless.dispose();

    await tester.pumpWidget(const SizedBox.shrink());
    widget.dispose();
    final visibleHost = pigeon.WebViewOperationsHostApi(
      messageChannelSuffix:
          'com.pichillilorenzo/flutter_inappwebview_$transferredId',
    );
    await _expectViewportState(() async {
      try {
        await visibleHost.getSelectedText();
        return false;
      } on PlatformException catch (error) {
        if (error.code != 'channel-error') rethrow;
        return true;
      }
    }, isTrue);
  });

  testWidgets(
    'Pigeon removes the keep-alive WebView host channels on disposal',
    (tester) async {
      final manager = IOSInAppWebViewController.static();
      final keepAlive = InAppWebViewKeepAlive();
      addTearDown(() => manager.disposeKeepAlive(keepAlive));
      final loaded = Completer<void>();
      final widget = IOSInAppWebViewWidget(
        IOSInAppWebViewWidgetCreationParams(
          keepAlive: keepAlive,
          layoutDirection: TextDirection.ltr,
          initialData: InAppWebViewInitialData(
            data: '<p>Keep-alive fixture</p>',
          ),
          onLoadStop: (_, _) {
            if (!loaded.isCompleted) loaded.complete();
          },
        ),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(builder: widget.build),
        ),
      );
      await loaded.future.timeout(_timeout);
      final host = pigeon.WebViewOperationsHostApi(
        messageChannelSuffix:
            'com.pichillilorenzo/flutter_inappwebview_${keepAlive.id}',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      widget.dispose();
      expect(await host.getSelectedText(), isEmpty);

      await manager.disposeKeepAlive(keepAlive);
      await expectLater(
        host.getSelectedText(),
        throwsA(_platformError('channel-error')),
      );
    },
  );

  testWidgets('Pigeon routes active WebViews through a proxy and back direct', (
    tester,
  ) async {
    const proxyTitle = 'Local proxy route';
    const directTitle = 'Local direct route';
    final tls = SecurityContext()
      ..useCertificateChainBytes(ascii.encode(_loopbackCertificate))
      ..usePrivateKeyBytes(ascii.encode(_loopbackTestKey));
    final paths = {'regular', 'private', 'new-private'};
    Future<(String, List<String>)> openOrigin(String title) =>
        _navigationServer(
          tls: tls,
          titles: {for (final id in paths) '/route-$id': title},
          onRequest: (request) {
            request.response.headers.set(
              HttpHeaders.cacheControlHeader,
              'no-store',
            );
            request.response.persistentConnection = false;
          },
        );

    final (directOrigin, directRequests) = await openOrigin(directTitle);
    final (proxiedOrigin, proxyRequests) = await openOrigin(proxyTitle);
    final destination = Uri.parse(directOrigin).replace(host: 'localhost');
    final (port, tunnels) = await _proxyFixture(
      destination,
      Uri.parse(proxiedOrigin),
    );
    final controller = IOSInAppWebViewPlatform()
        .createPlatformProxyControllerStatic();
    addTearDown(controller.clearProxyOverride);

    Future<IOSInAppWebViewController> openView({required bool incognito}) =>
        _openWebView(
          settings: InAppWebViewSettings(incognito: incognito),
          onReceivedServerTrustAuthRequest: (challenge) =>
              ServerTrustAuthResponse(
                action: challenge.protectionSpace.host == destination.host
                    ? ServerTrustAuthResponseAction.PROCEED
                    : ServerTrustAuthResponseAction.CANCEL,
              ),
        );
    final existing = await openView(incognito: false);
    final existingPrivate = await openView(incognito: true);
    await controller.setProxyOverride(
      settings: ProxySettings(
        proxyRules: [
          ProxyRule(
            url: 'http://127.0.0.1:$port',
            matchDomains: [destination.host],
            allowFailover: false,
          ),
        ],
      ),
    );
    final newPrivate = await openView(incognito: true);
    final views = {
      'regular': existing,
      'private': existingPrivate,
      'new-private': newPrivate,
    };

    for (final MapEntry(:key, :value) in views.entries) {
      final path = '/route-$key';
      final url = WebUri(
        destination.replace(path: path, query: 'proxy').toString(),
      );
      await value.loadUrl(urlRequest: URLRequest(url: url));
      await _expectViewportState(value.getTitle, proxyTitle);
      expect(proxyRequests, contains(path));
      expect(directRequests, isNot(contains(path)));
    }
    expect(tunnels, isNotEmpty);

    await controller.clearProxyOverride();
    final proxyRequestCount = proxyRequests.length;
    final tunnelCount = tunnels.length;
    for (final MapEntry(:key, :value) in views.entries) {
      final path = '/route-$key';
      final url = WebUri(
        destination.replace(path: path, query: 'direct').toString(),
      );
      await value.loadUrl(urlRequest: URLRequest(url: url));
      await _expectViewportState(value.getTitle, directTitle);
      expect(directRequests, contains(path));
    }
    expect(proxyRequests, hasLength(proxyRequestCount));
    expect(tunnels, hasLength(tunnelCount));
  });

  testWidgets(
    'Pigeon shares cookies with the WebView and removes them by scope',
    (tester) async {
      final cookies = IOSCookieManager.instance();
      final run = DateTime.now().microsecondsSinceEpoch;
      final domain = 'cookies-$run.invalid';
      final url = WebUri('https://$domain/');
      final otherUrl = WebUri('https://not$domain/');
      final childUrl = WebUri('https://sub.$domain/');
      final page = await _openWebView(initialBaseUrl: url);
      final otherPage = await _openWebView(initialBaseUrl: otherUrl);
      addTearDown(() async {
        await cookies.deleteCookies(url: url);
        await cookies.deleteCookies(url: url, path: '/settings');
        await cookies.deleteCookies(url: url, domain: '.$domain');
        await cookies.deleteCookies(url: otherUrl);
      });

      const readCookies = 'document.cookie';
      final expiry =
          (DateTime.now()
                  .add(const Duration(minutes: 10))
                  .millisecondsSinceEpoch ~/
              1000) *
          1000;
      expect(
        await cookies.setCookie(url: otherUrl, name: 'visible', value: 'other'),
        isTrue,
      );
      expect(
        (await cookies.getCookies(url: url)).map((cookie) => cookie.name),
        isEmpty,
      );
      expect(
        await cookies.setCookie(
          url: url,
          name: 'visible',
          value: 'native',
          expiresDate: expiry,
          isSecure: true,
          sameSite: HTTPCookieSameSitePolicy.LAX,
        ),
        isTrue,
      );
      expect(
        await cookies.setCookie(
          url: url,
          name: 'private',
          value: 'only-native',
          isHttpOnly: true,
        ),
        isTrue,
      );
      expect(
        await cookies.setCookie(
          url: url,
          name: 'visible',
          value: 'scoped',
          path: '/settings',
        ),
        isTrue,
      );
      expect(
        await cookies.setCookie(
          url: url,
          name: 'shared',
          value: 'subdomains',
          domain: '.$domain',
        ),
        isTrue,
      );
      await page.evaluateJavascript(
        source: "document.cookie = 'fromPage=web; Path=/'",
      );

      final visible = await page.evaluateJavascript(source: readCookies);
      expect(visible, contains('visible=native'));
      expect(visible, contains('fromPage=web'));
      expect(visible, isNot(contains('private=')));
      final listed = await cookies.getCookies(url: url);
      final native = listed.singleWhere(
        (cookie) => cookie.name == 'visible' && cookie.path == '/',
      );
      expect(native.value, 'native');
      expect(native.domain, domain);
      expect(native.expiresDate, expiry);
      expect(native.isSecure, isTrue);
      expect(native.isSessionOnly, isFalse);
      expect(native.sameSite, HTTPCookieSameSitePolicy.LAX);
      expect(
        listed.singleWhere((cookie) => cookie.name == 'private').isHttpOnly,
        isTrue,
      );
      expect(
        (await cookies.getCookie(url: url, name: 'fromPage'))?.value,
        'web',
      );
      expect(
        (await cookies.getCookies(url: childUrl)).map((cookie) => cookie.name),
        ['shared'],
      );
      expect(
        (await cookies.getCookies(url: otherUrl)).map((cookie) => cookie.value),
        ['other'],
      );
      final all = await cookies.getAllCookies();
      expect(
        all.any(
          (cookie) => cookie.domain == domain && cookie.name == 'fromPage',
        ),
        isTrue,
      );
      expect(
        all.any(
          (cookie) => cookie.domain == 'not$domain' && cookie.name == 'visible',
        ),
        isTrue,
      );

      expect(await cookies.deleteCookie(url: url, name: 'visible'), isTrue);
      expect(await cookies.deleteCookie(url: url, name: 'visible'), isFalse);
      expect(
        await page.evaluateJavascript(source: readCookies),
        isNot(contains('visible=')),
      );
      expect(
        (await cookies.getCookie(url: url, name: 'visible'))?.path,
        '/settings',
      );

      expect(await cookies.deleteCookies(url: url), isTrue);
      expect(await cookies.getCookie(url: url, name: 'private'), isNull);
      expect(await cookies.getCookie(url: url, name: 'fromPage'), isNull);
      expect(
        await page.evaluateJavascript(source: readCookies),
        'shared=subdomains',
      );
      expect(
        await cookies.deleteCookie(
          url: childUrl,
          name: 'shared',
          domain: '.$domain',
        ),
        isTrue,
      );
      expect(await page.evaluateJavascript(source: readCookies), isEmpty);
      expect(await cookies.deleteCookies(url: url, path: '/settings'), isTrue);
      expect(await cookies.getCookies(url: url), isEmpty);
      expect(
        await otherPage.evaluateJavascript(source: readCookies),
        'visible=other',
      );
    },
  );

  testWidgets('Pigeon lists and selectively removes real WebView storage', (
    tester,
  ) async {
    const localStorage = WebsiteDataType.WKWebsiteDataTypeLocalStorage;
    const cookies = WebsiteDataType.WKWebsiteDataTypeCookies;
    final dataTypes = {localStorage, cookies};
    final storage = IOSWebStorageManager.instance();
    final run = DateTime.now().microsecondsSinceEpoch;
    final firstDomain = 'pigeon-storage-first-$run.invalid';
    final secondDomain = 'pigeon-storage-second-$run.invalid';
    final first = await _openWebView(
      initialBaseUrl: WebUri('https://$firstDomain'),
    );
    final second = await _openWebView(
      initialBaseUrl: WebUri('https://$secondDomain'),
    );
    addTearDown(
      () => storage.removeDataFor(
        dataTypes: dataTypes,
        dataRecords: [
          WebsiteDataRecord(displayName: firstDomain),
          WebsiteDataRecord(displayName: secondDomain),
        ],
      ),
    );

    const write = '''
localStorage.setItem('pigeon-storage', 'fixture');
document.cookie = 'pigeonStorage=fixture; Path=/; Max-Age=300';
''';
    const read = "localStorage.getItem('pigeon-storage')";
    const readCookies = 'document.cookie';
    await first.evaluateJavascript(source: write);
    await second.evaluateJavascript(source: write);
    expect(await first.evaluateJavascript(source: read), 'fixture');
    expect(await second.evaluateJavascript(source: read), 'fixture');
    expect(
      await first.evaluateJavascript(source: readCookies),
      contains('pigeonStorage=fixture'),
    );

    Future<Set<WebsiteDataType>?> typesFor(String domain) async {
      final records = await storage.fetchDataRecords(dataTypes: dataTypes);
      return records
          .where((record) => record.displayName == domain)
          .singleOrNull
          ?.dataTypes;
    }

    await _expectViewportState(() => typesFor(firstDomain), dataTypes);
    await _expectViewportState(() => typesFor(secondDomain), dataTypes);
    expect(await storage.fetchDataRecords(dataTypes: {}), isEmpty);

    await storage.removeDataModifiedSince(
      dataTypes: {localStorage},
      date: DateTime.now().add(const Duration(days: 1)),
    );
    expect(await first.evaluateJavascript(source: read), 'fixture');
    expect(await second.evaluateJavascript(source: read), 'fixture');

    final records = await storage.fetchDataRecords(dataTypes: dataTypes);
    final selected = records.singleWhere(
      (record) => record.displayName == firstDomain,
    );
    await storage.removeDataFor(
      dataTypes: {localStorage},
      dataRecords: [selected],
    );
    await _expectViewportState(() => typesFor(firstDomain), {cookies});
    expect(await typesFor(secondDomain), dataTypes);
    expect(await first.evaluateJavascript(source: read), isNull);
    expect(
      await first.evaluateJavascript(source: readCookies),
      contains('pigeonStorage=fixture'),
    );
    expect(await second.evaluateJavascript(source: read), 'fixture');

    await storage.removeDataFor(dataTypes: {cookies}, dataRecords: [selected]);
    await _expectViewportState(() => typesFor(firstDomain), isNull);
    expect(await first.evaluateJavascript(source: readCookies), isEmpty);
    expect(await typesFor(secondDomain), dataTypes);
  });

  testWidgets('Pigeon controls pull-to-refresh on the native WebView', (
    tester,
  ) async {
    final loaded = Completer<void>();
    var refreshCount = 0;
    final refresh = IOSPullToRefreshController(
      IOSPullToRefreshControllerCreationParams(
        settings: PullToRefreshSettings(enabled: true),
        onRefresh: () => refreshCount += 1,
      ),
    );
    final widget = IOSInAppWebViewWidget(
      IOSInAppWebViewWidgetCreationParams(
        layoutDirection: TextDirection.ltr,
        initialData: InAppWebViewInitialData(data: '<p>Pull to refresh</p>'),
        pullToRefreshController: refresh,
        onLoadStop: (_, _) {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    );
    addTearDown(widget.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(builder: widget.build),
      ),
    );
    await loaded.future.timeout(_timeout);
    await tester.pumpAndSettle();

    expect(await refresh.isEnabled(), isTrue);
    await refresh.setEnabled(false);
    expect(await refresh.isEnabled(), isFalse);
    await refresh.setEnabled(true);
    expect(await refresh.isEnabled(), isTrue);
    await refresh.setColor(const Color(0xff1177aa));
    await refresh.setBackgroundColor(const Color(0xffe6f7ff));
    await refresh.setStyledTitle(
      AttributedString(
        string: 'Atualizando',
        foregroundColor: const Color(0xff112233),
      ),
    );
    expect(await refresh.isRefreshing(), isFalse);
    await refresh.beginRefreshing();
    expect(await refresh.isRefreshing(), isTrue);
    await refresh.endRefreshing();
    expect(await refresh.isRefreshing(), isFalse);
    expect(refreshCount, 0);
  });

  testWidgets('Pigeon searches, navigates, and clears WebView find highlights', (
    tester,
  ) async {
    const term = "D'Ávila\\42";
    const highlights =
        'document.querySelectorAll(".flutter_inappwebview_Highlight").length';
    final loaded = Completer<void>();
    final results = <(int, int, bool)>[];
    final find = IOSFindInteractionController(
      IOSFindInteractionControllerCreationParams(
        onFindResultReceived: (_, ordinal, count, done) =>
            results.add((ordinal, count, done)),
      ),
    );
    final view = IOSHeadlessInAppWebView(
      IOSHeadlessInAppWebViewCreationParams(
        initialData: InAppWebViewInitialData(
          data: '<p>$term</p><p>$term</p><p>$term</p>',
          baseUrl: WebUri(_origin),
        ),
        findInteractionController: find,
        onLoadStop: (_, _) {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    );
    addTearDown(view.dispose);
    await view.run();
    await loaded.future.timeout(_timeout);
    final webView = view.webViewController!;

    await find.findAll().timeout(_timeout);
    expect(await find.getActiveFindSession(), isNull);
    expect(await find.isFindNavigatorVisible(), isFalse);
    await find.setSearchText(term);
    expect(await find.getSearchText(), term);
    await find.findAll();
    await _expectViewportState(() async => results.lastOrNull, (0, 3, true));
    expect(await webView.evaluateJavascript(source: highlights), 3);
    final initial = (await find.getActiveFindSession())!;
    expect(initial.resultCount, 3);
    expect(initial.highlightedResultIndex, 0);
    expect(initial.searchResultDisplayStyle, SearchResultDisplayStyle.NONE);

    await find.findNext();
    await _expectViewportState(() async => results.lastOrNull, (1, 3, true));
    expect((await find.getActiveFindSession())?.highlightedResultIndex, 1);
    await find.findNext(forward: false);
    await _expectViewportState(() async => results.lastOrNull, (0, 3, true));
    await find.findNext(forward: false);
    await _expectViewportState(() async => results.lastOrNull, (2, 3, true));

    await find.clearMatches();
    expect(await webView.evaluateJavascript(source: highlights), 0);
    expect(await find.getActiveFindSession(), isNull);
    expect(await find.getSearchText(), term);
    final eventCount = results.length;
    await find.findNext();
    expect(results, hasLength(eventCount));

    await Future.wait([find.findAll(find: term), find.clearMatches()]);
    expect(await webView.evaluateJavascript(source: highlights), 0);
    expect(await find.getActiveFindSession(), isNull);
    await find.findAll(find: 'no-match');
    await _expectViewportState(() async => results.lastOrNull, (0, 0, true));
    expect((await find.getActiveFindSession())?.resultCount, 0);
    await find.findAll(find: '').timeout(_timeout);
    expect(await find.getActiveFindSession(), isNull);
    await find.setSearchText(null);
    expect(await find.getSearchText(), isNull);

    final suffix =
        'com.pichillilorenzo/flutter_inappwebview_find_interaction_${view.id}';
    final host = pigeon.FindInteractionHostApi(messageChannelSuffix: suffix);
    await view.dispose();
    expect(await find.getSearchText(), isNull);
    await expectLater(
      host.getSearchText(),
      throwsA(_platformError('channel-error')),
    );
  });

  testWidgets('Pigeon controls the native iOS find navigator and its results', (
    tester,
  ) async {
    final loaded = Completer<void>();
    final find = IOSFindInteractionController(
      const IOSFindInteractionControllerCreationParams(),
    );
    final widget = IOSInAppWebViewWidget(
      IOSInAppWebViewWidgetCreationParams(
        layoutDirection: TextDirection.ltr,
        initialSettings: InAppWebViewSettings(isFindInteractionEnabled: true),
        initialData: InAppWebViewInitialData(
          data: '<p>Pigeon first</p><p>Pigeon second</p><p>Pigeon third</p>',
          baseUrl: WebUri(_origin),
        ),
        findInteractionController: find,
        onLoadStop: (_, _) {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    );
    addTearDown(widget.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(builder: widget.build),
      ),
    );
    await loaded.future.timeout(_timeout);
    await tester.pumpAndSettle();
    expect(await find.isFindNavigatorVisible(), isFalse);
    await find.presentFindNavigator();
    await _expectViewportState(find.isFindNavigatorVisible, isTrue);
    await find.presentFindNavigator();
    expect(await find.isFindNavigatorVisible(), isTrue);
    await find.dismissFindNavigator();
    await _expectViewportState(find.isFindNavigatorVisible, isFalse);

    await find.findAll(find: 'Pigeon');
    await _expectViewportState(find.isFindNavigatorVisible, isTrue);
    expect(await find.getSearchText(), 'Pigeon');
    await _expectViewportState(
      () async => (await find.getActiveFindSession())?.resultCount,
      3,
    );
    await find.updateResultCount();
    await find.findNext();
    await _expectViewportState(
      () async => (await find.getActiveFindSession())?.highlightedResultIndex,
      inInclusiveRange(0, 2),
    );
    final first = (await find.getActiveFindSession())!.highlightedResultIndex;
    await find.findNext();
    await _expectViewportState(
      () async => (await find.getActiveFindSession())?.highlightedResultIndex,
      (first + 1) % 3,
    );
    await find.findNext(forward: false);
    await _expectViewportState(
      () async => (await find.getActiveFindSession())?.highlightedResultIndex,
      first,
    );

    await find.clearMatches();
    await _expectViewportState(find.isFindNavigatorVisible, isFalse);
    await _expectViewportState(
      () async => (await find.getActiveFindSession())?.resultCount ?? 0,
      0,
    );
    expect(await find.getSearchText(), anyOf(isNull, isEmpty));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _SafariTestEvents extends PlatformChromeSafariBrowserEvents {
  int openCount = 0;
  int closeCount = 0;
  final loads = <bool?>[];
  final redirects = <WebUri?>[];

  @override
  void onOpened() => openCount++;

  @override
  void onClosed() => closeCount++;

  @override
  void onCompletedInitialLoad(bool? didLoadSuccessfully) =>
      loads.add(didLoadSuccessfully);

  @override
  void onInitialLoadDidRedirect(WebUri? url) => redirects.add(url);
}

class _ConfigurationBrowserEvents extends PlatformInAppBrowserEvents {
  final created = Completer<void>();
  final closed = Completer<void>();
  int createdCount = 0;
  int exitCount = 0;

  @override
  void onBrowserCreated() {
    createdCount++;
    if (!created.isCompleted) created.complete();
  }

  @override
  void onExit() {
    exitCount++;
    if (!closed.isCompleted) closed.complete();
  }
}

InAppBrowserClassSettings _hiddenBrowserSettings() => InAppBrowserClassSettings(
  browserSettings: InAppBrowserSettings(hidden: true),
);

Future<String> _awaitCssObservation(
  IOSInAppWebViewController view,
  String source,
) async {
  final timer = Stopwatch()..start();
  do {
    final value = await view.evaluateJavascript(source: source);
    if (value is String) return value;
    await Future<void>.delayed(const Duration(milliseconds: 25));
  } while (timer.elapsed < _timeout);
  throw TimeoutException('The WebView did not expose the CSS fixture.');
}

String _viewportPage({required int width, required int height}) =>
    '''
<!doctype html>
<meta name="viewport" content="width=device-width, initial-scale=1,
minimum-scale=1, maximum-scale=3, user-scalable=yes, shrink-to-fit=no">
<style>html, body { margin: 0; }</style>
<div id="viewport-content" style="width: ${width}px; height: ${height}px;"></div>
''';

Future<void> _expectViewportState<T>(
  Future<T> Function() read,
  Object? expected,
) async {
  final matcher = wrapMatcher(expected);
  final timer = Stopwatch()..start();
  var value = await read();
  while (!matcher.matches(value, {}) && timer.elapsed < _timeout) {
    await Future<void>.delayed(const Duration(milliseconds: 25));
    value = await read();
  }
  expect(value, matcher);
}

String _iframe(String frame) =>
    '<iframe srcdoc="${const HtmlEscape().convert(frame)}"></iframe>';

Future<void> _loadBridgePage(
  IOSInAppWebViewController view,
  String script, {
  WebUri? url,
}) => view.loadData(
  baseUrl: url ?? WebUri(_origin),
  data: '<script>window.received = []; $script</script>',
);

const _timeout = Duration(seconds: 10);

TypeMatcher<PlatformException> _platformError(String code) =>
    isA<PlatformException>().having((error) => error.code, 'code', code);

Matcher _portError(String message) =>
    _platformError('WebMessageChannel')
        .having((error) => error.message, 'message', message);

Future<void> _deliverInterfaceEvent(
  WidgetTester tester,
  IOSInAppWebViewController view,
  String event, [
  List<Object?> arguments = const [],
]) async {
  const codec = pigeon.WebViewUiFlutterApi.pigeonChannelCodec;
  final reply = await tester.binding.defaultBinaryMessenger
      .handlePlatformMessage(
        'dev.flutter.pigeon.flutter_inappwebview_ios.WebViewUiFlutterApi.$event'
        '.com.pichillilorenzo/flutter_inappwebview_${view.getViewId()}',
        codec.encodeMessage(arguments),
        null,
      );
  expect(codec.decodeMessage(reply), isEmpty);
}

Future<IOSInAppWebViewController> _openWebView({
  WebUri? initialUrl,
  int? windowId,
  String initialHtml = _page,
  WebUri? initialBaseUrl,
  Size initialSize = const Size(-1, -1),
  InAppWebViewSettings? settings,
  ContextMenu? contextMenu,
  List<UserScript>? initialUserScripts,
  void Function(WebUri?)? onLoadStart,
  void Function(WebUri?)? onLoadStop,
  void Function(WebResourceRequest, WebResourceError)? onReceivedError,
  void Function(WebResourceRequest, WebResourceResponse)? onReceivedHttpError,
  void Function(WebUri?, bool?)? onUpdateVisitedHistory,
  FutureOr<NavigationActionPolicy?> Function(NavigationAction)? shouldOverride,
  FutureOr<NavigationResponseAction?> Function(NavigationResponse)?
  decideResponse,
  void Function(DownloadStartRequest)? onDownload,
  FutureOr<FetchRequest?> Function(FetchRequest)? interceptFetch,
  void Function(ConsoleMessage)? onConsoleMessage,
  void Function(int)? onProgressChanged,
  void Function(String?)? onTitleChanged,
  FutureOr<CustomSchemeResponse?> Function(WebResourceRequest)?
  onLoadResourceWithCustomScheme,
  FutureOr<bool?> Function(CreateWindowAction)? onCreateWindow,
  void Function()? onCloseWindow,
  FutureOr<JsAlertResponse?> Function(JsAlertRequest)? onJsAlert,
  FutureOr<JsConfirmResponse?> Function(JsConfirmRequest)? onJsConfirm,
  FutureOr<JsPromptResponse?> Function(JsPromptRequest)? onJsPrompt,
  FutureOr<bool?> Function(WebUri?, PlatformPrintJobController?)?
  onPrintRequest,
  FutureOr<HttpAuthResponse?> Function(HttpAuthenticationChallenge)?
  onReceivedHttpAuthRequest,
  FutureOr<ServerTrustAuthResponse?> Function(ServerTrustChallenge)?
  onReceivedServerTrustAuthRequest,
  void Function(int, int)? onScrollChanged,
  void Function(int, int, bool, bool)? onOverScrolled,
  void Function(double, double)? onZoomScaleChanged,
  void Function(Size, Size)? onContentSizeChanged,
  void Function(InAppWebViewHitTestResult)? onLongPressHitTestResult,
  void Function()? onEnterFullscreen,
  void Function()? onExitFullscreen,
}) async {
  final ready = Completer<void>();
  final view = IOSHeadlessInAppWebView(
    IOSHeadlessInAppWebViewCreationParams(
      initialSize: initialSize,
      initialSettings: settings,
      contextMenu: contextMenu,
      windowId: windowId,
      onLoadStart: onLoadStart == null ? null : (_, url) => onLoadStart(url),
      onScrollChanged: onScrollChanged == null
          ? null
          : (_, x, y) => onScrollChanged(x, y),
      onOverScrolled: onOverScrolled == null
          ? null
          : (_, x, y, clampedX, clampedY) =>
                onOverScrolled(x, y, clampedX, clampedY),
      onZoomScaleChanged: onZoomScaleChanged == null
          ? null
          : (_, oldScale, newScale) => onZoomScaleChanged(oldScale, newScale),
      onContentSizeChanged: onContentSizeChanged == null
          ? null
          : (_, oldSize, newSize) => onContentSizeChanged(oldSize, newSize),
      onLongPressHitTestResult: onLongPressHitTestResult == null
          ? null
          : (_, hit) => onLongPressHitTestResult(hit),
      onEnterFullscreen: onEnterFullscreen == null
          ? null
          : (_) => onEnterFullscreen(),
      onExitFullscreen: onExitFullscreen == null
          ? null
          : (_) => onExitFullscreen(),
      onReceivedError: onReceivedError == null
          ? null
          : (_, request, error) => onReceivedError(request, error),
      onReceivedHttpError: onReceivedHttpError == null
          ? null
          : (_, request, response) => onReceivedHttpError(request, response),
      onUpdateVisitedHistory: onUpdateVisitedHistory == null
          ? null
          : (_, url, isReload) => onUpdateVisitedHistory(url, isReload),
      shouldOverrideUrlLoading: shouldOverride == null
          ? null
          : (_, action) => shouldOverride(action),
      onNavigationResponse: decideResponse == null
          ? null
          : (_, response) => decideResponse(response),
      onDownloadStarting: onDownload == null
          ? null
          : (_, request) {
              onDownload(request);
              return null;
            },
      initialUserScripts: initialUserScripts == null
          ? null
          : UnmodifiableListView(initialUserScripts),
      onConsoleMessage: onConsoleMessage == null
          ? null
          : (_, message) => onConsoleMessage(message),
      onProgressChanged: onProgressChanged == null
          ? null
          : (_, progress) => onProgressChanged(progress),
      onTitleChanged: onTitleChanged == null
          ? null
          : (_, title) => onTitleChanged(title),
      onLoadResourceWithCustomScheme: onLoadResourceWithCustomScheme == null
          ? null
          : (_, request) => onLoadResourceWithCustomScheme(request),
      onCreateWindow: onCreateWindow == null
          ? null
          : (_, request) => onCreateWindow(request),
      onCloseWindow: onCloseWindow == null ? null : (_) => onCloseWindow(),
      onJsAlert: onJsAlert == null ? null : (_, request) => onJsAlert(request),
      onJsConfirm: onJsConfirm == null
          ? null
          : (_, request) => onJsConfirm(request),
      onJsPrompt: onJsPrompt == null
          ? null
          : (_, request) => onJsPrompt(request),
      onPrintRequest: onPrintRequest == null
          ? null
          : (_, url, job) => onPrintRequest(url, job),
      onReceivedHttpAuthRequest: onReceivedHttpAuthRequest == null
          ? null
          : (_, challenge) => onReceivedHttpAuthRequest(challenge),
      onReceivedServerTrustAuthRequest: onReceivedServerTrustAuthRequest == null
          ? null
          : (_, challenge) => onReceivedServerTrustAuthRequest(challenge),
      shouldInterceptFetchRequest: interceptFetch == null
          ? null
          : (_, request) => interceptFetch(request),
      initialUrlRequest: initialUrl == null
          ? null
          : URLRequest(url: initialUrl),
      initialData: initialUrl == null && windowId == null
          ? InAppWebViewInitialData(
              data: initialHtml,
              baseUrl: initialBaseUrl ?? WebUri(_origin),
            )
          : null,
      onLoadStop: (_, url) {
        if (!ready.isCompleted) ready.complete();
        onLoadStop?.call(url);
      },
    ),
  );
  addTearDown(view.dispose);
  await view.run();
  await ready.future.timeout(_timeout);
  return view.webViewController!;
}

typedef _LoadPage = Future<WebUri?> Function(Future<void> Function());

Future<(IOSInAppWebViewController, _LoadPage)> _openNavigationFixture({
  WebUri? initialUrl,
  void Function(WebUri?)? onLoadStart,
}) async {
  Completer<WebUri?>? pendingLoad;
  final view = await _openWebView(
    initialUrl: initialUrl,
    onLoadStart: onLoadStart,
    onLoadStop: (url) {
      final pending = pendingLoad;
      if (pending != null && !pending.isCompleted) pending.complete(url);
    },
  );

  Future<WebUri?> load(Future<void> Function() command) async {
    final pending = Completer<WebUri?>();
    pendingLoad = pending;
    try {
      await command();
      return await pending.future.timeout(_timeout);
    } finally {
      pendingLoad = null;
    }
  }

  return (view, load);
}

Future<(String, List<String>)> _navigationServer({
  Map<String, int> statuses = const {},
  Map<String, String> redirects = const {},
  Map<String, String> stylesheets = const {},
  Map<String, String> titles = const {},
  FutureOr<void> Function(HttpRequest)? onRequest,
  Set<String> holdPaths = const {},
  SecurityContext? tls,
}) async {
  final server = tls == null
      ? await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      : await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, tls);
  addTearDown(() async {
    await server.close(force: true);
  });
  final requests = <String>[];
  server.listen((request) async {
    final path = request.uri.path;
    requests.add(path);
    await onRequest?.call(request);
    if (holdPaths.contains(path)) return;
    final response = request.response;
    final destination = redirects[path];
    if (destination != null) {
      await response.redirect(Uri.parse(destination));
      return;
    }
    response.statusCode = statuses[path] ?? response.statusCode;
    response.headers.set('X-Navigation-Response', path);
    final stylesheet = stylesheets[path];
    if (stylesheet != null) {
      response.headers.contentType = ContentType('text', 'css');
      response.write(stylesheet);
    } else {
      response.headers.contentType = ContentType.html;
      final title = titles[path] ?? 'Navigation';
      response.write('<!doctype html><title>$title</title><p>Fixture</p>');
    }
    await response.close();
  });
  final scheme = tls == null ? 'http' : 'https';
  return ('$scheme://127.0.0.1:${server.port}', requests);
}

Future<(int, List<String>)> _proxyFixture(Uri destination, Uri upstream) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final sockets = <Socket>{};
  final tunnels = <String>[];
  addTearDown(() async {
    await server.close();
    for (final socket in sockets) {
      socket.destroy();
    }
  });
  server.listen((client) async {
    sockets.add(client);
    final input = StreamIterator(client);
    Socket? upstreamSocket;
    try {
      final headers = <int>[];
      var endOfHeaders = -1;
      while (endOfHeaders < 0 && await input.moveNext()) {
        headers.addAll(input.current);
        if (headers.length > 4096) return;
        endOfHeaders = latin1.decode(headers).indexOf('\r\n\r\n');
      }
      if (endOfHeaders < 0) return;
      final requestLine = latin1
          .decode(headers.take(endOfHeaders).toList())
          .split('\r\n')
          .first;
      final authority = '${destination.host}:${destination.port}';
      if (!requestLine.startsWith('CONNECT $authority ')) return;

      final target = await Socket.connect(upstream.host, upstream.port);
      sockets.add(target);
      upstreamSocket = target;
      tunnels.add(authority);
      client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
      await client.flush();
      target.add(headers.sublist(endOfHeaders + 4));

      Future<void> sendToOrigin() async {
        while (await input.moveNext()) {
          target.add(input.current);
        }
        await target.flush();
      }

      await Future.any([sendToOrigin(), client.addStream(target)]);
    } on SocketException {
      // WebKit may close an unused connection during a proxy change.
    } finally {
      await input.cancel();
      client.destroy();
      upstreamSocket?.destroy();
      sockets.remove(client);
      sockets.remove(upstreamSocket);
    }
  });
  return (server.port, tunnels);
}

void _requireBasicAuth(HttpRequest request, String realm) {
  request.response.statusCode = HttpStatus.unauthorized;
  request.response.headers.set(
    HttpHeaders.wwwAuthenticateHeader,
    'Basic realm="$realm"',
  );
}

// Self-signed certificate and disposable key for the loopback fixture only.
const _loopbackCertificate = '''
-----BEGIN CERTIFICATE-----
MIIB4zCCAYmgAwIBAgIUMcBugZMCkeREnPF7Ta4PZaGBe0kwCgYIKoZIzj0EAwIw
PjESMBAGA1UEAwwJMTI3LjAuMC4xMSgwJgYDVQQKDB9BcHAgV2ViVmlldyBpbnRl
Z3JhdGlvbiBmaXh0dXJlMB4XDTI2MTEyNzIwMzAxMFoXDTM2MTEyNDIwMzAxMFow
PjESMBAGA1UEAwwJMTI3LjAuMC4xMSgwJgYDVQQKDB9BcHAgV2ViVmlldyBpbnRl
Z3JhdGlvbiBmaXh0dXJlMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEmR5nGkNr
54z+kcMzah+VwIfQKZTJezKJupr1s+1qmDZ+bH/wXbWI3XuKtJzMK5pvfsaSX6Sz
gvS2oN6S17Uu5KNlMGMwHQYDVR0OBBYEFP26Pvlgi4CDQ71PGuhnJElbfHW+MA8G
A1UdEQQIMAaHBH8AAAEwDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYD
VR0lBAwwCgYIKwYBBQUHAwEwCgYIKoZIzj0EAwIDSAAwRQIgVypoTKSfHID6SQqr
jtsdoOhitbtBYr01CuhHhuENwNgCIQCD+zfMrFABZlGbwRad+jJ0EmOlms4/rqz+
yztkajI6EQ==
-----END CERTIFICATE-----
''';

const _loopbackTestKey = '''
-----BEGIN PRIVATE KEY-----
MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgNkYcoxP2pTLidPQc
xiuQp1hNeHYaEsbkEFso+EQW07KhRANCAASZHmcaQ2vnjP6RwzNqH5XAh9AplMl7
Mom6mvWz7WqYNn5sf/BdtYjde4q0nMwrmm9+xpJfpLOC9Lag3pLXtS7k
-----END PRIVATE KEY-----
''';

Future<WebUri> _unreachableUrl() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final port = server.port;
  await server.close(force: true);
  return WebUri('http://127.0.0.1:$port/unreachable');
}

String? _header(Map<String, String>? headers, String name) {
  for (final entry in (headers ?? const <String, String>{}).entries) {
    if (entry.key.toLowerCase() == name) return entry.value;
  }
  return null;
}

Future<void> _waitForIdle(IOSInAppWebViewController view) async {
  final timeout = Stopwatch()..start();
  while (await view.isLoading()) {
    if (timeout.elapsed >= _timeout) {
      throw TimeoutException(
        'The WebView did not complete the navigation policy.',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

Future<Object?> _received(IOSInAppWebViewController view, int count) async {
  final timer = Stopwatch()..start();
  Object? received;
  do {
    received = await view.evaluateJavascript(
      source: 'JSON.stringify(window.received)',
    );
    if (received is String && (jsonDecode(received) as List).length >= count) {
      return received;
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
  } while (timer.elapsed < const Duration(seconds: 5));
  return received;
}
