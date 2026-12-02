// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_style_mask.dart';

// **************************************************************************
// ExchangeableEnumGenerator
// **************************************************************************

///Class that represents the flags that describe the browser window’s current style, such as if it’s resizable or in full-screen mode.
class WindowStyleMask {
  final int _value;
  final int? _nativeValue;
  const WindowStyleMask._internal(this._value, this._nativeValue);
  // ignore: unused_element
  factory WindowStyleMask._internalMultiPlatform(
    int value,
    Function nativeValue,
  ) => WindowStyleMask._internal(value, nativeValue());

  ///The window displays none of the usual peripheral elements. Useful only for display or caching purposes.
  static final BORDERLESS = WindowStyleMask._internalMultiPlatform(0, () {
    return null;
  });

  ///The window displays a close button.
  static final CLOSABLE = WindowStyleMask._internalMultiPlatform(2, () {
    return null;
  });

  ///The window is a document-modal panel.
  static final DOC_MODAL_WINDOW = WindowStyleMask._internalMultiPlatform(
    64,
    () {
      return null;
    },
  );

  ///The window can appear full screen. A fullscreen window does not draw its title bar, and may have special handling for its toolbar.
  static final FULLSCREEN = WindowStyleMask._internalMultiPlatform(16384, () {
    return null;
  });

  ///When set, the window’s contentView consumes the full size of the window.
  ///Although you can combine this constant with other window style masks, it is respected only for windows with a title bar.
  ///Note that using this mask opts in to layer-backing.
  static final FULL_SIZE_CONTENT_VIEW = WindowStyleMask._internalMultiPlatform(
    32768,
    () {
      return null;
    },
  );

  ///The window is a HUD panel.
  static final HUD_WINDOW = WindowStyleMask._internalMultiPlatform(8192, () {
    return null;
  });

  ///The window displays a minimize button.
  static final MINIATURIZABLE = WindowStyleMask._internalMultiPlatform(4, () {
    return null;
  });

  ///The window is a panel that does not activate the owning app.
  static final NONACTIVATING_PANEL = WindowStyleMask._internalMultiPlatform(
    128,
    () {
      return null;
    },
  );

  ///The window can be resized by the user.
  static final RESIZABLE = WindowStyleMask._internalMultiPlatform(8, () {
    return null;
  });

  ///The window displays a title bar.
  static final TITLED = WindowStyleMask._internalMultiPlatform(1, () {
    return null;
  });

  ///The window is a panel.
  static final UTILITY_WINDOW = WindowStyleMask._internalMultiPlatform(16, () {
    return null;
  });

  ///Set of all values of [WindowStyleMask].
  static final Set<WindowStyleMask> values = [
    WindowStyleMask.BORDERLESS,
    WindowStyleMask.CLOSABLE,
    WindowStyleMask.DOC_MODAL_WINDOW,
    WindowStyleMask.FULLSCREEN,
    WindowStyleMask.FULL_SIZE_CONTENT_VIEW,
    WindowStyleMask.HUD_WINDOW,
    WindowStyleMask.MINIATURIZABLE,
    WindowStyleMask.NONACTIVATING_PANEL,
    WindowStyleMask.RESIZABLE,
    WindowStyleMask.TITLED,
    WindowStyleMask.UTILITY_WINDOW,
  ].toSet();

  ///Gets a possible [WindowStyleMask] instance from [int] value.
  static WindowStyleMask? fromValue(int? value) {
    if (value != null) {
      try {
        return WindowStyleMask.values.firstWhere(
          (element) => element.toValue() == value,
        );
      } catch (e) {
        return WindowStyleMask._internal(value, value);
      }
    }
    return null;
  }

  ///Gets a possible [WindowStyleMask] instance from a native value.
  static WindowStyleMask? fromNativeValue(int? value) {
    if (value != null) {
      try {
        return WindowStyleMask.values.firstWhere(
          (element) => element.toNativeValue() == value,
        );
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// Gets a possible [WindowStyleMask] instance value with name [name].
  ///
  /// Goes through [WindowStyleMask.values] looking for a value with
  /// name [name], as reported by [WindowStyleMask.name].
  /// Returns the first value with the given name, otherwise `null`.
  static WindowStyleMask? byName(String? name) {
    if (name != null) {
      try {
        return WindowStyleMask.values.firstWhere(
          (element) => element.name() == name,
        );
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// Creates a map from the names of [WindowStyleMask] values to the values.
  ///
  /// The collection that this method is called on is expected to have
  /// values with distinct names, like the `values` list of an enum class.
  /// Only one value for each name can occur in the created map,
  /// so if two or more values have the same name (either being the
  /// same value, or being values of different enum type), at most one of
  /// them will be represented in the returned map.
  static Map<String, WindowStyleMask> asNameMap() => <String, WindowStyleMask>{
    for (final value in WindowStyleMask.values) value.name(): value,
  };

  ///Gets [int] value.
  int toValue() => _value;

  ///Gets [int] native value if supported by the current platform, otherwise `null`.
  int? toNativeValue() => _nativeValue;

  ///Gets the name of the value.
  String name() {
    switch (_value) {
      case 0:
        return 'BORDERLESS';
      case 2:
        return 'CLOSABLE';
      case 64:
        return 'DOC_MODAL_WINDOW';
      case 16384:
        return 'FULLSCREEN';
      case 32768:
        return 'FULL_SIZE_CONTENT_VIEW';
      case 8192:
        return 'HUD_WINDOW';
      case 4:
        return 'MINIATURIZABLE';
      case 128:
        return 'NONACTIVATING_PANEL';
      case 8:
        return 'RESIZABLE';
      case 1:
        return 'TITLED';
      case 16:
        return 'UTILITY_WINDOW';
    }
    return _value.toString();
  }

  @override
  int get hashCode => _value.hashCode;

  @override
  bool operator ==(value) => value == _value;

  WindowStyleMask operator |(WindowStyleMask value) =>
      WindowStyleMask._internal(
        value.toValue() | _value,
        value.toNativeValue() != null && _nativeValue != null
            ? value.toNativeValue()! | _nativeValue!
            : null,
      );

  ///Checks if the value is supported by the [defaultTargetPlatform].
  bool isSupported() {
    return _nativeValue != null;
  }

  @override
  String toString() {
    return name();
  }
}
