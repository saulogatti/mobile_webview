import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/find_interaction_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/FindInteractionApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Last find session of the WebView, read by `FindSession.fromMap`.
/// [searchResultDisplayStyle] is always 2 (NONE) on Android.
class AndroidFindSession {
  AndroidFindSession({
    required this.resultCount,
    required this.highlightedResultIndex,
    required this.searchResultDisplayStyle,
  });

  int resultCount;
  int highlightedResultIndex;
  int searchResultDisplayStyle;
}

/// Per-instance API (`messageChannelSuffix` = WebView id). A null [find] in
/// `findAll` reuses the last search text.
@HostApi()
abstract class FindInteractionHostApi {
  void findAll(String? find);

  void findNext(bool forward);

  void clearMatches();

  void setSearchText(String? searchText);

  String? getSearchText();

  AndroidFindSession? getActiveFindSession();
}

/// Java to Dart events (`messageChannelSuffix` = WebView id).
@FlutterApi()
abstract class FindInteractionFlutterApi {
  void onFindResultReceived(
    int activeMatchOrdinal,
    int numberOfMatches,
    bool isDoneCounting,
  );
}
