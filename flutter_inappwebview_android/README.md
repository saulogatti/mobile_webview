# flutter\_inappwebview\_android

The Android WebView implementation of [`flutter_inappwebview`](https://pub.dev/packages/flutter_inappwebview).

## Usage

This package is [endorsed](https://flutter.dev/docs/development/packages-and-plugins/developing-packages#endorsed-federated-plugin),
which means you can simply use `flutter_inappwebview`
normally. This package will be automatically included in your app when you do,
so you do not need to add it to your `pubspec.yaml`.

However, if you `import` this package to use any of its APIs directly, you
should add it to your `pubspec.yaml` as usual.

## Generate the Android Pigeon bindings

From `flutter_inappwebview_android`, run the generation script after resolving
the workspace dependencies.

```sh
dart run pigeons/generate.dart
```

The script generates the Dart and Java bindings and dispatchers from
`pigeons/android_api.dart`. Update all four generated files with the contract.
