package com.pichillilorenzo.flutter_inappwebview_android.pigeon;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Bridges Pigeon values to the legacy parsers.
 *
 * <p>Pigeon encodes every Dart {@code int} as an int64, so ints inside an untyped
 * {@code Map}/{@code List} argument arrive as {@link Long}. The settings, user
 * script, context menu and menu item parsers still cast them to
 * {@code Integer}/{@code int}, as the standard Flutter codec used to send small
 * ints. Any typed API that hands a raw map to those parsers must pass it through
 * {@link #restoreMap(Map)} first.
 */
public final class PigeonValues {
  private PigeonValues() {}

  /** Copy of {@code map} with every int-range {@link Long} turned into an {@link Integer}. */
  @SuppressWarnings("unchecked")
  @NonNull
  public static HashMap<String, Object> restoreMap(@NonNull Map<String, Object> map) {
    return (HashMap<String, Object>) restoreFlutterValue(map);
  }

  /** Same as {@link #restoreMap(Map)} for a nullable map. */
  @Nullable
  public static HashMap<String, Object> restoreNullableMap(@Nullable Map<String, Object> map) {
    return map == null ? null : restoreMap(map);
  }

  /**
   * Turns int-range {@link Long} values into {@link Integer}, recursively through
   * maps and lists. Maps are copied into a {@link HashMap}; lists are updated in place.
   */
  @Nullable
  @SuppressWarnings("unchecked")
  public static Object restoreFlutterValue(@Nullable Object value) {
    if (value instanceof Long) {
      long number = (Long) value;
      if (number >= Integer.MIN_VALUE && number <= Integer.MAX_VALUE) {
        return Integer.valueOf((int) number);
      }
    } else if (value instanceof Map) {
      Map<Object, Object> map = (Map<Object, Object>) value;
      Map<Object, Object> restored = new HashMap<>(map.size());
      for (Map.Entry<Object, Object> entry : map.entrySet()) {
        restored.put(restoreFlutterValue(entry.getKey()), restoreFlutterValue(entry.getValue()));
      }
      return restored;
    } else if (value instanceof List) {
      List<Object> list = (List<Object>) value;
      for (int index = 0; index < list.size(); index++) {
        list.set(index, restoreFlutterValue(list.get(index)));
      }
    }
    return value;
  }
}
