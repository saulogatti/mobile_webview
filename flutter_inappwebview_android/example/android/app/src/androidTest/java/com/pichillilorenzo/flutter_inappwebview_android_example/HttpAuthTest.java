package com.pichillilorenzo.flutter_inappwebview_android_example;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import android.app.Activity;
import android.content.Context;
import android.util.Base64;
import android.widget.LinearLayout;

import androidx.test.core.app.ActivityScenario;
import androidx.test.platform.app.InstrumentationRegistry;

import com.pichillilorenzo.flutter_inappwebview_android.credential_database.CredentialDatabase;
import com.pichillilorenzo.flutter_inappwebview_android.webview.WebViewChannelDelegate;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebViewClient;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebViewClientCompat;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.IOException;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMethodCodec;

public class HttpAuthTest {
  private static final String HOST = "127.0.0.1";
  private static final String LOGIN_PATH = "/private/login";
  private static final int WAIT_SECONDS = 10;
  private final String realm = "fixture-" + UUID.randomUUID();
  private final Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
  private final List<Runnable> credentialsToRemove = new ArrayList<>();
  private final List<Browser> browsers = new ArrayList<>();
  private ActivityScenario<Activity> activity;
  private LinearLayout container;

  @Before
  public void openHost() {
    activity = ActivityScenario.launch(Activity.class);
    activity.onActivity(host -> {
      container = new LinearLayout(host);
      container.setOrientation(LinearLayout.VERTICAL);
      host.setContentView(container);
    });
  }

  @After
  public void closeHost() {
    if (activity == null) {
      return;
    }
    activity.onActivity(host -> {
      for (Browser browser : browsers) {
        browser.close();
      }
      for (Runnable remove : credentialsToRemove) {
        remove.run();
      }
    });
    activity.close();
  }

  @Test
  public void regularClientIsolatesConcurrentChallengesWithReversedReplies() throws Exception {
    verifyReverseOrder(false);
  }

  @Test
  public void compatClientIsolatesConcurrentChallengesWithReversedReplies() throws Exception {
    verifyReverseOrder(true);
  }

  private void verifyReverseOrder(boolean compat) throws Exception {
    try (AuthServer first = new AuthServer(realm, "first-user", "first-fixture");
         AuthServer second = new AuthServer(realm, "second-user", "second-fixture")) {
      saveCredential(first, "first-user", "first-fixture");
      saveCredential(second, "second-user", "second-fixture");
      Browser firstBrowser = browser(compat);
      Browser secondBrowser = browser(compat);

      activity.onActivity(host -> firstBrowser.view.loadUrl(first.loginUrl()));
      Challenge firstChallenge = firstBrowser.challenge();
      activity.onActivity(host -> secondBrowser.view.loadUrl(second.loginUrl()));
      Challenge secondChallenge = secondBrowser.challenge();

      activity.onActivity(host -> secondChallenge.useSavedCredential());
      assertEquals(second.expectedAuthorization, second.nextAuthorization());
      secondBrowser.awaitLoad(second.loginUrl());
      assertNull(first.authorization.poll());

      activity.onActivity(host -> firstChallenge.useSavedCredential());
      assertEquals(first.expectedAuthorization, first.nextAuthorization());
      firstBrowser.awaitLoad(first.loginUrl());
      assertChallenge(firstChallenge, first, "first-user", 0);
      assertChallenge(secondChallenge, second, "second-user", 0);
    }
  }

  @Test
  public void oneWebViewIsolatesConcurrentChallengesInDifferentRealms() throws Exception {
    AuthRoute first = new AuthRoute(LOGIN_PATH, realm, "one-user", "one-fixture");
    AuthRoute second = new AuthRoute("/other/login", realm + "-other", "other-user", "other-fixture");
    try (AuthServer server = new AuthServer(first, second)) {
      saveCredential(server, first.realm, "one-user", "one-fixture");
      saveCredential(server, second.realm, "other-user", "other-fixture");
      Browser browser = browser(true);
      String home = "http://" + HOST + ":" + server.port() + "/";
      activity.onActivity(host -> {
        browser.view.getSettings().setJavaScriptEnabled(true);
        browser.view.loadUrl(home);
      });
      browser.awaitLoad(home);

      openFrame(browser, first.path);
      Challenge firstChallenge = browser.challenge();
      assertChallenge(firstChallenge, server.port(), first.realm, "one-user", 0);
      openFrame(browser, second.path);
      Challenge secondChallenge = browser.challenge();
      assertChallenge(secondChallenge, server.port(), second.realm, "other-user", 0);

      activity.onActivity(host -> secondChallenge.useSavedCredential());
      assertEquals(second.expectedAuthorization, second.nextAuthorization());
      assertNull(first.authorization.poll());
      activity.onActivity(host -> firstChallenge.useSavedCredential());
      assertEquals(first.expectedAuthorization, first.nextAuthorization());
    }
  }

  private void openFrame(Browser browser, String path) {
    activity.onActivity(host -> browser.view.evaluateJavascript(
            "(() => {const frame = document.createElement('iframe'); frame.src = '" + path +
                    "'; document.body.append(frame);})()", null));
  }

  @Test
  public void retryUsesNextSavedCredentialAndCountsOnlyRejectedAttempts() throws Exception {
    try (AuthServer server = new AuthServer(realm, "retry-user", "right-fixture")) {
      saveCredential(server, "retry-user", "wrong-fixture");
      saveCredential(server, "retry-user", "right-fixture");
      Browser browser = browser(true);
      activity.onActivity(host -> browser.view.loadUrl(server.loginUrl()));
      Challenge first = browser.challenge();
      assertChallenge(first, server, "retry-user", 0);

      activity.onActivity(host -> first.useSavedCredential());
      assertEquals(authorization("retry-user", "wrong-fixture"), server.nextAuthorization());
      Challenge retry = browser.challenge();
      assertChallenge(retry, server, "retry-user", 1);
      activity.onActivity(host -> retry.useSavedCredential());
      assertEquals(server.expectedAuthorization, server.nextAuthorization());
      browser.awaitLoad(server.loginUrl());
    }
  }

  @Test
  public void lateReplyAfterDestroyDoesNotSendCredentials() throws Exception {
    try (AuthServer server = new AuthServer(realm, "closed-user", "closed-fixture")) {
      saveCredential(server, "closed-user", "closed-fixture");
      Browser browser = browser(false);
      activity.onActivity(host -> browser.view.loadUrl(server.loginUrl()));
      Challenge challenge = browser.challenge();
      assertChallenge(challenge, server, "closed-user", 0);
      activity.onActivity(host -> {
        browser.close();
        challenge.respond(Map.of("action", 1, "permanentPersistence", true,
                "username", "late-user", "password", "late-fixture"));
        CredentialDatabase database = CredentialDatabase.getInstance(context);
        assertEquals(1, database.getHttpAuthCredentials(HOST, "http", realm, server.port()).size());
      });
      assertNull(server.authorization.poll(500, TimeUnit.MILLISECONDS));
    }
  }

  private void saveCredential(AuthServer server, String username, String password) {
    saveCredential(server, realm, username, password);
  }

  private void saveCredential(AuthServer server, String realm, String username, String password) {
    activity.onActivity(host -> {
      CredentialDatabase database = CredentialDatabase.getInstance(context);
      database.setHttpAuthCredential(HOST, "http", realm, server.port(), username, password);
      credentialsToRemove.add(() ->
              database.removeHttpAuthCredential(HOST, "http", realm, server.port(), username, password));
    });
  }

  private void assertChallenge(Challenge challenge, AuthServer server, String username, int failures) {
    assertChallenge(challenge, server.port(), realm, username, failures);
  }

  private void assertChallenge(Challenge challenge, int port, String realm, String username, int failures) {
    Map<?, ?> protectionSpace = (Map<?, ?>) challenge.data.get("protectionSpace");
    assertNotNull(protectionSpace);
    assertEquals(HOST, protectionSpace.get("host"));
    assertEquals("http", protectionSpace.get("protocol"));
    assertEquals(port, protectionSpace.get("port"));
    assertEquals(realm, protectionSpace.get("realm"));
    assertEquals(failures, challenge.data.get("previousFailureCount"));
    Map<?, ?> proposedCredential = (Map<?, ?>) challenge.data.get("proposedCredential");
    assertNotNull("Missing saved credential for this challenge", proposedCredential);
    assertEquals(username, proposedCredential.get("username"));
  }

  private Browser browser(boolean compat) {
    AtomicReference<Browser> created = new AtomicReference<>();
    activity.onActivity(host -> {
      Browser browser = new Browser(host, compat);
      browsers.add(browser);
      created.set(browser);
    });
    return created.get();
  }

  private final class Browser implements BinaryMessenger {
    final InAppWebView view;
    final BlockingQueue<Challenge> challenges = new LinkedBlockingQueue<>();
    final BlockingQueue<String> finishedUrls = new LinkedBlockingQueue<>();
    boolean closed;

    Browser(Activity host, boolean compat) {
      view = new InAppWebView(host);
      view.channelDelegate = new WebViewChannelDelegate(view, new MethodChannel(this, "http-auth-test"));
      view.setWebViewClient(compat ? new InAppWebViewClientCompat(null) : new InAppWebViewClient(null));
      container.addView(view, new LinearLayout.LayoutParams(-1, 0, 1f));
    }

    @Override
    public void send(String channel, ByteBuffer message) {
      send(channel, message, null);
    }

    @Override
    public void send(String channel, ByteBuffer message, BinaryReply reply) {
      message.flip();
      MethodCall call = StandardMethodCodec.INSTANCE.decodeMethodCall(message);
      if ("onReceivedHttpAuthRequest".equals(call.method)) {
        challenges.add(new Challenge(call.arguments(), reply));
      } else if ("onLoadStop".equals(call.method)) {
        finishedUrls.add(call.argument("url"));
      }
    }

    @Override
    public void setMessageHandler(String channel, BinaryMessageHandler handler) {}

    Challenge challenge() throws InterruptedException {
      Challenge challenge = challenges.poll(WAIT_SECONDS, TimeUnit.SECONDS);
      assertNotNull("Expected a real WebView HTTP Auth challenge", challenge);
      return challenge;
    }

    void awaitLoad(String expectedUrl) throws InterruptedException {
      long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(WAIT_SECONDS);
      while (System.nanoTime() < deadline) {
        if (expectedUrl.equals(finishedUrls.poll(100, TimeUnit.MILLISECONDS))) {
          return;
        }
      }
      throw new AssertionError("Expected the authenticated page to finish loading");
    }

    void close() {
      if (!closed) {
        closed = true;
        container.removeView(view);
        view.destroy();
      }
    }
  }

  private static final class Challenge {
    final Map<?, ?> data;
    final BinaryMessenger.BinaryReply reply;

    Challenge(Map<?, ?> data, BinaryMessenger.BinaryReply reply) {
      this.data = data;
      this.reply = reply;
    }

    void useSavedCredential() {
      respond(Map.of("action", 2, "permanentPersistence", false));
    }

    void respond(Map<String, Object> values) {
      ByteBuffer response = StandardMethodCodec.INSTANCE.encodeSuccessEnvelope(values);
      response.flip();
      reply.reply(response);
    }
  }

  private static String authorization(String username, String password) {
    return "Basic " + Base64.encodeToString((username + ":" + password).getBytes(StandardCharsets.UTF_8), Base64.NO_WRAP);
  }

  private static final class AuthRoute {
    final String path;
    final String realm;
    final String expectedAuthorization;
    final BlockingQueue<String> authorization = new LinkedBlockingQueue<>();

    AuthRoute(String path, String realm, String username, String password) {
      this.path = path;
      this.realm = realm;
      expectedAuthorization = authorization(username, password);
    }

    String nextAuthorization() throws InterruptedException {
      String request = authorization.poll(WAIT_SECONDS, TimeUnit.SECONDS);
      assertNotNull("Expected an authenticated HTTP request from the WebView", request);
      return request;
    }
  }

  private static final class AuthServer implements AutoCloseable {
    final String expectedAuthorization;
    final BlockingQueue<String> authorization;
    private final AuthRoute firstRoute;
    private final AuthRoute secondRoute;
    private final ServerSocket socket;
    private final Thread listener;

    AuthServer(String realm, String username, String password) throws IOException {
      this(new AuthRoute(LOGIN_PATH, realm, username, password), null);
    }

    AuthServer(AuthRoute firstRoute, AuthRoute secondRoute) throws IOException {
      this.firstRoute = firstRoute;
      this.secondRoute = secondRoute;
      expectedAuthorization = firstRoute.expectedAuthorization;
      authorization = firstRoute.authorization;
      socket = new ServerSocket(0, 10, InetAddress.getByName(HOST));
      listener = new Thread(this::serve, "http-auth-fixture");
      listener.start();
    }

    int port() {
      return socket.getLocalPort();
    }

    String loginUrl() {
      return "http://" + HOST + ":" + port() + LOGIN_PATH;
    }

    String nextAuthorization() throws InterruptedException {
      return firstRoute.nextAuthorization();
    }

    private void serve() {
      while (!socket.isClosed()) {
        try (Socket connection = socket.accept()) {
          connection.setSoTimeout(2_000);
          reply(connection);
        } catch (IOException ignored) {
          // Closing the server or the WebView may interrupt an in-flight connection.
        }
      }
    }

    private void reply(Socket connection) throws IOException {
      BufferedReader reader = new BufferedReader(new InputStreamReader(connection.getInputStream(), StandardCharsets.US_ASCII));
      String start = reader.readLine();
      if (start == null) {
        return;
      }
      String credentials = null;
      String header;
      while ((header = reader.readLine()) != null && !header.isEmpty()) {
        if (header.regionMatches(true, 0, "Authorization:", 0, "Authorization:".length())) {
          credentials = header.substring("Authorization:".length()).trim();
        }
      }
      AuthRoute route = null;
      if (start.startsWith("GET " + firstRoute.path + " ")) {
        route = firstRoute;
      } else if (secondRoute != null && start.startsWith("GET " + secondRoute.path + " ")) {
        route = secondRoute;
      }
      if (route != null && credentials != null) {
        route.authorization.add(credentials);
      }
      boolean accepted = route == null || route.expectedAuthorization.equals(credentials);
      String status = accepted ? "200 OK" : "401 Unauthorized";
      String challenge = accepted ? "" : "WWW-Authenticate: Basic realm=\"" + route.realm + "\"\r\n";
      String body = "<!doctype html><body>" + (accepted ? "authenticated" : "authentication required") + "</body>";
      String response = "HTTP/1.1 " + status + "\r\n" + challenge +
              "Content-Type: text/html\r\nConnection: close\r\nContent-Length: " + body.length() + "\r\n\r\n" + body;
      connection.getOutputStream().write(response.getBytes(StandardCharsets.US_ASCII));
    }

    @Override
    public void close() throws IOException, InterruptedException {
      socket.close();
      listener.join(3_000);
      assertTrue("HTTP fixture server did not finish", !listener.isAlive());
    }
  }
}
