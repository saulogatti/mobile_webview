package com.pichillilorenzo.flutter_inappwebview_android_example;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.view.ViewGroup;
import android.webkit.WebChromeClient.FileChooserParams;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebView;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.InAppWebViewChromeClient;

import java.util.concurrent.CompletableFuture;

public class FileChooserTestActivity extends Activity {
  private InAppWebView webView;
  private InAppWebViewChromeClient chromeClient;
  Intent nextPickerResult;

  @Override
  protected void onCreate(Bundle state) {
    super.onCreate(state);
    InAppWebViewFlutterPlugin plugin = new InAppWebViewFlutterPlugin();
    plugin.activity = this;
    webView = new InAppWebView(this);
    chromeClient = new InAppWebViewChromeClient(plugin, webView, null);
    webView.setWebChromeClient(chromeClient);
    setContentView(webView);
  }

  CompletableFuture<Uri[]> openChooser(String accept, boolean multiple, boolean capture) {
    CompletableFuture<Uri[]> result = new CompletableFuture<>();
    chromeClient.onShowFileChooser(webView, result::complete, new FileChooserParams() {
      @Override
      public int getMode() {
        return multiple ? MODE_OPEN_MULTIPLE : MODE_OPEN;
      }

      @Override
      public String[] getAcceptTypes() {
        return new String[]{accept};
      }

      @Override
      public boolean isCaptureEnabled() {
        return capture;
      }

      @Override
      public CharSequence getTitle() {
        return null;
      }

      @Override
      public String getFilenameHint() {
        return null;
      }

      @Override
      public Intent createIntent() {
        return new Intent(Intent.ACTION_GET_CONTENT).setType(accept);
      }
    });
    return result;
  }

  @Override
  public void startActivityForResult(Intent intent, int requestCode) {
    Intent result = nextPickerResult;
    if (result == null) {
      super.startActivityForResult(intent, requestCode);
    } else {
      nextPickerResult = null;
      webView.post(() -> onActivityResult(requestCode, RESULT_OK, result));
    }
  }

  @Override
  protected void onActivityResult(int requestCode, int resultCode, Intent data) {
    if (!chromeClient.onActivityResult(requestCode, resultCode, data)) {
      super.onActivityResult(requestCode, resultCode, data);
    }
  }

  @Override
  protected void onDestroy() {
    chromeClient.dispose();
    ((ViewGroup) webView.getParent()).removeView(webView);
    webView.destroy();
    super.onDestroy();
  }
}
