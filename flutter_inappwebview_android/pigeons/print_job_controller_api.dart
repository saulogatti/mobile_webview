import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/print_job_controller_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/PrintJobControllerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Snapshot of `android.print.PrintJobInfo`. [state] is the native
/// `PrintJobInfo` state value and [printerId] the local id of the printer.
/// [attributes] is the `PrintAttributes` map (colorMode, duplex, orientation,
/// mediaSize, resolution and margins) read by `PrintJobAttributes.fromMap`.
class AndroidPrintJobInfo {
  AndroidPrintJobInfo({
    required this.state,
    required this.copies,
    required this.creationTime,
    required this.label,
    this.numberOfPages,
    this.printerId,
    this.attributes,
  });

  int state;
  int copies;
  int creationTime;
  String label;
  int? numberOfPages;
  String? printerId;
  Map<String?, Object?>? attributes;
}

/// Per-instance API (`messageChannelSuffix` = print job id). `getInfo` is null
/// when the job is not set.
@HostApi()
abstract class PrintJobControllerHostApi {
  void cancel();

  void restart();

  AndroidPrintJobInfo? getInfo();

  void dispose();
}

/// Java to Dart events of one print job (`messageChannelSuffix` = print job id).
@FlutterApi()
abstract class PrintJobControllerFlutterApi {
  void onComplete(bool completed, String? error);
}
