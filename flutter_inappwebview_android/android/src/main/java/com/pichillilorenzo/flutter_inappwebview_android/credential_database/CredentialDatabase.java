package com.pichillilorenzo.flutter_inappwebview_android.credential_database;

import android.content.Context;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteException;

import com.pichillilorenzo.flutter_inappwebview_android.types.URLCredential;
import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;

import java.util.ArrayList;
import java.util.List;

public class CredentialDatabase {

  private static CredentialDatabase instance;
  static final String LOG_TAG = "CredentialDatabase";

  // If you change the database schema, you must increment the database version.
  public static final int DATABASE_VERSION = 3;
  public static final String DATABASE_NAME = "CredentialDatabase.db";

  public URLProtectionSpaceDao protectionSpaceDao;
  public URLCredentialDao credentialDao;
  public CredentialDatabaseHelper db;

  private CredentialDatabase() {}

  private CredentialDatabase(CredentialDatabaseHelper db, URLProtectionSpaceDao protectionSpaceDao, URLCredentialDao credentialDao) {
    this.db = db;
    this.protectionSpaceDao = protectionSpaceDao;
    this.credentialDao = credentialDao;
  }

  public static synchronized CredentialDatabase getInstance(Context context) {
    if (instance != null)
      return instance;
    CredentialDatabaseHelper db = new CredentialDatabaseHelper(context);
    instance = new CredentialDatabase(db, new URLProtectionSpaceDao(db), new URLCredentialDao(db));
    return instance;
  }

  public synchronized List<URLCredential> getHttpAuthCredentials(String host, String protocol, String realm, Integer port) {
    List<URLCredential> credentials = new ArrayList<>();
    URLProtectionSpace protectionSpace = protectionSpaceDao.find(host, protocol, realm, port);
    if (protectionSpace != null) {
      credentials = credentialDao.getAllByProtectionSpaceId(protectionSpace.getId());
    }
    return credentials;
  }

  public synchronized void clearAllAuthCredentials() {
    db.clearAllTables(db.getWritableDatabase());
  }

  public void removeHttpAuthCredentials(String host, String protocol, String realm, Integer port) {
    runInWriteTransaction(() -> {
      URLProtectionSpace protectionSpace = protectionSpaceDao.find(host, protocol, realm, port);
      if (protectionSpace != null) {
        protectionSpaceDao.delete(protectionSpace);
      }
    });
  }

  public void removeHttpAuthCredential(String host, String protocol, String realm, Integer port, String username, String password) {
    runInWriteTransaction(() -> {
      URLProtectionSpace protectionSpace = protectionSpaceDao.find(host, protocol, realm, port);
      if (protectionSpace == null) {
        return;
      }
      URLCredential credential = credentialDao.find(username, password, protectionSpace.getId());
      if (credential != null) {
        credentialDao.delete(credential);
      }
    });
  }

  public void setHttpAuthCredential(String host, String protocol, String realm, Integer port, String username, String password) {
    runInWriteTransaction(() -> {
      URLProtectionSpace protectionSpace = protectionSpaceDao.find(host, protocol, realm, port);
      long protectionSpaceId = protectionSpace == null
              ? protectionSpaceDao.insert(host, protocol, realm, port)
              : protectionSpace.getId();
      if (protectionSpaceId < 0) {
        throw new SQLiteException("Could not create the HTTP authentication protection space");
      }
      if (credentialDao.find(username, password, protectionSpaceId) == null &&
              credentialDao.insert(new URLCredential(null, username, password, protectionSpaceId)) < 0) {
        throw new SQLiteException("Could not save the HTTP authentication credential");
      }
    });
  }

  // Serialize the two-step protection-space lookup with writers in this process.
  private synchronized void runInWriteTransaction(Runnable action) {
    SQLiteDatabase database = db.getWritableDatabase();
    database.beginTransaction();
    try {
      action.run();
      database.setTransactionSuccessful();
    } finally {
      database.endTransaction();
    }
  }
}
