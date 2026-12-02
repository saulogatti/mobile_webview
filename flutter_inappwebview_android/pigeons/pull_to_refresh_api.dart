import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/pull_to_refresh_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/PullToRefreshApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Per-instance API (`messageChannelSuffix` = WebView id). Colors are CSS/hex
/// strings parsed by `android.graphics.Color.parseColor`.
@HostApi()
abstract class PullToRefreshHostApi {
  void setEnabled(bool enabled);

  bool isEnabled();

  void setRefreshing(bool refreshing);

  bool isRefreshing();

  void setColor(String color);

  void setBackgroundColor(String color);

  void setDistanceToTriggerSync(int distanceToTriggerSync);

  void setSlingshotDistance(int slingshotDistance);

  int getDefaultSlingshotDistance();

  void setSize(int size);
}

/// Java to Dart events (`messageChannelSuffix` = WebView id).
@FlutterApi()
abstract class PullToRefreshFlutterApi {
  void onRefresh();
}
