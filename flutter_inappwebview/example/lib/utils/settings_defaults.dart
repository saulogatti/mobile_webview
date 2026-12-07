// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

InAppWebViewSettings defaultInAppWebViewSettings() {
  return InAppWebViewSettings();
}

Map<String, dynamic> defaultInAppWebViewSettingsMap() {
  return defaultInAppWebViewSettings().toMap(
    enumMethod: EnumMethod.nativeValue,
  );
}
