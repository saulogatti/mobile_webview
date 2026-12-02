import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/web_storage_manager_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/WebStorageManagerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
class WebStorageOriginData {
  WebStorageOriginData({this.origin, this.quota, this.usage});

  String? origin;
  int? quota;
  int? usage;
}

/// Singleton manager (`android.webkit.WebStorage`).
@HostApi()
abstract class WebStorageManagerHostApi {
  @async
  List<WebStorageOriginData> getOrigins();

  void deleteAllData();

  void deleteOrigin(String origin);

  /// A null result means `0` on the Dart side.
  @async
  int? getQuotaForOrigin(String origin);

  /// A null result means `0` on the Dart side.
  @async
  int? getUsageForOrigin(String origin);
}
