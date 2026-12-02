// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform_web_notification_controller.dart';

// **************************************************************************
// SupportedPlatformsGenerator
// **************************************************************************

extension _PlatformWebNotificationControllerCreationParamsClassSupported
    on PlatformWebNotificationControllerCreationParams {
  static bool isClassSupported({TargetPlatform? platform}) {
    return false;
  }
}

///List of [PlatformWebNotificationControllerCreationParams]'s properties that can be used to check i they are supported or not by the current platform.
enum PlatformWebNotificationControllerCreationParamsProperty {
  ///Can be used to check if the [PlatformWebNotificationControllerCreationParams.id] property is supported at runtime.
  ///
  id,

  ///Can be used to check if the [PlatformWebNotificationControllerCreationParams.notification] property is supported at runtime.
  ///
  notification,
}

extension _PlatformWebNotificationControllerCreationParamsPropertySupported
    on PlatformWebNotificationControllerCreationParams {
  static bool isPropertySupported(
    PlatformWebNotificationControllerCreationParamsProperty property, {
    TargetPlatform? platform,
  }) {
    switch (property) {
      case PlatformWebNotificationControllerCreationParamsProperty.id:
        return false;
      case PlatformWebNotificationControllerCreationParamsProperty.notification:
        return false;
    }
  }
}

extension _PlatformWebNotificationControllerClassSupported
    on PlatformWebNotificationController {
  static bool isClassSupported({TargetPlatform? platform}) {
    return false;
  }
}

///List of [PlatformWebNotificationController]'s properties that can be used to check i they are supported or not by the current platform.
enum PlatformWebNotificationControllerProperty {
  ///Can be used to check if the [PlatformWebNotificationController.onClose] property is supported at runtime.
  ///
  onClose,
}

extension _PlatformWebNotificationControllerPropertySupported
    on PlatformWebNotificationController {
  static bool isPropertySupported(
    PlatformWebNotificationControllerProperty property, {
    TargetPlatform? platform,
  }) {
    switch (property) {
      case PlatformWebNotificationControllerProperty.onClose:
        return false;
    }
  }
}

///List of [PlatformWebNotificationController]'s methods that can be used to check if they are supported or not by the current platform.
enum PlatformWebNotificationControllerMethod {
  ///Can be used to check if the [PlatformWebNotificationController.dispose] method is supported at runtime.
  ///
  dispose,

  ///Can be used to check if the [PlatformWebNotificationController.reportClicked] method is supported at runtime.
  ///
  reportClicked,

  ///Can be used to check if the [PlatformWebNotificationController.reportClosed] method is supported at runtime.
  ///
  reportClosed,

  ///Can be used to check if the [PlatformWebNotificationController.reportShown] method is supported at runtime.
  ///
  reportShown,
}

extension _PlatformWebNotificationControllerMethodSupported
    on PlatformWebNotificationController {
  static bool isMethodSupported(
    PlatformWebNotificationControllerMethod method, {
    TargetPlatform? platform,
  }) {
    switch (method) {
      case PlatformWebNotificationControllerMethod.dispose:
        return false;
      case PlatformWebNotificationControllerMethod.reportClicked:
        return false;
      case PlatformWebNotificationControllerMethod.reportClosed:
        return false;
      case PlatformWebNotificationControllerMethod.reportShown:
        return false;
    }
  }
}
