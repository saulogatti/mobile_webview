# flutter\_inappwebview\_ios

The Apple iOS WKWebView implementation of [`flutter_inappwebview`](../flutter_inappwebview), in
this mobile-only fork. See the [repository README](../README.md) for installation and credits.

## Usage

This package is [endorsed](https://flutter.dev/docs/development/packages-and-plugins/developing-packages#endorsed-federated-plugin),
which means you can simply use `flutter_inappwebview`
normally. This package will be automatically included in your app when you do,
so you do not need to add it to your `pubspec.yaml`.

However, if you `import` this package to use any of its APIs directly, you
should add it to your `pubspec.yaml` as usual.

## Generate the iOS messaging bindings

After resolving the workspace dependencies with `flutter pub get`, run this
command from `flutter_inappwebview_ios`:

```sh
dart run pigeon --input pigeons/web_message.dart
```

The contract pins the Dart and Swift output locations. The package pins the
Pigeon version in `pubspec.yaml`. Commit both generated files together when
changing the contract or updating Pigeon.
