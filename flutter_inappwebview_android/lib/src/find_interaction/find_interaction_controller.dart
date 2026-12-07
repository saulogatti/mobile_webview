// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/find_interaction_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidFindInteractionController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformFindInteractionControllerCreationParams] for
/// more information.
@immutable
class AndroidFindInteractionControllerCreationParams
    extends PlatformFindInteractionControllerCreationParams {
  /// Creates a new [AndroidFindInteractionControllerCreationParams] instance.
  const AndroidFindInteractionControllerCreationParams({
    super.onFindResultReceived,
  });

  /// Creates a [AndroidFindInteractionControllerCreationParams] instance based on [PlatformFindInteractionControllerCreationParams].
  factory AndroidFindInteractionControllerCreationParams.fromPlatformFindInteractionControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformFindInteractionControllerCreationParams params,
  ) {
    return AndroidFindInteractionControllerCreationParams(
      onFindResultReceived: params.onFindResultReceived,
    );
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController}
class AndroidFindInteractionController
    extends PlatformFindInteractionController {
  /// Constructs a [AndroidFindInteractionController].
  AndroidFindInteractionController(
    PlatformFindInteractionControllerCreationParams params,
  ) : super.implementation(
        params is AndroidFindInteractionControllerCreationParams
            ? params
            : AndroidFindInteractionControllerCreationParams.fromPlatformFindInteractionControllerCreationParams(
                params,
              ),
      );

  static final AndroidFindInteractionController _staticValue =
      AndroidFindInteractionController(
        AndroidFindInteractionControllerCreationParams(),
      );

  /// Provide static access.
  factory AndroidFindInteractionController.static() {
    return _staticValue;
  }

  /// Set by [InternalFindInteractionController.init]; null before it and after
  /// [dispose], when every call is a no-op like the old closed channel.
  pigeon.FindInteractionHostApi? _hostApi;
  String? _suffix;

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      debugLoggingSettings:
          PlatformFindInteractionController.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _onFindResultReceived(
    int activeMatchOrdinal,
    int numberOfMatches,
    bool isDoneCounting,
  ) {
    _debugLog('onFindResultReceived', <String, dynamic>{
      'activeMatchOrdinal': activeMatchOrdinal,
      'numberOfMatches': numberOfMatches,
      'isDoneCounting': isDoneCounting,
    });
    onFindResultReceived?.call(
      this,
      activeMatchOrdinal,
      numberOfMatches,
      isDoneCounting,
    );
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.findAll}
  @override
  Future<void> findAll({String? find}) async {
    await _hostApi?.findAll(find);
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.findNext}
  @override
  Future<void> findNext({bool forward = true}) async {
    await _hostApi?.findNext(forward);
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.clearMatches}
  @override
  Future<void> clearMatches() async {
    await _hostApi?.clearMatches();
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.setSearchText}
  @override
  Future<void> setSearchText(String? searchText) async {
    await _hostApi?.setSearchText(searchText);
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.getSearchText}
  @override
  Future<String?> getSearchText() async {
    return await _hostApi?.getSearchText();
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.getActiveFindSession}
  @override
  Future<FindSession?> getActiveFindSession() async {
    final session = await _hostApi?.getActiveFindSession();
    if (session == null) {
      return null;
    }
    return FindSession.fromMap(<String, dynamic>{
      'resultCount': session.resultCount,
      'highlightedResultIndex': session.highlightedResultIndex,
      'searchResultDisplayStyle': session.searchResultDisplayStyle,
    });
  }

  ///{@macro flutter_inappwebview_platform_interface.PlatformFindInteractionController.dispose}
  @override
  void dispose({bool isKeepAlive = false}) {
    final suffix = _suffix;
    // A keep-alive WebView keeps sending find results while detached.
    if (suffix != null && !isKeepAlive) {
      pigeon.FindInteractionFlutterApi.setUp(
        null,
        messageChannelSuffix: suffix,
      );
    }
    _hostApi = null;
    _suffix = null;
  }
}

class _FindInteractionEvents implements pigeon.FindInteractionFlutterApi {
  _FindInteractionEvents(this._controller);

  final AndroidFindInteractionController _controller;

  @override
  void onFindResultReceived(
    int activeMatchOrdinal,
    int numberOfMatches,
    bool isDoneCounting,
  ) {
    _controller._onFindResultReceived(
      activeMatchOrdinal,
      numberOfMatches,
      isDoneCounting,
    );
  }
}

extension InternalFindInteractionController
    on AndroidFindInteractionController {
  void init(dynamic id) {
    final suffix = '$id';
    _suffix = suffix;
    _hostApi = pigeon.FindInteractionHostApi(messageChannelSuffix: suffix);
    pigeon.FindInteractionFlutterApi.setUp(
      _FindInteractionEvents(this),
      messageChannelSuffix: suffix,
    );
  }
}
