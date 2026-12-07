// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

package com.pichillilorenzo.flutter_inappwebview_android.print_job;

import android.os.Build;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.RequiresApi;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PrintJobControllerApi;
import com.pichillilorenzo.flutter_inappwebview_android.types.Disposable;
import com.pichillilorenzo.flutter_inappwebview_android.types.PrintJobInfoExt;

import io.flutter.plugin.common.BinaryMessenger;

@RequiresApi(api = Build.VERSION_CODES.KITKAT)
public class PrintJobController implements Disposable, PrintJobControllerApi.PrintJobControllerHostApi {
  protected static final String LOG_TAG = "PrintJob";

  @NonNull
  public String id;
  @Nullable
  public InAppWebViewFlutterPlugin plugin;
  @Nullable
  public android.print.PrintJob job;
  @Nullable
  public PrintJobSettings settings;
  @Nullable
  private BinaryMessenger messenger;
  @Nullable
  private PrintJobControllerApi.PrintJobControllerFlutterApi flutterApi;

  public PrintJobController(@NonNull String id, @Nullable PrintJobSettings settings,
                            @NonNull InAppWebViewFlutterPlugin plugin) {
    this.id = id;
    this.plugin = plugin;
    this.settings = settings;
    this.messenger = plugin.messenger;
    this.flutterApi = new PrintJobControllerApi.PrintJobControllerFlutterApi(plugin.messenger, id);
    PrintJobControllerApi.PrintJobControllerHostApi.setUp(plugin.messenger, id, this);
  }

  public void setJob(@Nullable android.print.PrintJob job) {
    this.job = job;
  }

  @Override
  public void cancel() {
    try {
      if (this.job != null) {
        this.job.cancel();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Override
  public void restart() {
    try {
      if (this.job != null) {
        this.job.restart();
      }
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  @Nullable
  @Override
  public PrintJobControllerApi.AndroidPrintJobInfo getInfo() {
    try {
      if (this.job == null) {
        return null;
      }
      PrintJobInfoExt info = PrintJobInfoExt.fromPrintJobInfo(this.job.getInfo());
      if (info == null) {
        return null;
      }
      return new PrintJobControllerApi.AndroidPrintJobInfo.Builder()
              .setState(Long.valueOf(info.getState()))
              .setCopies(Long.valueOf(info.getCopies()))
              .setNumberOfPages(info.getNumberOfPages() != null ? Long.valueOf(info.getNumberOfPages()) : null)
              .setCreationTime(Long.valueOf(info.getCreationTime()))
              .setLabel(info.getLabel())
              .setPrinterId(info.getPrinterId())
              .setAttributes(info.getAttributes() != null ? info.getAttributes().toMap() : null)
              .build();
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void disposeNoCancel() {
    clearApis();
    if (plugin != null) {
      PrintJobManager printJobManager = plugin.printJobManager;
      if (printJobManager != null && printJobManager.jobs.containsKey(id)) {
        printJobManager.jobs.put(id, null);
      }
    }
    if (job != null) {
      job = null;
    }
    plugin = null;
  }

  @Override
  public void dispose() {
    try {
      clearApis();
      if (plugin != null) {
        PrintJobManager printJobManager = plugin.printJobManager;
        if (printJobManager != null && printJobManager.jobs.containsKey(id)) {
          printJobManager.jobs.put(id, null);
        }
      }
      if (job != null) {
        job.cancel();
        job = null;
      }
      plugin = null;
    } catch (RuntimeException e) {
      throw asFlutterError(e);
    }
  }

  public void onComplete(boolean completed, @Nullable String error) {
    if (flutterApi == null) return;
    flutterApi.onComplete(completed, error, new PrintJobControllerApi.VoidResult() {
      @Override
      public void success() {
      }

      @Override
      public void error(@NonNull Throwable error) {
        Log.e(LOG_TAG, "onComplete failed", error);
      }
    });
  }

  private void clearApis() {
    if (messenger != null) {
      PrintJobControllerApi.PrintJobControllerHostApi.setUp(messenger, id, null);
      messenger = null;
    }
    flutterApi = null;
  }

  @NonNull
  private static PrintJobControllerApi.FlutterError asFlutterError(@NonNull RuntimeException e) {
    if (e instanceof PrintJobControllerApi.FlutterError) {
      return (PrintJobControllerApi.FlutterError) e;
    }
    return new PrintJobControllerApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
  }
}
