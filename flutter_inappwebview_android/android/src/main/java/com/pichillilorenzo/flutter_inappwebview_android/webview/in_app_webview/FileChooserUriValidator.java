package com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview;

import android.content.ContentResolver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ProviderInfo;
import android.content.res.AssetFileDescriptor;
import android.net.Uri;
import android.os.Process;

import androidx.annotation.Nullable;

import java.io.File;
import java.io.IOException;

final class FileChooserUriValidator {
  private FileChooserUriValidator() {}

  @Nullable
  static Uri[] validate(Context context, @Nullable Uri[] uris, boolean allowMultiple, boolean fromApp) {
    if (uris == null || uris.length == 0 || (!allowMultiple && uris.length != 1)) {
      return null;
    }
    for (Uri uri : uris) {
      if (!isReadable(context, uri, fromApp)) {
        return null;
      }
    }
    return uris;
  }

  private static boolean isReadable(Context context, @Nullable Uri uri, boolean fromApp) {
    if (uri == null || !uri.isHierarchical()) {
      return false;
    }
    if (fromApp && ContentResolver.SCHEME_FILE.equals(uri.getScheme())) {
      String path = uri.getPath();
      String authority = uri.getAuthority();
      if (path == null || !path.startsWith("/") || (authority != null && !authority.isEmpty())) {
        return false;
      }
      File file = new File(path);
      try {
        return file.isFile() && file.canRead();
      } catch (SecurityException ignored) {
        return false;
      }
    }
    if (!ContentResolver.SCHEME_CONTENT.equals(uri.getScheme()) ||
            uri.getHost() == null || uri.getHost().isEmpty()) {
      return false;
    }

    try {
      if (!fromApp) {
        ProviderInfo provider = context.getPackageManager().resolveContentProvider(uri.getHost(), 0);
        if (provider == null || provider.applicationInfo.uid == Process.myUid() ||
                context.getPackageName().equals(provider.packageName) ||
                context.checkUriPermission(uri, Process.myPid(), Process.myUid(),
                        Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) {
          return false;
        }
      }
      try (AssetFileDescriptor descriptor = context.getContentResolver().openAssetFileDescriptor(uri, "r")) {
        return descriptor != null;
      }
    } catch (IOException | RuntimeException ignored) {
      return false;
    }
  }
}
