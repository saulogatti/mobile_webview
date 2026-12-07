// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/webview_asset_loader_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidPathHandler].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformPathHandlerCreationParams] for
/// more information.
@immutable
class AndroidPathHandlerCreationParams
    extends PlatformPathHandlerCreationParams {
  /// Creates a new [AndroidPathHandlerCreationParams] instance.
  AndroidPathHandlerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformPathHandlerCreationParams params,
  ) : super(path: params.path);

  /// Creates a [AndroidPathHandlerCreationParams] instance based on [PlatformPathHandlerCreationParams].
  factory AndroidPathHandlerCreationParams.fromPlatformPathHandlerCreationParams(
    PlatformPathHandlerCreationParams params,
  ) {
    return AndroidPathHandlerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformPathHandler}
abstract mixin class AndroidPathHandler
    implements Disposable, PlatformPathHandler {
  final String _id = IdGenerator.generate();

  @override
  late final PlatformPathHandlerEvents? eventHandler;

  @override
  late final String path;

  void _init(PlatformPathHandlerCreationParams params) {
    path = params.path;
    pigeon.CustomPathHandlerFlutterApi.setUp(
      _CustomPathHandlerEvents(this),
      messageChannelSuffix: _id,
    );
  }

  @override
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    return {"path": path, "type": type, "id": _id};
  }

  @override
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'AndroidPathHandler{path: $path, type: $type}';
  }

  @override
  void dispose() {
    pigeon.CustomPathHandlerFlutterApi.setUp(null, messageChannelSuffix: _id);
    eventHandler = null;
  }
}

class _CustomPathHandlerEvents implements pigeon.CustomPathHandlerFlutterApi {
  _CustomPathHandlerEvents(this._handler);

  final AndroidPathHandler _handler;

  @override
  Future<pigeon.CustomPathHandlerResponse?> handle(String path) async {
    final response = await _handler.eventHandler?.handle(path);
    if (response == null) {
      return null;
    }
    return pigeon.CustomPathHandlerResponse(
      contentType: response.contentType,
      contentEncoding: response.contentEncoding,
      data: response.data,
      headers: response.headers == null
          ? null
          : Map<String?, String?>.from(response.headers!),
      statusCode: response.statusCode,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

/// Object specifying creation parameters for creating a [AndroidAssetsPathHandler].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformAssetsPathHandlerCreationParams] for
/// more information.
@immutable
class AndroidAssetsPathHandlerCreationParams
    extends PlatformAssetsPathHandlerCreationParams {
  /// Creates a new [AndroidAssetsPathHandlerCreationParams] instance.
  AndroidAssetsPathHandlerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformAssetsPathHandlerCreationParams super.params,
  );

  /// Creates a [AndroidAssetsPathHandlerCreationParams] instance based on [PlatformAssetsPathHandlerCreationParams].
  factory AndroidAssetsPathHandlerCreationParams.fromPlatformAssetsPathHandlerCreationParams(
    PlatformAssetsPathHandlerCreationParams params,
  ) {
    return AndroidAssetsPathHandlerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformAssetsPathHandler}
class AndroidAssetsPathHandler extends PlatformAssetsPathHandler
    with AndroidPathHandler {
  /// Constructs a [AndroidAssetsPathHandler].
  AndroidAssetsPathHandler(PlatformAssetsPathHandlerCreationParams params)
    : super.implementation(
        params is AndroidAssetsPathHandlerCreationParams
            ? params
            : AndroidAssetsPathHandlerCreationParams.fromPlatformAssetsPathHandlerCreationParams(
                params,
              ),
      ) {
    _init(params);
  }

  static final AndroidAssetsPathHandler _staticValue = AndroidAssetsPathHandler(
    AndroidAssetsPathHandlerCreationParams(
      PlatformAssetsPathHandlerCreationParams(
        PlatformPathHandlerCreationParams(path: ''),
      ),
    ),
  );

  /// Creates a new empty [AndroidAssetsPathHandler] to access static methods.
  factory AndroidAssetsPathHandler.static() => _staticValue;
}

/// Object specifying creation parameters for creating a [AndroidResourcesPathHandler].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformResourcesPathHandlerCreationParams] for
/// more information.
@immutable
class AndroidResourcesPathHandlerCreationParams
    extends PlatformResourcesPathHandlerCreationParams {
  /// Creates a new [AndroidResourcesPathHandlerCreationParams] instance.
  AndroidResourcesPathHandlerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformResourcesPathHandlerCreationParams super.params,
  );

  /// Creates a [AndroidResourcesPathHandlerCreationParams] instance based on [PlatformResourcesPathHandlerCreationParams].
  factory AndroidResourcesPathHandlerCreationParams.fromPlatformResourcesPathHandlerCreationParams(
    PlatformResourcesPathHandlerCreationParams params,
  ) {
    return AndroidResourcesPathHandlerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformResourcesPathHandler}
class AndroidResourcesPathHandler extends PlatformResourcesPathHandler
    with AndroidPathHandler {
  /// Constructs a [AndroidResourcesPathHandler].
  AndroidResourcesPathHandler(PlatformResourcesPathHandlerCreationParams params)
    : super.implementation(
        params is AndroidResourcesPathHandlerCreationParams
            ? params
            : AndroidResourcesPathHandlerCreationParams.fromPlatformResourcesPathHandlerCreationParams(
                params,
              ),
      ) {
    _init(params);
  }

  static final AndroidResourcesPathHandler _staticValue =
      AndroidResourcesPathHandler(
        AndroidResourcesPathHandlerCreationParams(
          PlatformResourcesPathHandlerCreationParams(
            PlatformPathHandlerCreationParams(path: ''),
          ),
        ),
      );

  /// Creates a new empty [AndroidResourcesPathHandler] to access static methods.
  factory AndroidResourcesPathHandler.static() => _staticValue;
}

/// Object specifying creation parameters for creating a [AndroidInternalStoragePathHandler].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformInternalStoragePathHandlerCreationParams] for
/// more information.
@immutable
class AndroidInternalStoragePathHandlerCreationParams
    extends PlatformInternalStoragePathHandlerCreationParams {
  /// Creates a new [AndroidInternalStoragePathHandlerCreationParams] instance.
  AndroidInternalStoragePathHandlerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformInternalStoragePathHandlerCreationParams super.params,
  ) : super(directory: params.directory);

  /// Creates a [AndroidInternalStoragePathHandlerCreationParams] instance based on [PlatformInternalStoragePathHandlerCreationParams].
  factory AndroidInternalStoragePathHandlerCreationParams.fromPlatformInternalStoragePathHandlerCreationParams(
    PlatformInternalStoragePathHandlerCreationParams params,
  ) {
    return AndroidInternalStoragePathHandlerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformInternalStoragePathHandler}
class AndroidInternalStoragePathHandler
    extends PlatformInternalStoragePathHandler
    with AndroidPathHandler {
  /// Constructs a [AndroidInternalStoragePathHandler].
  AndroidInternalStoragePathHandler(
    PlatformInternalStoragePathHandlerCreationParams params,
  ) : super.implementation(
        params is AndroidInternalStoragePathHandlerCreationParams
            ? params
            : AndroidInternalStoragePathHandlerCreationParams.fromPlatformInternalStoragePathHandlerCreationParams(
                params,
              ),
      ) {
    _init(params);
  }

  static final AndroidInternalStoragePathHandler _staticValue =
      AndroidInternalStoragePathHandler(
        AndroidInternalStoragePathHandlerCreationParams(
          PlatformInternalStoragePathHandlerCreationParams(
            PlatformPathHandlerCreationParams(path: ''),
            directory: '',
          ),
        ),
      );

  /// Creates a new empty [AndroidInternalStoragePathHandler] to access static methods.
  factory AndroidInternalStoragePathHandler.static() => _staticValue;

  AndroidInternalStoragePathHandlerCreationParams get _internalParams =>
      params as AndroidInternalStoragePathHandlerCreationParams;

  @override
  String get directory => _internalParams.directory;

  @override
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    return {...super.toMap(), 'directory': directory};
  }
}

/// Object specifying creation parameters for creating a [AndroidCustomPathHandler].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformCustomPathHandlerCreationParams] for
/// more information.
@immutable
class AndroidCustomPathHandlerCreationParams
    extends PlatformCustomPathHandlerCreationParams {
  /// Creates a new [AndroidCustomPathHandlerCreationParams] instance.
  AndroidCustomPathHandlerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformCustomPathHandlerCreationParams super.params,
  );

  /// Creates a [AndroidCustomPathHandlerCreationParams] instance based on [PlatformCustomPathHandlerCreationParams].
  factory AndroidCustomPathHandlerCreationParams.fromPlatformCustomPathHandlerCreationParams(
    PlatformCustomPathHandlerCreationParams params,
  ) {
    return AndroidCustomPathHandlerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformCustomPathHandler}
class AndroidCustomPathHandler extends PlatformCustomPathHandler
    with AndroidPathHandler {
  /// Constructs a [AndroidCustomPathHandler].
  AndroidCustomPathHandler(PlatformCustomPathHandlerCreationParams params)
    : super.implementation(
        params is AndroidCustomPathHandlerCreationParams
            ? params
            : AndroidCustomPathHandlerCreationParams.fromPlatformCustomPathHandlerCreationParams(
                params,
              ),
      ) {
    _init(params);
  }

  static final AndroidCustomPathHandler _staticValue = AndroidCustomPathHandler(
    AndroidCustomPathHandlerCreationParams(
      PlatformCustomPathHandlerCreationParams(
        PlatformPathHandlerCreationParams(path: ''),
      ),
    ),
  );

  /// Creates a new empty [AndroidCustomPathHandler] to access static methods.
  factory AndroidCustomPathHandler.static() => _staticValue;
}
