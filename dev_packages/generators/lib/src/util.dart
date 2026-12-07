// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:collection/collection.dart';
import 'package:flutter_inappwebview_internal_annotations/flutter_inappwebview_internal_annotations.dart';
import 'package:source_gen/source_gen.dart';

const _annotationsPackage = 'flutter_inappwebview_internal_annotations';

final _coreCheckerObjectMethod =
    TypeChecker.typeNamedLiterally('ExchangeableObjectMethod', inPackage: _annotationsPackage);

/// This fork ships only the Android and iOS implementations, and the
/// annotations package only defines those two platforms. The filter stays as
/// a guard: any other platform entry never reaches the generated docs,
/// support checks or native values.
const _mobileTargetPlatformNames = {
  kTargetPlatformNameAndroid,
  kTargetPlatformNameIOS,
};

abstract class Util {
  /// Keeps only the Android and iOS entries of an annotation's `platforms`.
  static List<DartObject> mobilePlatforms(Iterable<DartObject> platforms) {
    return platforms
        .where((p) => _mobileTargetPlatformNames
            .contains(p.getField('targetPlatformName')?.toStringValue()))
        .toList();
  }

  /// Returns the `platforms` of [checker]'s annotation on [element], already
  /// filtered by [mobilePlatforms]. `null` when [element] has no annotation.
  static List<DartObject>? annotationPlatforms(
      TypeChecker checker, Element element) {
    final platforms = checker
        .firstAnnotationOfExact(element)
        ?.getField('platforms')
        ?.toListValue();
    return platforms == null ? null : mobilePlatforms(platforms);
  }

  static bool typeIsNullable(DartType type) {
    return type.nullabilitySuffix != NullabilitySuffix.none ||
        type.toString() == 'dynamic';
  }

  static bool methodHasIgnore(MethodElement method) {
    return _coreCheckerObjectMethod
            .firstAnnotationOf(method)
            ?.getField("ignore")
            ?.toBoolValue() ==
        true;
  }

  static ClassElement? getClassElement(Element element) {
    if (element is ClassElement) {
      return element;
    }
    if (element.enclosingElement != null) {
      return getClassElement(element.enclosingElement!);
    }
    return null;
  }

  static String? getSupportedDocs(TypeChecker checker, Element element) {
    final platformSupportedList = <String>[];
    final platforms = annotationPlatforms(checker, element) ?? <DartObject>[];

    final classElement = getClassElement(element);
    List<DartObject> classElementPlatforms = [];
    if (classElement != null) {
      classElementPlatforms =
          annotationPlatforms(checker, classElement) ?? <DartObject>[];
    }
    for (var platform in platforms) {
      final classElementPlatform = classElementPlatforms
          .firstWhereOrNull((p) => p.type == platform.type);
      final classElementPlatformName =
          classElementPlatform?.getField("name")!.toStringValue()!;
      var platformName = platform.getField("name")!.toStringValue()!;
      if (classElementPlatformName != null &&
          kPlatformNameValues.contains(platformName) &&
          !kPlatformNameValues.contains(classElementPlatformName)) {
        platformName = classElementPlatformName;
      }
      final apiName = platform.getField("apiName")?.toStringValue();
      final apiUrl = platform.getField("apiUrl")?.toStringValue();
      final available = platform.getField("available")?.toStringValue();
      final requiresSameOrigin =
          platform.getField("requiresSameOrigin")?.toBoolValue() ?? false;
      var api = available != null ? "$available+ " : "";
      if (requiresSameOrigin) {
        api += "but requires same origin";
        if (apiName != null || apiUrl != null) {
          api += " ";
        }
      }
      if (apiName != null && apiUrl != null) {
        api += "([Official API - $apiName]($apiUrl))";
      } else if (apiName != null) {
        api += "(Official API - $apiName)";
      } else if (apiUrl != null) {
        api += "([Official API]($apiUrl))";
      }

      var platformNote = "";
      final note = platform.getField("note")?.toStringValue();
      if (note != null) {
        final noteLines = note.split("\n");
        platformNote += noteLines[0].trim();
        for (int i = 1; i < noteLines.length; i++) {
          platformNote += " ${noteLines[i].trim()}";
        }
      }

      platformSupportedList.add(
          "///- ${(platformName + ' ' + api).trim()}${platformNote.isNotEmpty ? ":\n///    - " + platformNote : ""}");
    }
    if (platformSupportedList.isNotEmpty) {
      return """///
        ///**Officially Supported Platforms/Implementations**:
        ${platformSupportedList.join("\n")}""";
    }
    return null;
  }

  static String? getParameterSupportedDocs(
      TypeChecker checker, List<FormalParameterElement> parameters,
      [Map<String, List<DartObject>>? workaroundPlatforms]) {
    final nonDeprecatedParameters =
        parameters.where((p) => !p.metadata.hasDeprecated).toList();
    if (nonDeprecatedParameters.isEmpty) {
      return null;
    }

    final classElement = getClassElement(nonDeprecatedParameters.first);
    List<DartObject> classElementPlatforms = [];
    if (classElement != null) {
      classElementPlatforms =
          annotationPlatforms(checker, classElement) ?? <DartObject>[];
    }

    var docs =
        "///**Parameters - Officially Supported Platforms/Implementations**:";
    for (final parameter in nonDeprecatedParameters) {
      final annotated = checker
              .firstAnnotationOfExact(parameter)
              ?.getField('platforms')
              ?.toListValue() ??
          workaroundPlatforms?[parameter.name] ??
          <DartObject>[];
      final platforms = mobilePlatforms(annotated);
      if (annotated.isEmpty) {
        docs += "\n///- [${parameter.name}]: all platforms";
      } else if (platforms.isEmpty) {
        docs += "\n///- [${parameter.name}]: not supported on Android or iOS";
      } else {
        docs += "\n///- [${parameter.name}]: ";

        for (var platform in platforms) {
          final classElementPlatform = classElementPlatforms
              .firstWhereOrNull((p) => p.type == platform.type);
          final classElementPlatformName =
              classElementPlatform?.getField("name")!.toStringValue()!;
          var platformName = platform.getField("name")!.toStringValue();
          if (classElementPlatformName != null &&
              kPlatformNameValues.contains(platformName) &&
              !kPlatformNameValues.contains(classElementPlatformName)) {
            platformName = classElementPlatformName;
          }
          final apiName = platform.getField("apiName")?.toStringValue();
          final apiUrl = platform.getField("apiUrl")?.toStringValue();
          final available = platform.getField("available")?.toStringValue();
          final requiresSameOrigin =
              platform.getField("requiresSameOrigin")?.toBoolValue() ?? false;
          var api = available != null ? "$available+ " : "";
          if (requiresSameOrigin) {
            api += "but requires same origin";
            if (apiName != null || apiUrl != null) {
              api += " ";
            }
          }
          if (apiName != null && apiUrl != null) {
            api += "([Official API - $apiName]($apiUrl))";
          } else if (apiName != null) {
            api += "(Official API - $apiName)";
          } else if (apiUrl != null) {
            api += "([Official API]($apiUrl))";
          }
          docs += "\n///    - $platformName $api";

          final note = platform.getField("note")?.toStringValue();
          if (note != null) {
            docs += ": ";
            final noteLines = note.split("\n");
            docs += noteLines[0].trim();
            for (int i = 1; i < noteLines.length; i++) {
              docs += " ${noteLines[i].trim()}";
            }
          }
        }
      }
    }
    return docs;
  }

  static Iterable<DartType> getGenericTypes(DartType type) {
    return type is ParameterizedType ? type.typeArguments : const [];
  }

  static bool canHaveGenerics(DartType type) {
    final element = type.element;
    if (element is ClassElement) {
      return element.typeParameters.isNotEmpty;
    }
    return false;
  }

  static bool isDartCoreType(DartType type) {
    return type.isDartCoreBool ||
        type.isDartCoreDouble ||
        type.isDartCoreEnum ||
        type.isDartCoreFunction ||
        type.isDartCoreInt ||
        type.isDartCoreIterable ||
        type.isDartCoreList ||
        type.isDartCoreMap ||
        type.isDartCoreNull ||
        type.isDartCoreNum ||
        type.isDartCoreObject ||
        type.isDartCoreSet ||
        type.isDartCoreString ||
        type.isDartCoreSymbol ||
        type is DynamicType;
  }
}
