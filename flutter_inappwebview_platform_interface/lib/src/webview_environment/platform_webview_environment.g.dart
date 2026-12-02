// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform_webview_environment.dart';

// **************************************************************************
// SupportedPlatformsGenerator
// **************************************************************************

extension _PlatformWebViewEnvironmentCreationParamsClassSupported
    on PlatformWebViewEnvironmentCreationParams {
  static bool isClassSupported({TargetPlatform? platform}) {
    return false;
  }
}

///List of [PlatformWebViewEnvironmentCreationParams]'s properties that can be used to check i they are supported or not by the current platform.
enum PlatformWebViewEnvironmentCreationParamsProperty {
  ///Can be used to check if the [PlatformWebViewEnvironmentCreationParams.settings] property is supported at runtime.
  ///
  settings,
}

extension _PlatformWebViewEnvironmentCreationParamsPropertySupported
    on PlatformWebViewEnvironmentCreationParams {
  static bool isPropertySupported(
    PlatformWebViewEnvironmentCreationParamsProperty property, {
    TargetPlatform? platform,
  }) {
    switch (property) {
      case PlatformWebViewEnvironmentCreationParamsProperty.settings:
        return false;
    }
  }
}

extension _PlatformWebViewEnvironmentClassSupported
    on PlatformWebViewEnvironment {
  static bool isClassSupported({TargetPlatform? platform}) {
    return false;
  }
}

///List of [PlatformWebViewEnvironment]'s properties that can be used to check i they are supported or not by the current platform.
enum PlatformWebViewEnvironmentProperty {
  ///Can be used to check if the [PlatformWebViewEnvironment.id] property is supported at runtime.
  ///
  id,

  ///Can be used to check if the [PlatformWebViewEnvironment.onBrowserProcessExited] property is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.onBrowserProcessExited.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [detail]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isPropertySupported] method to check if this property is supported at runtime.
  ///{@endtemplate}
  onBrowserProcessExited,

  ///Can be used to check if the [PlatformWebViewEnvironment.onNewBrowserVersionAvailable] property is supported at runtime.
  ///
  onNewBrowserVersionAvailable,

  ///Can be used to check if the [PlatformWebViewEnvironment.onProcessInfosChanged] property is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.onProcessInfosChanged.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [detail]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isPropertySupported] method to check if this property is supported at runtime.
  ///{@endtemplate}
  onProcessInfosChanged,
}

extension _PlatformWebViewEnvironmentPropertySupported
    on PlatformWebViewEnvironment {
  static bool isPropertySupported(
    PlatformWebViewEnvironmentProperty property, {
    TargetPlatform? platform,
  }) {
    switch (property) {
      case PlatformWebViewEnvironmentProperty.id:
        return false;
      case PlatformWebViewEnvironmentProperty.onBrowserProcessExited:
        return false;
      case PlatformWebViewEnvironmentProperty.onNewBrowserVersionAvailable:
        return false;
      case PlatformWebViewEnvironmentProperty.onProcessInfosChanged:
        return false;
    }
  }
}

///List of [PlatformWebViewEnvironment]'s methods that can be used to check if they are supported or not by the current platform.
enum PlatformWebViewEnvironmentMethod {
  ///Can be used to check if the [PlatformWebViewEnvironment.compareBrowserVersions] method is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.compareBrowserVersions.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [version1]: all platforms
  ///- [version2]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isMethodSupported] method to check if this method is supported at runtime.
  ///{@endtemplate}
  compareBrowserVersions,

  ///Can be used to check if the [PlatformWebViewEnvironment.create] method is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.create.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [settings]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isMethodSupported] method to check if this method is supported at runtime.
  ///{@endtemplate}
  create,

  ///Can be used to check if the [PlatformWebViewEnvironment.dispose] method is supported at runtime.
  ///
  dispose,

  ///Can be used to check if the [PlatformWebViewEnvironment.getAvailableVersion] method is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.getAvailableVersion.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [browserExecutableFolder]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isMethodSupported] method to check if this method is supported at runtime.
  ///{@endtemplate}
  getAvailableVersion,

  ///Can be used to check if the [PlatformWebViewEnvironment.getCacheModel] method is supported at runtime.
  ///
  getCacheModel,

  ///Can be used to check if the [PlatformWebViewEnvironment.getFailureReportFolderPath] method is supported at runtime.
  ///
  getFailureReportFolderPath,

  ///Can be used to check if the [PlatformWebViewEnvironment.getProcessInfos] method is supported at runtime.
  ///
  getProcessInfos,

  ///Can be used to check if the [PlatformWebViewEnvironment.getSpellCheckingLanguages] method is supported at runtime.
  ///
  getSpellCheckingLanguages,

  ///Can be used to check if the [PlatformWebViewEnvironment.isAutomationAllowed] method is supported at runtime.
  ///
  isAutomationAllowed,

  ///Can be used to check if the [PlatformWebViewEnvironment.isInterfaceSupported] method is supported at runtime.
  ///
  ///{@template flutter_inappwebview_platform_interface.PlatformWebViewEnvironment.isInterfaceSupported.supported_platforms}
  ///**Parameters - Officially Supported Platforms/Implementations**:
  ///- [interface]: all platforms
  ///
  ///Use the [PlatformWebViewEnvironment.isMethodSupported] method to check if this method is supported at runtime.
  ///{@endtemplate}
  isInterfaceSupported,

  ///Can be used to check if the [PlatformWebViewEnvironment.isSpellCheckingEnabled] method is supported at runtime.
  ///
  isSpellCheckingEnabled,
}

extension _PlatformWebViewEnvironmentMethodSupported
    on PlatformWebViewEnvironment {
  static bool isMethodSupported(
    PlatformWebViewEnvironmentMethod method, {
    TargetPlatform? platform,
  }) {
    switch (method) {
      case PlatformWebViewEnvironmentMethod.compareBrowserVersions:
        return false;
      case PlatformWebViewEnvironmentMethod.create:
        return false;
      case PlatformWebViewEnvironmentMethod.dispose:
        return false;
      case PlatformWebViewEnvironmentMethod.getAvailableVersion:
        return false;
      case PlatformWebViewEnvironmentMethod.getCacheModel:
        return false;
      case PlatformWebViewEnvironmentMethod.getFailureReportFolderPath:
        return false;
      case PlatformWebViewEnvironmentMethod.getProcessInfos:
        return false;
      case PlatformWebViewEnvironmentMethod.getSpellCheckingLanguages:
        return false;
      case PlatformWebViewEnvironmentMethod.isAutomationAllowed:
        return false;
      case PlatformWebViewEnvironmentMethod.isInterfaceSupported:
        return false;
      case PlatformWebViewEnvironmentMethod.isSpellCheckingEnabled:
        return false;
    }
  }
}
