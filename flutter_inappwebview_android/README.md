# flutter\_inappwebview\_android

The Android WebView implementation of [`flutter_inappwebview`](../flutter_inappwebview), in
this mobile-only fork. See the [repository README](../README.md) for installation and credits.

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

The script runs `pigeon` on every `pigeons/*_api.dart` schema (one per module)
and formats `lib/src/pigeon`. Update the generated files with the contract.
