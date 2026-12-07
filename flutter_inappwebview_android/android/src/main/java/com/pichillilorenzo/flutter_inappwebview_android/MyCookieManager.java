// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android;

import android.os.Build;
import android.util.Log;
import android.webkit.CookieManager;
import android.webkit.CookieSyncManager;
import android.webkit.ValueCallback;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.webkit.CookieManagerCompat;
import androidx.webkit.WebViewFeature;

import com.pichillilorenzo.flutter_inappwebview_android.pigeon.CookieManagerApi;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

public class MyCookieManager implements CookieManagerApi.CookieManagerHostApi {
  protected static final String LOG_TAG = "MyCookieManager";
  @Nullable
  public static CookieManager cookieManager;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public MyCookieManager(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    CookieManagerApi.CookieManagerHostApi.setUp(plugin.messenger, this);
  }

  public static void init() {
    if (cookieManager == null) {
      cookieManager = getCookieManager();
    }
  }

  @Override
  public void setCookie(@NonNull CookieManagerApi.AndroidCookieWriteRequest request,
                        @NonNull final CookieManagerApi.Result<Boolean> result) {
    try {
      init();
      setCookie(request.getUrl(),
              request.getName(),
              request.getValue(),
              request.getDomain(),
              request.getPath(),
              request.getExpiresDate(),
              request.getMaxAge(),
              request.getIsSecure(),
              request.getIsHttpOnly(),
              request.getSameSite(),
              result);
    } catch (RuntimeException e) {
      result.error(new CookieManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @NonNull
  @Override
  public List<CookieManagerApi.AndroidCookie> getCookies(@NonNull String url) {
    try {
      init();
      return getCookiesList(url);
    } catch (RuntimeException e) {
      throw new CookieManagerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void deleteCookie(@NonNull String url,
                           @NonNull String name,
                           @NonNull String path,
                           @Nullable String domain,
                           @NonNull final CookieManagerApi.Result<Boolean> result) {
    try {
      init();
      deleteCookieAsync(url, name, domain, path, result);
    } catch (RuntimeException e) {
      result.error(new CookieManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @NonNull
  @Override
  public Boolean deleteCookies(@NonNull String url, @NonNull String path, @Nullable String domain) {
    try {
      init();
      return deleteCookiesSync(url, domain, path);
    } catch (RuntimeException e) {
      throw new CookieManagerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  @Override
  public void deleteAllCookies(@NonNull final CookieManagerApi.Result<Boolean> result) {
    try {
      init();
      deleteAllCookiesAsync(result);
    } catch (RuntimeException e) {
      result.error(new CookieManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void removeSessionCookies(@NonNull final CookieManagerApi.Result<Boolean> result) {
    try {
      init();
      removeSessionCookiesAsync(result);
    } catch (RuntimeException e) {
      result.error(new CookieManagerApi.FlutterError("error", e.getMessage(), null));
    }
  }

  @Override
  public void flush() {
    try {
      init();
      flushCookies();
    } catch (RuntimeException e) {
      throw new CookieManagerApi.FlutterError("error", e.getMessage(), null);
    }
  }

  /**
   * Instantiating CookieManager will load the Chromium task taking a 100ish ms so we do it lazily
   * to make sure it's done on a background thread as needed.
   *
   * https://github.com/facebook/react-native/blob/1903f6680d9750e244d97c3cd4a9f755a9a47c61/ReactAndroid/src/main/java/com/facebook/react/modules/network/ForwardingCookieHandler.java#L132
   */
  static private @Nullable CookieManager getCookieManager() {
    if (cookieManager == null) {
      try {
        cookieManager = CookieManager.getInstance();
      } catch (IllegalArgumentException ex) {
        // https://bugs.chromium.org/p/chromium/issues/detail?id=559720
        return null;
      } catch (Exception exception) {
        String message = exception.getMessage();
        // We cannot catch MissingWebViewPackageException as it is in a private / system API
        // class. This validates the exception's message to ensure we are only handling this
        // specific exception.
        // https://android.googlesource.com/platform/frameworks/base/+/master/core/java/android/webkit/WebViewFactory.java#348
        if (message != null
                && exception
                .getClass()
                .getCanonicalName()
                .equals("android.webkit.WebViewFactory.MissingWebViewPackageException")) {
          return null;
        } else {
          throw exception;
        }
      }
    }

    return cookieManager;
  }

  public void setCookie(String url,
                               String name,
                               String value,
                               String domain,
                               String path,
                               Long expiresDate,
                               Long maxAge,
                               Boolean isSecure,
                               Boolean isHttpOnly,
                               String sameSite,
                               final CookieManagerApi.Result<Boolean> result) {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      result.success(false);
      return;
    }

    String cookieValue = name + "=" + value + "; Path=" + path;

    if (domain != null)
      cookieValue += "; Domain=" + domain;

    if (expiresDate != null)
      cookieValue += "; Expires=" + getCookieExpirationDate(expiresDate);

    if (maxAge != null)
      cookieValue += "; Max-Age=" + maxAge.toString();

    if (isSecure != null && isSecure)
      cookieValue += "; Secure";

    if (isHttpOnly != null && isHttpOnly)
      cookieValue += "; HttpOnly";

    if (sameSite != null)
      cookieValue += "; SameSite=" + sameSite;

    cookieValue += ";";

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.setCookie(url, cookieValue, new ValueCallback<Boolean>() {
        @Override
        public void onReceiveValue(Boolean successful) {
          result.success(Boolean.TRUE.equals(successful));
        }
      });
      cookieManager.flush();
    }
    else if (plugin != null) {
      CookieSyncManager cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
      cookieSyncMngr.startSync();
      cookieManager.setCookie(url, cookieValue);
      cookieSyncMngr.stopSync();
      cookieSyncMngr.sync();
      result.success(true);
    } else {
      cookieManager.setCookie(url, cookieValue);
      result.success(true);
    }
  }

  public List<CookieManagerApi.AndroidCookie> getCookiesList(final String url) {

    final List<CookieManagerApi.AndroidCookie> cookieList = new ArrayList<>();

    cookieManager = getCookieManager();
    if (cookieManager == null) return cookieList;

    List<String> cookies = new ArrayList<>();
    if (WebViewFeature.isFeatureSupported(WebViewFeature.GET_COOKIE_INFO)) {
      cookies = CookieManagerCompat.getCookieInfo(cookieManager, url);
    } else {
      String cookiesString = cookieManager.getCookie(url);
      if (cookiesString != null) {
        cookies = Arrays.asList(cookiesString.split(";"));
      }
    }

    for (String cookie : cookies) {
      String[] cookieParams = cookie.split(";");
      if (cookieParams.length == 0) continue;

      String[] nameValue = cookieParams[0].split("=", 2);
      String name = nameValue[0].trim();
      String value = (nameValue.length > 1) ? nameValue[1].trim() : "";

      Long expiresDate = null;
      String domain = null;
      String sameSite = null;
      Boolean isSecure = null;
      Boolean isHttpOnly = null;
      String path = null;

      if (WebViewFeature.isFeatureSupported(WebViewFeature.GET_COOKIE_INFO)) {
        isSecure = false;
        isHttpOnly = false;

        for (int i = 1; i < cookieParams.length; i++) {
          String[] cookieParamNameValue = cookieParams[i].split("=", 2);
          String cookieParamName = cookieParamNameValue[0].trim();
          String cookieParamValue = (cookieParamNameValue.length > 1) ? cookieParamNameValue[1].trim() : "";

          if (cookieParamName.equalsIgnoreCase("Expires")) {
            try {
              final SimpleDateFormat sdf = new SimpleDateFormat("EEE, dd MMM yyyy HH:mm:ss z", Locale.US);
              Date expiryDate = sdf.parse(cookieParamValue);
              if (expiryDate != null) {
                expiresDate = expiryDate.getTime();
              }
            } catch (ParseException e) {
              Log.e(LOG_TAG, "", e);
            }
          } else if (cookieParamName.equalsIgnoreCase("Max-Age")) {
            try {
              long maxAge = Long.parseLong(cookieParamValue);
              expiresDate = System.currentTimeMillis() + maxAge;
            } catch (NumberFormatException e) {
              Log.e(LOG_TAG, "", e);
            }
          } else if (cookieParamName.equalsIgnoreCase("Domain")) {
            domain = cookieParamValue;
          } else if (cookieParamName.equalsIgnoreCase("SameSite")) {
            sameSite = cookieParamValue;
          } else if (cookieParamName.equalsIgnoreCase("Secure")) {
            isSecure = true;
          } else if (cookieParamName.equalsIgnoreCase("HttpOnly")) {
            isHttpOnly = true;
          } else if (cookieParamName.equalsIgnoreCase("Path")) {
            path = cookieParamValue;
          }
        }
      }

      cookieList.add(new CookieManagerApi.AndroidCookie.Builder()
              .setName(name)
              .setValue(value)
              .setExpiresDate(expiresDate)
              .setIsSessionOnly(null)
              .setDomain(domain)
              .setSameSite(sameSite)
              .setIsSecure(isSecure)
              .setIsHttpOnly(isHttpOnly)
              .setPath(path)
              .build());
    }
    return cookieList;

  }

  public void deleteCookieAsync(String url, String name, String domain, String path, final CookieManagerApi.Result<Boolean> result) {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      result.success(false);
      return;
    }

    String cookieValue = name + "=; Path=" + path + "; Max-Age=-1";

    if (domain != null)
      cookieValue += "; Domain=" + domain;

    cookieValue += ";";

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.setCookie(url, cookieValue, new ValueCallback<Boolean>() {
        @Override
        public void onReceiveValue(Boolean successful) {
          result.success(Boolean.TRUE.equals(successful));
        }
      });
      cookieManager.flush();
    }
    else if (plugin != null) {
      CookieSyncManager cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
      cookieSyncMngr.startSync();
      cookieManager.setCookie(url, cookieValue);
      cookieSyncMngr.stopSync();
      cookieSyncMngr.sync();
      result.success(true);
    } else {
      cookieManager.setCookie(url, cookieValue);
      result.success(true);
    }
  }

  public boolean deleteCookiesSync(String url, String domain, String path) {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      return false;
    }

    CookieSyncManager cookieSyncMngr = null;

    String cookiesString = cookieManager.getCookie(url);
    if (cookiesString != null) {

      if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP && plugin != null) {
        cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
        cookieSyncMngr.startSync();
      }

      String[] cookies = cookiesString.split(";");
      for (String cookie : cookies) {
        String[] nameValue = cookie.split("=", 2);
        String name = nameValue[0].trim();

        String cookieValue = name + "=; Path=" + path + "; Max-Age=-1";

        if (domain != null)
          cookieValue += "; Domain=" + domain;

        cookieValue += ";";

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP)
          cookieManager.setCookie(url, cookieValue, null);
        else
          cookieManager.setCookie(url, cookieValue);
      }

      if (cookieSyncMngr != null) {
        cookieSyncMngr.stopSync();
        cookieSyncMngr.sync();
      } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP)
        cookieManager.flush();
    }
    return true;
  }

  public void deleteAllCookiesAsync(final CookieManagerApi.Result<Boolean> result) {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      result.success(false);
      return;
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.removeAllCookies(new ValueCallback<Boolean>() {
        @Override
        public void onReceiveValue(Boolean successful) {
          result.success(Boolean.TRUE.equals(successful));
        }
      });
      cookieManager.flush();
    }
    else if (plugin != null) {
      CookieSyncManager cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
      cookieSyncMngr.startSync();
      cookieManager.removeAllCookie();
      cookieSyncMngr.stopSync();
      cookieSyncMngr.sync();
      result.success(true);
    } else {
      cookieManager.removeAllCookie();
      result.success(true);
    }
  }

  public void removeSessionCookiesAsync(final CookieManagerApi.Result<Boolean> result) {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      result.success(false);
      return;
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.removeSessionCookies(new ValueCallback<Boolean>() {
        @Override
        public void onReceiveValue(Boolean successful) {
          result.success(Boolean.TRUE.equals(successful));
        }
      });
      cookieManager.flush();
    }
    else if (plugin != null) {
      CookieSyncManager cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
      cookieSyncMngr.startSync();
      cookieManager.removeSessionCookie();
      cookieSyncMngr.stopSync();
      cookieSyncMngr.sync();
      result.success(true);
    } else {
      cookieManager.removeSessionCookie();
      result.success(true);
    }
  }

  public void flushCookies() {
    cookieManager = getCookieManager();
    if (cookieManager == null) {
      return;
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.flush();
    } else if (plugin != null) {
      CookieSyncManager cookieSyncMngr = CookieSyncManager.createInstance(plugin.applicationContext);
      cookieSyncMngr.sync();
    }
  }

  public static String getCookieExpirationDate(Long timestamp) {
    final SimpleDateFormat sdf = new SimpleDateFormat("EEE, dd MMM yyyy HH:mm:ss z", Locale.US);
    sdf.setTimeZone(TimeZone.getTimeZone("GMT"));
    return sdf.format(new Date(timestamp));
  }

  public void dispose() {
    if (plugin != null) {
      CookieManagerApi.CookieManagerHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
  }
}
