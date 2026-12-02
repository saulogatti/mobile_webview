package com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview;

import android.database.sqlite.SQLiteException;
import android.net.Uri;
import android.util.Log;
import android.webkit.HttpAuthHandler;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.UiThread;

import com.pichillilorenzo.flutter_inappwebview_android.credential_database.CredentialDatabase;
import com.pichillilorenzo.flutter_inappwebview_android.types.HttpAuthResponse;
import com.pichillilorenzo.flutter_inappwebview_android.types.HttpAuthenticationChallenge;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLCredential;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;
import com.pichillilorenzo.flutter_inappwebview_android.webview.WebViewChannelDelegate;

import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@UiThread
final class HttpAuthRequestHandler {
  private static final String LOG_TAG = "HttpAuthRequestHandler";
  private final Map<URLProtectionSpace, Attempts> attemptsByProtectionSpace = new HashMap<>();
  private final Set<HttpAuthHandler> pending = new HashSet<>();
  private boolean disposed;

  private static final class Attempts {
    final List<URLCredential> savedCredentials;
    int submittedCount;
    int nextSavedCredential;
    boolean awaitingResponse;
    boolean ambiguous;

    Attempts(List<URLCredential> savedCredentials) {
      this.savedCredentials = savedCredentials;
    }

    @Nullable
    URLCredential proposedCredential() {
      return nextSavedCredential < savedCredentials.size() ? savedCredentials.get(nextSavedCredential) : null;
    }
  }

  void handle(InAppWebView webView, HttpAuthHandler handler, String host, @Nullable String realm) {
    if (disposed || webView.channelDelegate == null) {
      handler.cancel();
      return;
    }
    if (!pending.add(handler)) {
      return;
    }

    URLProtectionSpace key = resolveProtectionSpace(webView.getUrl(), host, realm);
    boolean firstAttempt = handler.useHttpAuthUsernamePassword();
    Attempts attempts = findAttempts(webView, key, firstAttempt);
    URLCredential proposed = attempts != null ? attempts.proposedCredential() : null;
    int failures = firstAttempt ? 0 : attempts != null ? attempts.submittedCount : 1;
    URLProtectionSpace protectionSpace = new URLProtectionSpace(host, key != null ? key.getProtocol() : "https",
            realm, key != null ? key.getPort() : 0, webView.getCertificate(), null);
    HttpAuthenticationChallenge challenge = new HttpAuthenticationChallenge(protectionSpace, failures, proposed);

    webView.channelDelegate.onReceivedHttpAuthRequest(challenge, new WebViewChannelDelegate.ReceivedHttpAuthRequestCallback() {
      @Override
      public boolean nonNullSuccess(@NonNull HttpAuthResponse response) {
        Integer action = response.getAction();
        if (action == null) {
          return true;
        }
        if (!pending.remove(handler)) {
          return false;
        }
        switch (action) {
          case 1:
            String username = response.getUsername();
            String password = response.getPassword();
            if (username == null || password == null) {
              cancel(handler, key, attempts);
              break;
            }
            if (response.isPermanentPersistence() && key != null) {
              try {
                CredentialDatabase.getInstance(webView.getContext()).setHttpAuthCredential(
                        key.getHost(), key.getProtocol(), key.getRealm(), key.getPort(), username, password);
              } catch (SQLiteException ignored) {
                Log.w(LOG_TAG, "Could not save HTTP authentication credentials");
              }
            }
            proceed(handler, attempts, username, password, false);
            break;
          case 2:
            if (proposed != null) {
              proceed(handler, attempts, proposed.getUsername(), proposed.getPassword(), true);
            } else {
              cancel(handler, key, attempts);
            }
            break;
          default:
            cancel(handler, key, attempts);
        }
        return false;
      }

      @Override
      public void defaultBehaviour(@Nullable HttpAuthResponse result) {
        if (pending.remove(handler)) {
          cancel(handler, key, attempts);
        }
      }

      @Override
      public void error(String errorCode, @Nullable String errorMessage, @Nullable Object errorDetails) {
        Log.w(LOG_TAG, "HTTP authentication callback failed");
        defaultBehaviour(null);
      }
    });
  }

  @Nullable
  private Attempts findAttempts(InAppWebView webView, @Nullable URLProtectionSpace key, boolean firstAttempt) {
    if (key == null) {
      return null;
    }
    Attempts previous = attemptsByProtectionSpace.get(key);
    if (firstAttempt) {
      Attempts current = new Attempts(loadCredentials(webView, key));
      // Android supplies no request ID to link retries when first attempts overlap for this space.
      // Each first attempt can still use its own proposal, while retries require an unambiguous history.
      current.ambiguous = previous != null;
      if (previous != null) {
        previous.ambiguous = true;
      }
      attemptsByProtectionSpace.put(key, current);
      current.awaitingResponse = true;
      return current;
    }
    if (previous == null || previous.ambiguous || previous.awaitingResponse || previous.submittedCount == 0) {
      return null;
    }
    previous.awaitingResponse = true;
    return previous;
  }

  private List<URLCredential> loadCredentials(InAppWebView webView, URLProtectionSpace key) {
    try {
      return CredentialDatabase.getInstance(webView.getContext()).getHttpAuthCredentials(
              key.getHost(), key.getProtocol(), key.getRealm(), key.getPort());
    } catch (SQLiteException ignored) {
      Log.w(LOG_TAG, "Could not read saved HTTP authentication credentials");
      return Collections.emptyList();
    }
  }

  @Nullable
  private URLProtectionSpace resolveProtectionSpace(@Nullable String url, String host, @Nullable String realm) {
    if (url == null) {
      return null;
    }
    // WebView supplies only host and realm. Never use the scheme or port of a different host.
    Uri uri = Uri.parse(url);
    String scheme = uri.getScheme();
    if (!host.equalsIgnoreCase(uri.getHost()) || (!"http".equals(scheme) && !"https".equals(scheme))) {
      return null;
    }
    return new URLProtectionSpace(host, scheme, realm, uri.getPort(), null, null);
  }

  private void proceed(HttpAuthHandler handler, @Nullable Attempts attempts, String username, String password, boolean usedSavedCredential) {
    if (attempts != null) {
      attempts.awaitingResponse = false;
      attempts.submittedCount++;
      if (usedSavedCredential) {
        attempts.nextSavedCredential++;
      }
    }
    handler.proceed(username, password);
  }

  private void cancel(HttpAuthHandler handler, @Nullable URLProtectionSpace key, @Nullable Attempts attempts) {
    if (attempts != null && !attempts.ambiguous && attemptsByProtectionSpace.get(key) == attempts) {
      attemptsByProtectionSpace.remove(key);
    }
    handler.cancel();
  }

  void resetAttempts() {
    attemptsByProtectionSpace.clear();
  }

  void dispose() {
    if (disposed) {
      return;
    }
    disposed = true;
    resetAttempts();
    Set<HttpAuthHandler> active = new HashSet<>(pending);
    pending.clear();
    for (HttpAuthHandler handler : active) {
      handler.cancel();
    }
  }
}
