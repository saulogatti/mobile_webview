package com.pichillilorenzo.flutter_inappwebview_android_example;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import android.app.UiAutomation;
import android.content.ClipData;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.database.Cursor;
import android.graphics.Rect;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.os.SystemClock;
import android.provider.MediaStore;
import android.provider.OpenableColumns;
import android.view.accessibility.AccessibilityNodeInfo;

import androidx.core.content.FileProvider;
import androidx.test.core.app.ActivityScenario;
import androidx.test.filters.SdkSuppress;
import androidx.test.platform.app.InstrumentationRegistry;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.concurrent.atomic.AtomicReference;
import java.util.function.Predicate;

@SdkSuppress(minSdkVersion = 29)
public class FileChooserTest {
  private static final String FIRST = "webview-chooser-fixture-01.txt";
  private static final String SECOND = "webview-chooser-fixture-02.txt";
  private static final String DOCUMENTS = "com.google.android.documentsui";
  private static final String CAMERA = "com.android.camera2";

  private final List<Uri> fixtures = new ArrayList<>();
  private final Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
  private final UiAutomation ui = InstrumentationRegistry.getInstrumentation().getUiAutomation();
  private ActivityScenario<FileChooserTestActivity> activity;
  private CompletableFuture<Uri[]> selection;

  @Before
  public void startActivity() {
    activity = ActivityScenario.launch(FileChooserTestActivity.class);
  }

  @After
  public void cleanUp() {
    activity.close();
    for (Uri uri : fixtures) {
      context.getContentResolver().delete(uri, null, null);
    }
  }

  @Test
  public void selectsOneDocument() throws Exception {
    seedDocument(FIRST, "primeiro arquivo");
    openInput("text/plain", false, false);
    chooseDocument(FIRST);
    assertEquals(Map.of(FIRST, "primeiro arquivo"), readDocuments());
  }

  @Test
  public void selectsMultipleDocuments() throws Exception {
    seedDocument(FIRST, "primeiro");
    seedDocument(SECOND, "segundo");
    openInput("text/plain", true, false);
    openDocuments(FIRST);
    AccessibilityNodeInfo first = waitFor(FIRST, havingText(FIRST));
    boolean longClickSent = false;
    for (AccessibilityNodeInfo target = first; target != null; target = target.getParent()) {
      if (target.isLongClickable() && target.performAction(AccessibilityNodeInfo.ACTION_LONG_CLICK)) {
        longClickSent = true;
        break;
      }
    }
    if (!longClickSent) {
      // Give the system picker's layout time to settle before using screen coordinates.
      SystemClock.sleep(1_000);
      touch(waitFor(FIRST, havingText(FIRST)), 850);
    }
    waitFor("selection mode", node -> resourceContains(node, DOCUMENTS, "action_menu_select"));
    touch(waitFor(SECOND, havingText(SECOND)), 0);
    waitFor("two documents selected", havingText("2 selected"));
    tap(waitFor("Select", node -> resourceContains(node, DOCUMENTS, "action_menu_select")));
    assertEquals(Map.of(FIRST, "primeiro", SECOND, "segundo"), readDocuments());

    ClipData mixed = ClipData.newRawUri("documents", awaitSelection()[0]);
    mixed.addItem(new ClipData.Item(Uri.parse("https://chooser.example.test/invalid.txt")));
    Intent mixedResult = new Intent();
    mixedResult.setClipData(mixed);
    activity.onActivity(host -> host.nextPickerResult = mixedResult);
    openInput("text/plain", true, false);
    assertNull("An invalid URI must cancel the complete selection", awaitSelection());
  }

  @Test
  public void capturesAnImageUsingTheSystemCamera() throws Exception {
    openInput("image/*", false, true);
    tap(waitFor("camera shutter", node -> resourceContains(node, CAMERA, "shutter")));
    tap(waitFor("camera confirmation", node -> resourceContains(node, CAMERA, "done") ||
            (CAMERA.equals(String.valueOf(node.getPackageName())) && havingText("OK").test(node))));
    Uri[] files = awaitSelection();
    assertNotNull(files);
    assertEquals(1, files.length);
    try (InputStream photo = context.getContentResolver().openInputStream(files[0])) {
      assertNotNull(photo);
      assertEquals(255, photo.read());
      assertEquals(216, photo.read());
    } finally {
      context.getContentResolver().delete(files[0], null, null);
    }
  }

  @Test
  public void cancelCompletesTheInputAndTheNextRequestWorks() throws Exception {
    seedDocument(FIRST, "após cancelar");
    openInput("text/plain", false, false);
    openDocuments(FIRST);
    shellInput("keyevent KEYCODE_BACK");
    assertNull(awaitSelection());

    openInput("text/plain", false, false);
    chooseDocument(FIRST);
    assertEquals(Map.of(FIRST, "após cancelar"), readDocuments());
  }

  @Test
  public void rejectsInvalidUrisBeforeReturningThemToTheInput() throws Exception {
    File privateFixture = File.createTempFile("chooser-private-fixture", ".txt", context.getExternalFilesDir(null));
    try {
      try (FileOutputStream output = new FileOutputStream(privateFixture)) {
        output.write("fixture".getBytes(StandardCharsets.UTF_8));
      }
      Uri ownProvider = FileProvider.getUriForFile(context,
              context.getPackageName() + ".flutter_inappwebview_android.fileprovider", privateFixture);
      Uri withoutGrant = seedDocument(FIRST, "sem concessão");
      for (Uri invalid : List.of(Uri.parse("https://chooser.example.test/file.txt"),
              Uri.fromFile(privateFixture), ownProvider, withoutGrant)) {
        activity.onActivity(host -> host.nextPickerResult = new Intent().setData(invalid));
        openInput("text/plain", false, false);
        assertNull("URI recusada: " + invalid.getScheme(), awaitSelection());
      }
    } finally {
      privateFixture.delete();
    }
  }

  private Uri seedDocument(String name, String text) throws Exception {
    ContentValues values = new ContentValues();
    values.put(MediaStore.MediaColumns.DISPLAY_NAME, name);
    values.put(MediaStore.MediaColumns.MIME_TYPE, "text/plain");
    values.put(MediaStore.MediaColumns.RELATIVE_PATH, "Download/");
    Uri uri = context.getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values);
    assertNotNull(uri);
    fixtures.add(uri);
    try (OutputStream stream = context.getContentResolver().openOutputStream(uri)) {
      assertNotNull(stream);
      stream.write(text.getBytes(StandardCharsets.UTF_8));
    }
    return uri;
  }

  private void openInput(String accept, boolean multiple, boolean capture) {
    AtomicReference<CompletableFuture<Uri[]>> result = new AtomicReference<>();
    activity.onActivity(host -> result.set(host.openChooser(accept, multiple, capture)));
    selection = result.get();
  }

  private void openDocuments(String fixture) {
    AccessibilityNodeInfo root = ui.getRootInActiveWindow();
    if (root == null || !DOCUMENTS.equals(String.valueOf(root.getPackageName()))) {
      AccessibilityNodeInfo option = find(root, havingText("Files").or(havingText("Documents")));
      if (option != null && !DOCUMENTS.equals(String.valueOf(option.getPackageName()))) {
        tap(option);
      }
    }
    waitFor("DocumentsUI", node -> DOCUMENTS.equals(String.valueOf(node.getPackageName())));
    if (find(ui.getRootInActiveWindow(), havingText(fixture)) == null) {
      tap(waitFor("Show roots", node -> "Show roots".equals(String.valueOf(node.getContentDescription()))));
      tap(waitFor("Downloads", havingText("Downloads")));
    }
  }

  private void chooseDocument(String name) throws Exception {
    openDocuments(name);
    waitFor(name, havingText(name));
    ui.waitForIdle(250, 4_000);
    for (int attempt = 0; attempt < 3 && !selection.isDone(); attempt++) {
      AccessibilityNodeInfo document = find(ui.getRootInActiveWindow(),
              havingText(name).and(node -> DOCUMENTS.equals(String.valueOf(node.getPackageName()))));
      if (document == null) {
        return;
      }
      tap(document);
      try {
        selection.get(1, TimeUnit.SECONDS);
      } catch (TimeoutException ignored) {
        // A focus transition can consume the first tap after returning from another activity.
      }
    }
  }

  private Map<String, String> readDocuments() throws Exception {
    Uri[] files = awaitSelection();
    assertNotNull("The picker returned no documents", files);
    Map<String, String> documents = new HashMap<>();
    for (Uri uri : files) {
      String name;
      try (Cursor cursor = context.getContentResolver().query(
              uri, new String[]{OpenableColumns.DISPLAY_NAME}, null, null, null)) {
        assertNotNull(cursor);
        assertTrue(cursor.moveToFirst());
        name = cursor.getString(0);
      }
      try (InputStream input = context.getContentResolver().openInputStream(uri)) {
        assertNotNull(input);
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        byte[] buffer = new byte[256];
        int read;
        while ((read = input.read(buffer)) != -1) {
          bytes.write(buffer, 0, read);
        }
        documents.put(name, new String(bytes.toByteArray(), StandardCharsets.UTF_8));
      }
    }
    return documents;
  }

  private Uri[] awaitSelection() throws Exception {
    return selection.get(8, TimeUnit.SECONDS);
  }

  private AccessibilityNodeInfo waitFor(String name, Predicate<AccessibilityNodeInfo> matches) {
    long deadline = SystemClock.uptimeMillis() + 10_000;
    while (SystemClock.uptimeMillis() < deadline) {
      AccessibilityNodeInfo result = find(ui.getRootInActiveWindow(), matches);
      if (result != null) {
        return result;
      }
      SystemClock.sleep(100);
    }
    throw new AssertionError("Android UI element missing: " + name + " (root: " + ui.getRootInActiveWindow() + ")");
  }

  private AccessibilityNodeInfo find(AccessibilityNodeInfo node, Predicate<AccessibilityNodeInfo> matches) {
    if (node == null || matches.test(node)) {
      return node;
    }
    for (int i = 0; i < node.getChildCount(); i++) {
      AccessibilityNodeInfo found = find(node.getChild(i), matches);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  private Predicate<AccessibilityNodeInfo> havingText(String text) {
    return node -> text.equals(String.valueOf(node.getText()));
  }

  private boolean resourceContains(AccessibilityNodeInfo node, String pkg, String name) {
    String resource = node.getViewIdResourceName();
    return resource != null && resource.startsWith(pkg + ":id/") && resource.contains(name);
  }

  private void tap(AccessibilityNodeInfo node) {
    for (AccessibilityNodeInfo target = node; target != null; target = target.getParent()) {
      if (target.isClickable() && target.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
        return;
      }
    }
    touch(node, 0);
  }

  private void touch(AccessibilityNodeInfo node, int holdMillis) {
    Rect bounds = new Rect();
    node.getBoundsInScreen(bounds);
    String point = bounds.centerX() + " " + bounds.centerY();
    shellInput(holdMillis > 0 ? "swipe " + point + " " + point + " " + holdMillis : "tap " + point);
  }

  private void shellInput(String command) {
    try (InputStream response = new ParcelFileDescriptor.AutoCloseInputStream(
            ui.executeShellCommand("input " + command))) {
      byte[] output = new byte[256];
      assertEquals("Unexpected shell input output", -1, response.read(output));
    } catch (IOException error) {
      throw new AssertionError("Failed to drive the Android system UI", error);
    }
  }
}
