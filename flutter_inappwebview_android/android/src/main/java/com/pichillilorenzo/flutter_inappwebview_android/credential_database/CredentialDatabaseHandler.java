// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.credential_database;

import android.os.Build;
import android.webkit.WebViewDatabase;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.RequiresApi;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.HttpAuthCredentialDatabaseApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLCredential;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;

import java.util.ArrayList;
import java.util.List;

@RequiresApi(api = Build.VERSION_CODES.O)
public class CredentialDatabaseHandler implements HttpAuthCredentialDatabaseApi.HttpAuthCredentialDatabaseHostApi {
  protected static final String LOG_TAG = "CredentialDatabaseHandler";

  @Nullable
  public static CredentialDatabase credentialDatabase;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;

  public CredentialDatabaseHandler(@NonNull final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    HttpAuthCredentialDatabaseApi.HttpAuthCredentialDatabaseHostApi.setUp(plugin.messenger, this);
  }

  public static void init(@NonNull InAppWebViewFlutterPlugin plugin) {
    if (credentialDatabase == null) {
      credentialDatabase = CredentialDatabase.getInstance(plugin.applicationContext);
    }
  }

  private void ensureInit() {
    if (plugin != null) {
      init(plugin);
    }
  }

  @NonNull
  private static HttpAuthCredentialDatabaseApi.HttpAuthCredential toApiCredential(@NonNull URLCredential credential) {
    return new HttpAuthCredentialDatabaseApi.HttpAuthCredential.Builder()
            .setUsername(credential.getUsername())
            .setPassword(credential.getPassword())
            .build();
  }

  @NonNull
  private static HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace toApiProtectionSpace(@NonNull URLProtectionSpace protectionSpace) {
    final Integer port = protectionSpace.getPortOrNull();
    return new HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace.Builder()
            .setHost(protectionSpace.getHost())
            .setProtocol(protectionSpace.getProtocol())
            .setRealm(protectionSpace.getRealm())
            .setPort(port != null ? Long.valueOf(port.longValue()) : null)
            .build();
  }

  @Nullable
  private static Integer portOf(@NonNull HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace protectionSpace) {
    final Long port = protectionSpace.getPort();
    return port != null ? Integer.valueOf(port.intValue()) : null;
  }

  @NonNull
  private static HttpAuthCredentialDatabaseApi.FlutterError toFlutterError(@NonNull RuntimeException e) {
    return new HttpAuthCredentialDatabaseApi.FlutterError("error", e.getMessage(), null);
  }

  @NonNull
  @Override
  public List<HttpAuthCredentialDatabaseApi.HttpAuthCredentialGroup> getAllAuthCredentials() {
    ensureInit();
    final List<HttpAuthCredentialDatabaseApi.HttpAuthCredentialGroup> allCredentials = new ArrayList<>();
    try {
      if (credentialDatabase != null) {
        final List<URLProtectionSpace> protectionSpaces = credentialDatabase.protectionSpaceDao.getAll();
        for (URLProtectionSpace protectionSpace : protectionSpaces) {
          final List<HttpAuthCredentialDatabaseApi.HttpAuthCredential> credentials = new ArrayList<>();
          for (URLCredential credential : credentialDatabase.credentialDao.getAllByProtectionSpaceId(protectionSpace.getId())) {
            credentials.add(toApiCredential(credential));
          }
          allCredentials.add(new HttpAuthCredentialDatabaseApi.HttpAuthCredentialGroup.Builder()
                  .setProtectionSpace(toApiProtectionSpace(protectionSpace))
                  .setCredentials(credentials)
                  .build());
        }
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
    return allCredentials;
  }

  @NonNull
  @Override
  public List<HttpAuthCredentialDatabaseApi.HttpAuthCredential> getHttpAuthCredentials(@NonNull HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace protectionSpace) {
    ensureInit();
    final List<HttpAuthCredentialDatabaseApi.HttpAuthCredential> credentials = new ArrayList<>();
    try {
      if (credentialDatabase != null) {
        for (URLCredential credential : credentialDatabase.getHttpAuthCredentials(
                protectionSpace.getHost(), protectionSpace.getProtocol(), protectionSpace.getRealm(), portOf(protectionSpace))) {
          credentials.add(toApiCredential(credential));
        }
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
    return credentials;
  }

  @Override
  public void setHttpAuthCredential(@NonNull HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace protectionSpace, @Nullable String username, @Nullable String password) {
    ensureInit();
    try {
      if (credentialDatabase != null) {
        credentialDatabase.setHttpAuthCredential(
                protectionSpace.getHost(), protectionSpace.getProtocol(), protectionSpace.getRealm(), portOf(protectionSpace), username, password);
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
  }

  @Override
  public void removeHttpAuthCredential(@NonNull HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace protectionSpace, @Nullable String username, @Nullable String password) {
    ensureInit();
    try {
      if (credentialDatabase != null) {
        credentialDatabase.removeHttpAuthCredential(
                protectionSpace.getHost(), protectionSpace.getProtocol(), protectionSpace.getRealm(), portOf(protectionSpace), username, password);
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
  }

  @Override
  public void removeHttpAuthCredentials(@NonNull HttpAuthCredentialDatabaseApi.HttpAuthProtectionSpace protectionSpace) {
    ensureInit();
    try {
      if (credentialDatabase != null) {
        credentialDatabase.removeHttpAuthCredentials(
                protectionSpace.getHost(), protectionSpace.getProtocol(), protectionSpace.getRealm(), portOf(protectionSpace));
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
  }

  @Override
  public void clearAllAuthCredentials() {
    ensureInit();
    try {
      if (credentialDatabase != null) {
        credentialDatabase.clearAllAuthCredentials();
        if (plugin != null && plugin.applicationContext != null) {
          WebViewDatabase.getInstance(plugin.applicationContext).clearHttpAuthUsernamePassword();
        }
      }
    } catch (RuntimeException e) {
      throw toFlutterError(e);
    }
  }

  public void dispose() {
    if (plugin != null) {
      HttpAuthCredentialDatabaseApi.HttpAuthCredentialDatabaseHostApi.setUp(plugin.messenger, null);
    }
    plugin = null;
    credentialDatabase = null;
  }
}
