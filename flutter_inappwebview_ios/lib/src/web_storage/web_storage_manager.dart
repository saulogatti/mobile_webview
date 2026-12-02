import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSWebStorageManager].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebStorageManagerCreationParams] for
/// more information.
@immutable
class IOSWebStorageManagerCreationParams extends PlatformWebStorageManagerCreationParams {
  /// Creates a new [IOSWebStorageManagerCreationParams] instance.
  const IOSWebStorageManagerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebStorageManagerCreationParams params,
  ) : super();

  /// Creates a [IOSWebStorageManagerCreationParams] instance based on [PlatformWebStorageManagerCreationParams].
  factory IOSWebStorageManagerCreationParams.fromPlatformWebStorageManagerCreationParams(
    PlatformWebStorageManagerCreationParams params,
  ) {
    return IOSWebStorageManagerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebStorageManager}
class IOSWebStorageManager extends PlatformWebStorageManager implements Disposable {
  /// Creates a new [IOSWebStorageManager].
  IOSWebStorageManager(PlatformWebStorageManagerCreationParams params)
    : super.implementation(
        params is IOSWebStorageManagerCreationParams
            ? params
            : IOSWebStorageManagerCreationParams.fromPlatformWebStorageManagerCreationParams(params),
      );

  static final _hostApi = pigeon.WebStorageManagerHostApi();

  static IOSWebStorageManager? _instance;

  ///Gets the WebStorage manager shared instance.
  static IOSWebStorageManager instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static IOSWebStorageManager _init() {
    _instance = IOSWebStorageManager(
      const IOSWebStorageManagerCreationParams(PlatformWebStorageManagerCreationParams()),
    );
    return _instance!;
  }

  static IOSWebStorageManager? _static;

  /// Provide static access.
  factory IOSWebStorageManager.static() {
    _static ??= IOSWebStorageManager(
      const IOSWebStorageManagerCreationParams(PlatformWebStorageManagerCreationParams()),
    );
    return _static!;
  }

  static List<String> _nativeDataTypes(Set<WebsiteDataType> dataTypes) =>
      dataTypes.where((type) => type.isSupported()).map((type) => type.toNativeValue()).nonNulls.toList();

  @override
  Future<List<WebsiteDataRecord>> fetchDataRecords({required Set<WebsiteDataType> dataTypes}) async {
    final records = await _hostApi.fetchDataRecords(_nativeDataTypes(dataTypes));
    return [
      for (final record in records)
        WebsiteDataRecord(
          displayName: record.displayName,
          dataTypes: record.dataTypes.map(WebsiteDataType.fromNativeValue).nonNulls.toSet(),
        ),
    ];
  }

  @override
  Future<void> removeDataFor({
    required Set<WebsiteDataType> dataTypes,
    required List<WebsiteDataRecord> dataRecords,
  }) => _hostApi.removeDataFor(
    _nativeDataTypes(dataTypes),
    dataRecords.map((record) => record.displayName).nonNulls.toList(),
  );

  @override
  Future<void> removeDataModifiedSince({required Set<WebsiteDataType> dataTypes, required DateTime date}) =>
      _hostApi.removeDataModifiedSince(_nativeDataTypes(dataTypes), date.millisecondsSinceEpoch);

  @override
  void dispose() {
    // The host API is shared by the plugin.
  }
}
