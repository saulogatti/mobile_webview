// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android;

import android.os.Build;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PlatformUtilApi;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;

public class PlatformUtil implements PlatformUtilApi.PlatformUtilHostApi {
  protected static final String LOG_TAG = "PlatformUtil";

  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public PlatformUtil(final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    PlatformUtilApi.PlatformUtilHostApi.setUp(plugin.messenger, this);
  }

  @NonNull
  @Override
  public String getSystemVersion() {
    return String.valueOf(Build.VERSION.SDK_INT);
  }

  @NonNull
  @Override
  public String formatDate(@NonNull Long date, @NonNull String format, @Nullable String locale,
                           @Nullable String timezone) {
    try {
      if (timezone == null) {
        timezone = "UTC";
      }
      return PlatformUtil.formatDate(date, format, PlatformUtil.getLocaleFromString(locale),
              TimeZone.getTimeZone(timezone));
    } catch (RuntimeException e) {
      throw new PlatformUtilApi.FlutterError("error", e.getMessage(), null);
    }
  }

  public static Locale getLocaleFromString(@Nullable String locale) {
    if (locale == null) {
      return Locale.US;
    }
    String[] localeSplit = locale.split("_");
    String language = localeSplit[0];
    String country = localeSplit.length > 1 ? localeSplit[1] : "";
    String variant = localeSplit.length > 2 ? localeSplit[2] : "";
    return new Locale(language, country, variant);
  }

  public static String formatDate(long date, String format, Locale locale, TimeZone timezone) {
    final SimpleDateFormat sdf = new SimpleDateFormat(format, locale);
    sdf.setTimeZone(timezone);
    return sdf.format(new Date(date));
  }

  public void dispose() {
    if (plugin != null) {
      PlatformUtilApi.PlatformUtilHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
