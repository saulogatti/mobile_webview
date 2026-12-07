// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_inappwebview_example/models/setting_definition.dart';
import 'package:flutter_inappwebview_example/utils/settings_definitions.dart';

void main() {
  test('getSettingDefinitions returns expected categories', () {
    final definitions = getSettingDefinitions();

    expect(definitions, isNotEmpty);
    expect(definitions.keys, containsAll(['General', 'Security', 'Cache']));
  });

  test('definitions contain expected types', () {
    final definitions = getSettingDefinitions();
    final general = definitions['General'];

    expect(general, isNotNull);
    expect(general!.first.type, SettingType.boolean);
  });

  test('enum-like setting definitions use enum values lists', () {
    final definitions = getSettingDefinitions();
    final security = definitions['Security'];
    final cache = definitions['Cache'];

    expect(security, isNotNull);
    expect(cache, isNotNull);

    final mixedContent = security!.firstWhere(
      (definition) =>
          definition.property == InAppWebViewSettingsProperty.mixedContentMode,
    );
    final cacheMode = cache!.firstWhere(
      (definition) =>
          definition.property == InAppWebViewSettingsProperty.cacheMode,
    );

    expect(mixedContent.enumValues, unorderedEquals(MixedContentMode.values));
    expect(cacheMode.enumValues, unorderedEquals(CacheMode.values));
  });

  test('enumValues fields are lists when provided', () {
    final definitions = getSettingDefinitions();

    for (final category in definitions.values) {
      for (final definition in category) {
        expect(definition.enumValues, anyOf(isNull, isA<List>()));
      }
    }
  });
}
