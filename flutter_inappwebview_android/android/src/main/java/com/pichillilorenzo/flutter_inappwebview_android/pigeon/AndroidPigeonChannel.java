package com.pichillilorenzo.flutter_inappwebview_android.pigeon;

import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.AndroidApi.AndroidCommands;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.AndroidApi.AndroidEvents;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.AndroidApi.FlutterError;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.AndroidApi.NullableResult;

import java.util.HashMap;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Adapts the Android controllers to Pigeon while preserving their dispatcher contracts. */
public final class AndroidPigeonChannel extends MethodChannel {
  private static final String NOT_IMPLEMENTED = "android-pigeon-unimplemented";
  // The Flutter messenger and channel handlers are used on the platform thread.
  private static final Map<BinaryMessenger, CommandRegistry> REGISTRIES = new IdentityHashMap<>();

  private final BinaryMessenger messenger;
  private final String target;
  private final AndroidEvents events;

  public AndroidPigeonChannel(@NonNull BinaryMessenger messenger, @NonNull String target) {
    super(messenger, target);
    this.messenger = messenger;
    this.target = target;
    this.events = new AndroidEvents(messenger);
  }

  public static void detach(@NonNull BinaryMessenger messenger) {
    if (REGISTRIES.remove(messenger) != null) {
      AndroidCommands.setUp(messenger, null);
    }
  }

  @Override
  public void setMethodCallHandler(@Nullable MethodCallHandler handler) {
    CommandRegistry registry = REGISTRIES.get(messenger);
    if (handler != null) {
      if (registry == null) {
        registry = new CommandRegistry();
        REGISTRIES.put(messenger, registry);
        AndroidCommands.setUp(messenger, registry);
      }
      registry.bindings.put(target, new Binding(this, handler));
    } else if (registry != null) {
      Binding binding = registry.bindings.get(target);
      if (binding != null && binding.owner == this) {
        registry.bindings.remove(target);
      }
    }
  }

  @Override
  public void invokeMethod(@NonNull String method, @Nullable Object arguments) {
    invokeMethod(method, arguments, null);
  }

  @Override
  @SuppressWarnings("unchecked")
  public void invokeMethod(@NonNull String method, @Nullable Object arguments,
      @Nullable Result callback) {
    boolean sent = AndroidRoutes.invokeEvent(events, method, target,
        (Map<String, Object>) arguments, new NullableResult<Object>() {
          @Override
          public void success(@Nullable Object value) {
            if (callback != null) {
              callback.success(restoreFlutterValue(value));
            }
          }

          @Override
          public void error(@NonNull Throwable error) {
            if (callback == null) {
              return;
            }
            if (error instanceof FlutterError) {
              FlutterError flutterError = (FlutterError) error;
              if (NOT_IMPLEMENTED.equals(flutterError.code) || "channel-error".equals(flutterError.code)) {
                callback.notImplemented();
              } else {
                callback.error(flutterError.code, flutterError.getMessage(),
                    restoreFlutterValue(flutterError.details));
              }
            } else {
              callback.error("error", error.getMessage(), null);
            }
          }
        });
    if (!sent && callback != null) {
      callback.notImplemented();
    }
  }

  // Pigeon encodes every Dart int as int64. Existing dispatchers use the Flutter
  // codec's original distinction between Integer and Long, including in maps.
  @Nullable
  @SuppressWarnings("unchecked")
  private static Object restoreFlutterValue(@Nullable Object value) {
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

  private static final class CommandRegistry extends AndroidRoutes.CommandForwarder {
    final Map<String, Binding> bindings = new HashMap<>();

    @Override
    void dispatch(String method, String target, Map<String, Object> arguments,
        NullableResult<Object> result) {
      Binding binding = bindings.get(target);
      if (binding == null) {
        result.error(new FlutterError(NOT_IMPLEMENTED, null, null));
        return;
      }
      try {
        binding.handler.onMethodCall(new MethodCall(method, restoreFlutterValue(arguments)), new Result() {
          @Override
          public void success(@Nullable Object value) {
            result.success(value);
          }

          @Override
          public void error(@NonNull String code, @Nullable String message, @Nullable Object details) {
            result.error(new FlutterError(code, message, details));
          }

          @Override
          public void notImplemented() {
            result.error(new FlutterError(NOT_IMPLEMENTED, null, null));
          }
        });
      } catch (RuntimeException error) {
        Log.e("AndroidPigeonChannel", "Failed to handle " + method, error);
        result.error(new FlutterError("error", error.getMessage(), null));
      }
    }
  }

  private static final class Binding {
    final AndroidPigeonChannel owner;
    final MethodCallHandler handler;

    Binding(AndroidPigeonChannel owner, MethodCallHandler handler) {
      this.owner = owner;
      this.handler = handler;
    }
  }
}
