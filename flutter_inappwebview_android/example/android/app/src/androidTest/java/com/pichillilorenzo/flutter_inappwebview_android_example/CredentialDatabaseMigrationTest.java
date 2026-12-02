package com.pichillilorenzo.flutter_inappwebview_android_example;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import android.content.Context;
import android.content.ContextWrapper;
import android.database.Cursor;
import android.database.DatabaseErrorHandler;
import android.database.sqlite.SQLiteConstraintException;
import android.database.sqlite.SQLiteDatabase;

import androidx.test.platform.app.InstrumentationRegistry;

import com.pichillilorenzo.flutter_inappwebview_android.credential_database.CredentialDatabase;
import com.pichillilorenzo.flutter_inappwebview_android.credential_database.CredentialDatabaseHelper;
import com.pichillilorenzo.flutter_inappwebview_android.credential_database.URLCredentialDao;
import com.pichillilorenzo.flutter_inappwebview_android.credential_database.URLProtectionSpaceDao;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLCredential;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;

import org.junit.Test;

import java.io.File;
import java.io.IOException;
import java.util.List;
import java.util.UUID;

public class CredentialDatabaseMigrationTest {
  private final Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();

  @Test
  public void upgradesVersionTwoWithoutReattachingOrphanedCredentials() throws IOException {
    File file = File.createTempFile("credential-v2-", ".db", context.getCacheDir());
    try {
      createLegacyDatabase(file);
      try (CredentialDatabaseHelper helper = isolatedHelper(file)) {
        SQLiteDatabase database = helper.getWritableDatabase();
        assertEquals(3, database.getVersion());
        assertEquals(1, scalar(database, "PRAGMA foreign_keys"));
        assertEquals(0, scalar(database, "SELECT COUNT(*) FROM credential WHERE username = 'orphan-fixture'"));
        assertEquals(0, foreignKeyViolations(database));

        URLProtectionSpaceDao spaces = new URLProtectionSpaceDao(helper);
        URLCredentialDao credentials = new URLCredentialDao(helper);
        URLProtectionSpace retained = spaces.find("retained.example.test", "https", null, null);
        assertNotNull(retained);
        assertNull(retained.toMap().get("port"));
        assertEquals(Long.valueOf(41), retained.getId());
        List<URLCredential> saved = credentials.getAllByProtectionSpaceId(retained.getId());
        assertEquals(2, saved.size());
        assertNotNull(credentials.find("retained-fixture", "synthetic-1", retained.getId()));
        assertNotNull(credentials.find("another-fixture", "synthetic-2", retained.getId()));

        long reusedId = spaces.insert(new URLProtectionSpace(null, "replacement.example.test", "https", "new", 443));
        assertEquals(42, reusedId);
        assertTrue(credentials.getAllByProtectionSpaceId(reusedId).isEmpty());
      }
      try (CredentialDatabaseHelper reopened = isolatedHelper(file)) {
        SQLiteDatabase database = reopened.getReadableDatabase();
        assertEquals(3, database.getVersion());
        assertEquals(1, scalar(database, "PRAGMA foreign_keys"));
        assertEquals(2, scalar(database, "SELECT COUNT(*) FROM credential"));
        assertEquals(0, foreignKeyViolations(database));
      }
    } finally {
      SQLiteDatabase.deleteDatabase(file);
    }
  }

  @Test
  public void removesOneCredentialAndCascadesOnlyWithinTheRequestedProtectionSpace() {
    CredentialDatabase database = CredentialDatabase.getInstance(context);
    String host = UUID.randomUUID() + ".example.test";
    try {
      database.setHttpAuthCredential(host, "https", null, null, "remove-fixture", "synthetic-1");
      database.setHttpAuthCredential(host, "https", null, null, "cascade-fixture", "synthetic-2");
      database.setHttpAuthCredential(host, "https", "separate", 443, "keep-fixture", "synthetic-3");
      long deletedId = database.protectionSpaceDao.find(host, "https", null, null).getId();

      database.removeHttpAuthCredential(host, "https", null, null, "remove-fixture", "synthetic-1");
      database.removeHttpAuthCredential(host, "https", null, null, "remove-fixture", "synthetic-1");
      List<URLCredential> remaining = database.getHttpAuthCredentials(host, "https", null, null);
      assertEquals(1, remaining.size());
      assertEquals("cascade-fixture", remaining.get(0).getUsername());

      database.removeHttpAuthCredentials(host, "https", null, null);
      database.removeHttpAuthCredentials(host, "https", null, null);
      assertNull(database.protectionSpaceDao.find(host, "https", null, null));
      assertTrue(database.credentialDao.getAllByProtectionSpaceId(deletedId).isEmpty());
      List<URLCredential> isolated = database.getHttpAuthCredentials(host, "https", "separate", 443);
      assertEquals(1, isolated.size());
      assertEquals("keep-fixture", isolated.get(0).getUsername());
    } finally {
      database.removeHttpAuthCredentials(host, "https", null, null);
      database.removeHttpAuthCredentials(host, "https", "separate", 443);
    }
  }

  @Test
  public void freshDatabaseRejectsOrphansAndClearsAllCredentials() throws IOException {
    File file = File.createTempFile("credential-fresh-", ".db", context.getCacheDir());
    try (CredentialDatabaseHelper helper = isolatedHelper(file)) {
      SQLiteDatabase database = helper.getWritableDatabase();
      assertEquals(1, scalar(database, "PRAGMA foreign_keys"));
      try {
        database.execSQL("INSERT INTO credential(username, password, protection_space_id) " +
                "VALUES ('invalid-fixture', 'synthetic', 123)");
        fail("The database accepted a credential without a protection space");
      } catch (SQLiteConstraintException expected) {
        assertEquals(0, scalar(database, "SELECT COUNT(*) FROM credential"));
      }
      long parentId = new URLProtectionSpaceDao(helper).insert(
              new URLProtectionSpace(null, "clear.example.test", "https", "clear", 443));
      new URLCredentialDao(helper).insert(new URLCredential(null, "clear-fixture", "synthetic", parentId));
      assertEquals(1, scalar(database, "SELECT COUNT(*) FROM credential"));

      helper.clearAllTables(database);
      assertEquals(0, scalar(database, "SELECT COUNT(*) FROM credential"));
      assertEquals(0, scalar(database, "SELECT COUNT(*) FROM protection_space"));
      assertEquals(0, foreignKeyViolations(database));
    } finally {
      SQLiteDatabase.deleteDatabase(file);
    }
  }

  private CredentialDatabaseHelper isolatedHelper(File file) {
    return new CredentialDatabaseHelper(new ContextWrapper(context) {
      @Override
      public File getDatabasePath(String name) {
        return file;
      }

      @Override
      public SQLiteDatabase openOrCreateDatabase(String name, int mode, SQLiteDatabase.CursorFactory factory,
                                                   DatabaseErrorHandler errorHandler) {
        return SQLiteDatabase.openOrCreateDatabase(file.getPath(), factory, errorHandler);
      }
    });
  }

  private void createLegacyDatabase(File file) {
    try (SQLiteDatabase database = SQLiteDatabase.openOrCreateDatabase(file, null)) {
      database.setForeignKeyConstraintsEnabled(false);
      // Freeze the v2 schema so changes in production cannot silently update the fixture.
      database.execSQL("CREATE TABLE protection_space (_id INTEGER PRIMARY KEY, host TEXT NOT NULL, " +
              "protocol TEXT, realm TEXT, port INTEGER, UNIQUE(host, protocol, realm, port))");
      database.execSQL("CREATE TABLE credential (_id INTEGER PRIMARY KEY, username TEXT NOT NULL, " +
              "password TEXT NOT NULL, protection_space_id INTEGER NOT NULL, " +
              "UNIQUE(username, password, protection_space_id), " +
              "FOREIGN KEY(protection_space_id) REFERENCES protection_space(_id) ON DELETE CASCADE)");
      database.execSQL("INSERT INTO protection_space VALUES (41, 'retained.example.test', 'https', NULL, NULL)," +
              " (42, 'deleted.example.test', 'https', 'deleted', 443)");
      database.execSQL("INSERT INTO credential VALUES (1, 'retained-fixture', 'synthetic-1', 41)," +
              " (2, 'another-fixture', 'synthetic-2', 41), (3, 'orphan-fixture', 'synthetic-3', 42)");
      database.execSQL("DELETE FROM protection_space WHERE _id = 42");
      assertEquals(1, foreignKeyViolations(database));
      database.setVersion(2);
    }
  }

  private long scalar(SQLiteDatabase database, String sql) {
    try (Cursor cursor = database.rawQuery(sql, null)) {
      assertTrue(cursor.moveToFirst());
      return cursor.getLong(0);
    }
  }

  private int foreignKeyViolations(SQLiteDatabase database) {
    try (Cursor cursor = database.rawQuery("PRAGMA foreign_key_check", null)) {
      return cursor.getCount();
    }
  }
}
