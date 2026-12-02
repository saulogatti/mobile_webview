import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/process_global_config_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/ProcessGlobalConfigApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Singleton manager. [settings] is the `ProcessGlobalConfigSettings` map
/// (`dataDirectorySuffix`, `directoryBasePaths`), kept as a map like the iOS
/// settings contracts.
@HostApi()
abstract class ProcessGlobalConfigHostApi {
  /// Completes with `false` when there is no attached activity.
  @async
  bool apply(Map<String?, Object?> settings);
}
