import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSFindInteractionController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformFindInteractionControllerCreationParams] for
/// more information.
@immutable
class IOSFindInteractionControllerCreationParams extends PlatformFindInteractionControllerCreationParams {
  /// Creates a new [IOSFindInteractionControllerCreationParams] instance.
  const IOSFindInteractionControllerCreationParams({super.onFindResultReceived});

  /// Creates a [IOSFindInteractionControllerCreationParams] instance based on [PlatformFindInteractionControllerCreationParams].
  factory IOSFindInteractionControllerCreationParams.fromPlatformFindInteractionControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformFindInteractionControllerCreationParams params,
  ) {
    return IOSFindInteractionControllerCreationParams(onFindResultReceived: params.onFindResultReceived);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController}
class IOSFindInteractionController extends PlatformFindInteractionController {
  /// Constructs a [IOSFindInteractionController].
  IOSFindInteractionController(PlatformFindInteractionControllerCreationParams params)
    : super.implementation(
        params is IOSFindInteractionControllerCreationParams
            ? params
            : IOSFindInteractionControllerCreationParams.fromPlatformFindInteractionControllerCreationParams(
                params,
              ),
      );

  static final IOSFindInteractionController _staticValue = IOSFindInteractionController(
    const IOSFindInteractionControllerCreationParams(),
  );

  /// Provide static access.
  factory IOSFindInteractionController.static() {
    return _staticValue;
  }

  String? _channelSuffix;
  pigeon.FindInteractionHostApi? _findApi;

  void _onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, bool isDoneCounting) {
    debugLog(
      className: runtimeType.toString(),
      debugLoggingSettings: PlatformFindInteractionController.debugLoggingSettings,
      method: 'onFindResultReceived',
      args: {
        'activeMatchOrdinal': activeMatchOrdinal,
        'numberOfMatches': numberOfMatches,
        'isDoneCounting': isDoneCounting,
      },
    );
    onFindResultReceived?.call(this, activeMatchOrdinal, numberOfMatches, isDoneCounting);
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.findAll}
  @override
  Future<void> findAll({String? find}) async => await _findApi?.findAll(find);

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.findNext}
  @override
  Future<void> findNext({bool forward = true}) async => await _findApi?.findNext(forward);

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.clearMatches}
  @override
  Future<void> clearMatches() async => await _findApi?.clearMatches();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.setSearchText}
  @override
  Future<void> setSearchText(String? searchText) async => await _findApi?.setSearchText(searchText);

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.getSearchText}
  @override
  Future<String?> getSearchText() async => await _findApi?.getSearchText();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.isFindNavigatorVisible}
  @override
  Future<bool?> isFindNavigatorVisible() async => await _findApi?.isFindNavigatorVisible();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.updateResultCount}
  @override
  Future<void> updateResultCount() async => await _findApi?.updateResultCount();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.presentFindNavigator}
  @override
  Future<void> presentFindNavigator() async => await _findApi?.presentFindNavigator();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.dismissFindNavigator}
  @override
  Future<void> dismissFindNavigator() async => await _findApi?.dismissFindNavigator();

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.getActiveFindSession}
  @override
  Future<FindSession?> getActiveFindSession() async {
    final session = await _findApi?.getActiveFindSession();
    if (session == null) return null;
    return FindSession(
      resultCount: session.resultCount,
      highlightedResultIndex: session.highlightedResultIndex,
      searchResultDisplayStyle:
          SearchResultDisplayStyle.fromNativeValue(session.searchResultDisplayStyle) ??
          SearchResultDisplayStyle.NONE,
    );
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.dispose}
  @override
  void dispose({bool isKeepAlive = false}) {
    final suffix = _channelSuffix;
    if (suffix == null) return;
    _channelSuffix = null;
    _findApi = null;
    // A retained native view gets a new Flutter event binding on reattachment.
    pigeon.FindInteractionFlutterApi.setUp(null, messageChannelSuffix: suffix);
  }
}

class _FindInteractionEvents implements pigeon.FindInteractionFlutterApi {
  _FindInteractionEvents(this._onFindResultReceived);

  final void Function(int activeMatchOrdinal, int numberOfMatches, bool isDoneCounting) _onFindResultReceived;

  @override
  Future<void> onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, bool isDoneCounting) async =>
      _onFindResultReceived(activeMatchOrdinal, numberOfMatches, isDoneCounting);
}

extension InternalFindInteractionController on IOSFindInteractionController {
  void init(dynamic id) {
    final suffix = 'com.pichillilorenzo/flutter_inappwebview_find_interaction_$id';
    if (_channelSuffix == suffix) return;
    dispose();
    _channelSuffix = suffix;
    _findApi = pigeon.FindInteractionHostApi(messageChannelSuffix: suffix);
    pigeon.FindInteractionFlutterApi.setUp(
      _FindInteractionEvents(_onFindResultReceived),
      messageChannelSuffix: suffix,
    );
  }
}
