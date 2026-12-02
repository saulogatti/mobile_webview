package com.pichillilorenzo.flutter_inappwebview_android.credential_database;

import android.content.ContentValues;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;

import com.pichillilorenzo.flutter_inappwebview_android.types.URLProtectionSpace;

import java.util.ArrayList;
import java.util.List;

public class URLProtectionSpaceDao {
  CredentialDatabaseHelper credentialDatabaseHelper;
  String[] projection = {
          URLProtectionSpaceContract.FeedEntry._ID,
          URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_HOST,
          URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PROTOCOL,
          URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_REALM,
          URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PORT
  };

  public URLProtectionSpaceDao(CredentialDatabaseHelper credentialDatabaseHelper) {
    this.credentialDatabaseHelper = credentialDatabaseHelper;
  }

  public List<URLProtectionSpace> getAll() {
    SQLiteDatabase readableDatabase = credentialDatabaseHelper.getReadableDatabase();

    Cursor cursor = readableDatabase.query(
            URLProtectionSpaceContract.FeedEntry.TABLE_NAME,
            projection,
            null,
            null,
            null,
            null,
            null
    );

    List<URLProtectionSpace> URLProtectionSpaces = new ArrayList<>();
    while (cursor.moveToNext()) {
      URLProtectionSpaces.add(readProtectionSpace(cursor));
    }
    cursor.close();

    return URLProtectionSpaces;
  }

  public URLProtectionSpace find(String host, String protocol, String realm, Integer port) {
    SQLiteDatabase readableDatabase = credentialDatabaseHelper.getReadableDatabase();

    StringBuilder selection = new StringBuilder(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_HOST + " = ?");
    List<String> args = new ArrayList<>();
    args.add(host);
    appendMatch(selection, args, URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PROTOCOL, protocol);
    appendMatch(selection, args, URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_REALM, realm);
    appendMatch(selection, args, URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PORT, port);

    Cursor cursor = readableDatabase.query(
            URLProtectionSpaceContract.FeedEntry.TABLE_NAME,
            projection,
            selection.toString(),
            args.toArray(new String[0]),
            null,
            null,
            null
    );

    URLProtectionSpace protectionSpace = cursor.moveToFirst() ? readProtectionSpace(cursor) : null;
    cursor.close();

    return protectionSpace;
  }

  private static URLProtectionSpace readProtectionSpace(Cursor cursor) {
    Long id = cursor.getLong(cursor.getColumnIndexOrThrow(URLProtectionSpaceContract.FeedEntry._ID));
    String host = cursor.getString(cursor.getColumnIndexOrThrow(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_HOST));
    String protocol = cursor.getString(cursor.getColumnIndexOrThrow(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PROTOCOL));
    String realm = cursor.getString(cursor.getColumnIndexOrThrow(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_REALM));
    int portIndex = cursor.getColumnIndexOrThrow(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PORT);
    Integer port = cursor.isNull(portIndex) ? null : cursor.getInt(portIndex);
    return new URLProtectionSpace(id, host, protocol, realm, port);
  }

  public long insert(URLProtectionSpace URLProtectionSpace) {
    return insert(URLProtectionSpace.getHost(), URLProtectionSpace.getProtocol(),
            URLProtectionSpace.getRealm(), URLProtectionSpace.getPort());
  }

  long insert(String host, String protocol, String realm, Integer port) {
    ContentValues protectionSpaceValues = new ContentValues();
    protectionSpaceValues.put(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_HOST, host);
    protectionSpaceValues.put(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PROTOCOL, protocol);
    protectionSpaceValues.put(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_REALM, realm);
    protectionSpaceValues.put(URLProtectionSpaceContract.FeedEntry.COLUMN_NAME_PORT, port);

    return credentialDatabaseHelper.getWritableDatabase().insert(URLProtectionSpaceContract.FeedEntry.TABLE_NAME, null, protectionSpaceValues);
  }

  private static void appendMatch(StringBuilder selection, List<String> args, String column, Object value) {
    selection.append(" AND ").append(column);
    if (value == null) {
      selection.append(" IS NULL");
    } else {
      selection.append(" = ?");
      args.add(value.toString());
    }
  }

  public long delete(URLProtectionSpace URLProtectionSpace) {
    String whereClause = URLProtectionSpaceContract.FeedEntry._ID + " = ?";
    String[] whereArgs = {URLProtectionSpace.getId().toString()};

    return credentialDatabaseHelper.getWritableDatabase().delete(URLProtectionSpaceContract.FeedEntry.TABLE_NAME, whereClause, whereArgs);
  }
}
