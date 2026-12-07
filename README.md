# mobile_webview

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

A Flutter plugin to add an inline webview, use a headless webview and open an in-app browser
window, for **Android** and **iOS**.

> **Modified fork.** This project is a modified version of
> [pichillilorenzo/flutter_inappwebview](https://github.com/pichillilorenzo/flutter_inappwebview)
> (Apache-2.0, Copyright 2023 Lorenzo Pichilli and contributors). It is **not** affiliated with
> or endorsed by the original project or its author.
>
> What changed: the macOS, Windows, Linux and Web implementations were removed, and the native
> communication is being moved to typed [Pigeon](https://pub.dev/packages/pigeon) APIs. The
> public Dart API keeps the original names. See [NOTICE](NOTICE) for details.

## Packages

| Package | Description |
|---|---|
| [`flutter_inappwebview`](flutter_inappwebview) | App-facing package |
| [`flutter_inappwebview_platform_interface`](flutter_inappwebview_platform_interface) | Common platform interface |
| [`flutter_inappwebview_android`](flutter_inappwebview_android) | Android implementation |
| [`flutter_inappwebview_ios`](flutter_inappwebview_ios) | iOS implementation |

## Installation

The packages are not published on pub.dev (`publish_to: none`). Depend on the app-facing package
through Git; it pulls the platform interface and the Android and iOS implementations from this
same repository:

```yaml
dependencies:
  flutter_inappwebview:
    git:
      url: https://github.com/saulogatti/mobile_webview.git
      path: flutter_inappwebview
      ref: main # better: a tag or a commit hash, so updates are deliberate
```

Do not also depend on `flutter_inappwebview` from pub.dev: it is the original plugin, with the
same package names.

## Requirements

- Dart SDK: `^3.14.0`
- Flutter: `>=3.47.0`
- Android: `minSdkVersion >= 19`
- iOS 17.0+

## Documentation

Most of the API is still the one of the original plugin, so its documentation is a useful
reference. Keep in mind that it describes the original project, not this fork:

- [flutter_inappwebview documentation](https://inappwebview.dev/docs/intro), including the
  [Android](https://inappwebview.dev/docs/intro/#setup-android) and
  [iOS](https://inappwebview.dev/docs/intro/#setup-ios) setup
- [flutter_inappwebview API reference](https://pub.dev/documentation/flutter_inappwebview/latest/)

## Credits

Thanks to [Lorenzo Pichilli](https://github.com/pichillilorenzo) and to all the
[contributors of flutter_inappwebview](https://github.com/pichillilorenzo/flutter_inappwebview#contributors-)
for the original work this project is built on.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
