// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'print_job_info.dart';

// **************************************************************************
// ExchangeableObjectGenerator
// **************************************************************************

///Class representing the description of a [PlatformPrintJobController].
///Note that the print jobs state may change over time and this class represents a snapshot of this state.
class PrintJobInfo {
  ///The attributes of a print job.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  PrintJobAttributes? attributes;

  ///How many copies to print.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  int? copies;

  ///The timestamp when the print job was created.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  int? creationTime;

  ///The human readable print job label.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  String? label;

  ///The number of pages to print.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  int? numberOfPages;

  ///The printer object to be used for printing.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  Printer? printer;

  ///The state of the print job.
  ///
  ///**Officially Supported Platforms/Implementations**:
  ///- Android native WebView
  ///- iOS
  PrintJobState? state;
  PrintJobInfo({
    this.attributes,
    this.copies,
    this.creationTime,
    this.label,
    this.numberOfPages,
    this.printer,
    this.state,
  });

  ///Gets a possible [PrintJobInfo] instance from a [Map] value.
  static PrintJobInfo? fromMap(
    Map<String, dynamic>? map, {
    EnumMethod? enumMethod,
  }) {
    if (map == null) {
      return null;
    }
    final instance = PrintJobInfo(
      attributes: PrintJobAttributes.fromMap(
        map['attributes']?.cast<String, dynamic>(),
        enumMethod: enumMethod,
      ),
      copies: map['copies'],
      creationTime: map['creationTime'],
      label: map['label'],
      numberOfPages: map['numberOfPages'],
      printer: Printer.fromMap(
        map['printer']?.cast<String, dynamic>(),
        enumMethod: enumMethod,
      ),
      state: switch (enumMethod ?? EnumMethod.nativeValue) {
        EnumMethod.nativeValue => PrintJobState.fromNativeValue(map['state']),
        EnumMethod.value => PrintJobState.fromValue(map['state']),
        EnumMethod.name => PrintJobState.byName(map['state']),
      },
    );
    return instance;
  }

  ///Converts instance to a map.
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    return {
      "attributes": attributes?.toMap(enumMethod: enumMethod),
      "copies": copies,
      "creationTime": creationTime,
      "label": label,
      "numberOfPages": numberOfPages,
      "printer": printer?.toMap(enumMethod: enumMethod),
      "state": switch (enumMethod ?? EnumMethod.nativeValue) {
        EnumMethod.nativeValue => state?.toNativeValue(),
        EnumMethod.value => state?.toValue(),
        EnumMethod.name => state?.name(),
      },
    };
  }

  ///Converts instance to a map.
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'PrintJobInfo{attributes: $attributes, copies: $copies, creationTime: $creationTime, label: $label, numberOfPages: $numberOfPages, printer: $printer, state: $state}';
  }
}
