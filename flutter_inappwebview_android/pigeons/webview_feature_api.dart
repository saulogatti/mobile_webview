import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/webview_feature_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/WebViewFeatureApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Singleton manager. [feature] and [startupFeature] are the native values of
/// `WebViewFeature` (the `androidx.webkit.WebViewFeature` constants).
@HostApi()
abstract class WebViewFeatureHostApi {
  @async
  bool isFeatureSupported(String? feature);

  /// Completes with `false` when there is no attached activity.
  @async
  bool isStartupFeatureSupported(String? startupFeature);
}
