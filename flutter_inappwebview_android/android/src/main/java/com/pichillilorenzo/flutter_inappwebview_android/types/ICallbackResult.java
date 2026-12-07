// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.types;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

/**
 * Reply of a Dart event, decoded and mapped to a native default behaviour.
 *
 * <p>{@code success}, {@code error} and {@code notImplemented} are fed by the typed Pigeon
 * FlutterApi replies (see {@code WebViewChannelDelegate}).
 */
public interface ICallbackResult<T> {
  boolean nonNullSuccess(@NonNull T result);
  boolean nullSuccess();
  void defaultBehaviour(@Nullable T result);
  @Nullable T decodeResult(@Nullable Object obj);
  void success(@Nullable Object result);
  void error(String errorCode, @Nullable String errorMessage, @Nullable Object errorDetails);
  void notImplemented();
}
