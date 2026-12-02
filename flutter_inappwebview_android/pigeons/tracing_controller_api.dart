import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/tracing_controller_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/TracingControllerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Singleton manager. [settings] is the `TracingSettings` map (`categories`,
/// `tracingMode`), kept as a map like the iOS settings contracts.
@HostApi()
abstract class TracingControllerHostApi {
  /// `false` when tracing is unsupported.
  bool isTracing();

  /// `false` when tracing is unsupported.
  bool start(Map<String?, Object?> settings);

  /// `false` when tracing is unsupported or [filePath] cannot be opened.
  bool stop(String? filePath);
}
