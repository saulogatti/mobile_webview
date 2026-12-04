# Pigeon schemas (Android)

The Android implementation talks to Java only through typed Pigeon APIs, one
schema per module, in the same shape as the iOS package. There is no generic
`MethodChannel` adapter anymore: no `String target`, no routing switches.

## Convention for a module

1. **One schema per module**: `pigeons/<module>_api.dart`, for example
   `cookie_manager_api.dart`. Set its own outputs:
   - `dartOut: 'lib/src/pigeon/<module>_api.g.dart'`
   - `javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/<Module>Api.java'`
   - `javaOptions: JavaOptions(package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon')`
   - `dartPackageName: 'flutter_inappwebview_android'`

   `generate.dart` runs every `*_api.dart` in this folder. Pigeon has no
   imports between schemas, so a class used by two modules is declared in both;
   keep the copies identical.
2. **Names**: `<Module>HostApi` for Dart → Java and `<Module>FlutterApi` for
   Java → Dart, like iOS (`FindInteractionHostApi`,
   `FindInteractionFlutterApi`). Typed parameters and return values (data
   classes in the schema, prefixed `Android*` when the platform interface type
   has the same name; Dart converts them from and to the platform interface
   types, see `in_app_webview_command_data.dart`; the WebView event payloads
   such as requests, responses, navigation actions and authentication
   challenges are typed too, with Java building them from its legacy types). A
   `Map` stays only for the settings-like and creation-params payloads:
   `InAppWebView` `getSettings`/`setSettings`, `InAppBrowser` open params and
   settings, `HeadlessInAppWebView` run params, `ChromeSafariBrowser` open
   `settings`, `ProcessGlobalConfig` apply, `TracingController` start,
   `printCurrentPage` settings and `PrintJobInfo.attributes`, plus the
   `arguments` of `callAsyncJavaScript` (the app's own values). Reason: they
   mirror the `PlatformView` creation params (a `StandardMessageCodec` map by
   Flutter design) and the ~100-key settings classes, whose typed shape will be
   decided together with iOS.
3. **Instances**: a singleton manager (cookies, credentials, proxy, tracing)
   uses no suffix. Anything with an id (WebView, browser, print job, find,
   pull-to-refresh, web message channel) uses `messageChannelSuffix` with that
   id, on both sides:
   - Dart: `<Module>HostApi(messageChannelSuffix: id)` and
     `<Module>FlutterApi.setUp(handler, messageChannelSuffix: id)`.
   - Java: `<Module>HostApi.setUp(messenger, id, impl)` and
     `new <Module>FlutterApi(messenger, id)`.
4. **Lifecycle**: every `setUp(...)` has a matching `setUp(..., null)`:
   - Dart: in `dispose()` of the controller (`setUp(null, messageChannelSuffix: id)`).
   - Java: in the module's `dispose()`, which `onDetachedFromEngine` already
     calls; singleton managers also clear their API there.
5. **Errors**: Java reports failures as `FlutterError(code, message,
   details)`. Keep the codes the module used before, so app code catching
   `PlatformException` sees the same thing.
6. **`int` is `Long` in Java**: Pigeon encodes every Dart `int` as int64,
   also inside an untyped `Map`/`List`. Typed fields are `Long`; convert
   explicitly (a typed class that Java turns into a legacy map, like the
   context menu or the screenshot configuration, gets `Integer` values there).
   `PigeonValues` is still needed for the untyped maps: a map that reaches the
   legacy parsers (settings, creation params, menu items and action buttons of
   the Custom Tabs, `callAsyncJavaScript` arguments), which cast to
   `(Integer)`/`(int)`, must go through `PigeonValues.restoreMap(...)` first.
   The Custom Tabs action button, secondary toolbar and menu items are typed
   classes; Java converts their `Long` ids to `int` when it builds the legacy
   maps.

## Generating

From `flutter_inappwebview_android/`:

```sh
dart run pigeons/generate.dart
```

Then run `flutter analyze` and `flutter test` in this package.
