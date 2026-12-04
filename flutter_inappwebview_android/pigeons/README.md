# Pigeon schemas (Android)

The Android implementation is moving from the generic adapter to typed Pigeon
APIs, one module at a time. The iOS package already uses typed APIs; follow the
same shape here.

## Today: the adapter

`android_api.dart` declares two generic APIs:

- `AndroidCommands` (Dart → Java)
- `AndroidEvents` (Java → Dart)

Every method takes `String target` (the old `MethodChannel` name) and a
`Map` of arguments. `AndroidPigeonChannel` (Dart and Java) keeps the old
`MethodChannel` interface on top of them, and `generate.dart` writes the
routing switches (`android_routes.g.dart` and `AndroidRoutes.java`).

Both APIs are empty now (the last module, the WebView, moved to
`in_app_webview_api.dart` in slice 4e). Only the adapter classes remain; slice 5
removes them.

The tests in `test/pigeon/` pin the adapter classes until then.

## Convention for a typed module

1. **One schema per module**: `pigeons/<module>_api.dart`, for example
   `cookie_manager_api.dart`. Set its own outputs:
   - `dartOut: 'lib/src/pigeon/<module>_api.g.dart'`
   - `javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/<Module>Api.java'`
   - `javaOptions: JavaOptions(package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon')`
   - `dartPackageName: 'flutter_inappwebview_android'`

   `generate.dart` runs every `*_api.dart` in this folder. Pigeon has no
   imports between schemas, so a class used by two modules is declared in both
   until the adapter is gone; keep the copies identical.
2. **Names**: `<Module>HostApi` for Dart → Java and `<Module>FlutterApi` for
   Java → Dart, like iOS (`FindInteractionHostApi`,
   `FindInteractionFlutterApi`). Typed parameters and return values (data
   classes in the schema, prefixed `Android*` when the platform interface type
   has the same name; Dart converts them from and to the platform interface
   types, see `in_app_webview_command_data.dart`; the WebView event payloads
   such as requests, responses, navigation actions and authentication
   challenges are typed too, with Java building them from its legacy types). A
   `Map` stays only for the
   settings-like and creation-params payloads: `InAppWebView`
   `getSettings`/`setSettings`, `InAppBrowser` open params and settings,
   `HeadlessInAppWebView` run params, `ChromeSafariBrowser` open `settings`,
   `ProcessGlobalConfig` apply, `TracingController` start, `printCurrentPage`
   settings and `PrintJobInfo.attributes`, plus the `arguments` of
   `callAsyncJavaScript` (the app's own values). Reason: they mirror the
   `PlatformView` creation params (a `StandardMessageCodec` map by Flutter
   design) and the ~100-key settings classes, whose typed shape will be decided
   together with iOS.
3. **Instances**: no `String target`. A singleton manager (cookies,
   credentials, proxy, tracing) uses no suffix. Anything with an id (WebView,
   browser, print job, find, pull-to-refresh, web message channel) uses
   `messageChannelSuffix` with that id, on both sides:
   - Dart: `<Module>HostApi(messageChannelSuffix: id)` and
     `<Module>FlutterApi.setUp(handler, messageChannelSuffix: id)`.
   - Java: `<Module>HostApi.setUp(messenger, id, impl)` and
     `new <Module>FlutterApi(messenger, id)`.
4. **Lifecycle**: every `setUp(...)` has a matching `setUp(..., null)`:
   - Dart: in `dispose()` of the controller (`setUp(null, messageChannelSuffix: id)`).
   - Java: in the module's `dispose()`, which `onDetachedFromEngine` already
     calls; singleton managers also clear their API there.
     `AndroidPigeonChannel.detach` stays until the adapter is removed.
5. **Errors**: Java reports failures as `FlutterError(code, message,
   details)`. Keep the codes the module used before, so app code catching
   `PlatformException` sees the same thing.
6. **`int` is `Long` in Java**: Pigeon encodes every Dart `int` as int64,
   also inside an untyped `Map`/`List`. Typed fields are `Long`; convert
   explicitly (a typed class that Java turns into a legacy map, like the
   context menu or the screenshot configuration, gets `Integer` values there).
   An untyped map that reaches the legacy parsers (settings, menu items and
   action buttons of the Custom Tabs, `callAsyncJavaScript` arguments), which
   cast to `(Integer)`/`(int)`, must go through `PigeonValues.restoreMap(...)`
   first. The Custom Tabs action button, secondary toolbar and menu items are
   typed classes now; Java converts their `Long` ids to `int` when it builds
   the legacy maps.
7. **Leaving the adapter**: remove a method from `AndroidCommands` /
   `AndroidEvents` only when no module still sends it. Shared names include
   `close`, `dispose`, `open`, `setSize`, `postMessage`, `getInfo`, `cancel`,
   `start`, `stop`, `findAll`, `findNext`, `clearMatches`,
   `onFindResultReceived` and `shouldInterceptRequest`.

## Generating

From `flutter_inappwebview_android/`:

```sh
dart run pigeons/generate.dart
```

Then run `flutter analyze` and `flutter test` in this package.
