import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/android_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/AndroidApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
// The target identifies the existing manager or view instance. Each operation
// has a separate Pigeon channel. Map payloads keep the platform model codecs
// shared with the existing Android controllers.
@HostApi()
// Every command moved to a typed HostApi (slice 4e1): no command is left.
abstract class AndroidCommands {}

// Every event moved to a typed FlutterApi (the WebView events, slice 4e2): no
// event is left. The adapter infrastructure goes away in slice 5.
@FlutterApi()
abstract class AndroidEvents {}
