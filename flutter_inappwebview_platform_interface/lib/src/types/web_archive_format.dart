// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_internal_annotations/flutter_inappwebview_internal_annotations.dart';

part 'web_archive_format.g.dart';

///Class that represents the known Web Archive formats used when saving a web page.
@ExchangeableEnum()
class WebArchiveFormat_ {
  // ignore: unused_field
  final String _value;
  // ignore: unused_field
  final String? _nativeValue = null;
  const WebArchiveFormat_._internal(this._value);

  ///MHT (MIME HTML) is a web Archive format that saves a web page's HTML code, images, CSS, and scripts into one document, allowing for offline viewing.
  @EnumSupportedPlatforms(
    platforms: [EnumAndroidPlatform()],
  )
  static const MHT = WebArchiveFormat_._internal("mht");

  ///WebArchive is a web Archive format used primarily on iOS and macOS platforms to save web pages, including HTML content, images, stylesheets, and scripts, into a single file for offline access.
  @EnumSupportedPlatforms(platforms: [EnumIOSPlatform()])
  static const WEBARCHIVE = WebArchiveFormat_._internal("webarchive");
}
