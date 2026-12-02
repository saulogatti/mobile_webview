import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/chrome_safari_browser_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/ChromeSafariBrowserApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// The action button of the toolbar (`ChromeSafariBrowserActionButton`);
/// `action` and `onClick` stay in Dart.
class AndroidChromeActionButton {
  AndroidChromeActionButton({
    required this.id,
    required this.icon,
    required this.description,
    required this.shouldTint,
  });

  int id;
  Uint8List icon;
  String description;
  bool shouldTint;
}

/// An Android resource (`AndroidResource`): [name], [defType] and
/// [defPackage] as passed to `Resources.getIdentifier`.
class AndroidChromeResource {
  AndroidChromeResource({required this.name, this.defType, this.defPackage});

  String name;
  String? defType;
  String? defPackage;
}

/// The secondary toolbar (`ChromeSafariBrowserSecondaryToolbar`): the layout
/// resource and the resources of the clickable views (the `onClick` callbacks
/// stay in Dart).
class AndroidChromeSecondaryToolbar {
  AndroidChromeSecondaryToolbar({
    required this.layout,
    required this.clickableIDs,
  });

  AndroidChromeResource layout;
  List<AndroidChromeResource> clickableIDs;
}

/// A menu item (`ChromeSafariBrowserMenuItem`). The `image` is an iOS only
/// field that Android never read, so it is not sent.
class AndroidChromeMenuItem {
  AndroidChromeMenuItem({required this.id, required this.label});

  int id;
  String label;
}

/// Singleton manager of Chrome Custom Tabs (no suffix).
///
/// [settings] stays an untyped map (settings class, see `README.md`). The
/// browser [id] is the suffix of [ChromeSafariBrowserHostApi] and
/// [ChromeSafariBrowserFlutterApi], so Dart registers the FlutterApi before
/// `open`.
@HostApi()
abstract class ChromeSafariBrowserManagerHostApi {
  /// Starts the Custom Tabs activity. Returns false when there is no
  /// activity; fails with code `ChromeBrowserManager` when Custom Tabs is not
  /// available.
  bool open(
    String id,
    String? url,
    Map<String?, String?>? headers,
    List<String?>? otherLikelyURLs,
    String? referrer,
    Map<String?, Object?> settings,
    AndroidChromeActionButton? actionButton,
    AndroidChromeSecondaryToolbar? secondaryToolbar,
    List<AndroidChromeMenuItem> menuItemList,
  );

  bool isAvailable();

  int getMaxToolbarItems();

  String? getPackageName(List<String?>? packages, bool ignoreDefault);
}

/// Per-browser API (`messageChannelSuffix` = browser id). Every command
/// answers false (or the messaging error code for `postMessage`) once the
/// browser is gone or has no Custom Tabs session.
@HostApi()
abstract class ChromeSafariBrowserHostApi {
  bool launchUrl(
    String url,
    Map<String?, String?>? headers,
    String? referrer,
    List<String?>? otherLikelyURLs,
  );

  bool mayLaunchUrl(String? url, List<String?>? otherLikelyURLs);

  bool updateActionButton(Uint8List icon, String description);

  bool updateSecondaryToolbar(AndroidChromeSecondaryToolbar secondaryToolbar);

  bool validateRelationship(int relation, String origin);

  bool requestPostMessageChannel(String sourceOrigin, String? targetOrigin);

  /// Returns the native `CustomTabsService` result code.
  int postMessage(String message);

  bool isEngagementSignalsApiAvailable();

  bool close();
}

/// Java to Dart events (`messageChannelSuffix` = browser id).
@FlutterApi()
abstract class ChromeSafariBrowserFlutterApi {
  void onServiceConnected();

  void onOpened();

  void onCompletedInitialLoad();

  void onNavigationEvent(int navigationEvent);

  void onClosed();

  void onItemActionPerform(int id, String url, String? title);

  void onSecondaryItemActionPerform(String name, String? url);

  void onRelationshipValidationResult(
    int relation,
    String requestedOrigin,
    bool result,
  );

  void onMessageChannelReady();

  void onPostMessage(String message);

  void onVerticalScrollEvent(bool isDirectionUp);

  void onGreatestScrollPercentageIncreased(int scrollPercentage);

  void onSessionEnded(bool didUserInteract);
}
