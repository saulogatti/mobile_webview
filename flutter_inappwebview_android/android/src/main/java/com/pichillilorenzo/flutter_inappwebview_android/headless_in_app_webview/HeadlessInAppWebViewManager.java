// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

/*
 *
 * Licensed to the Apache Software Foundation (ASF) under one
 * or more contributor license agreements.  See the NOTICE file
 * distributed with this work for additional information
 * regarding copyright ownership.  The ASF licenses this file
 * to you under the Apache License, Version 2.0 (the
 * "License"); you may not use this file except in compliance
 * with the License.  You may obtain a copy of the License at
 *
 *   http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing,
 * software distributed under the License is distributed on an
 * "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
 * KIND, either express or implied.  See the License for the
 * specific language governing permissions and limitations
 * under the License.
 *
 */

package com.pichillilorenzo.flutter_inappwebview_android.headless_in_app_webview;

import android.content.Context;
import android.util.Log;

import androidx.annotation.Nullable;
import androidx.annotation.NonNull;

import com.pichillilorenzo.flutter_inappwebview_android.InAppWebViewFlutterPlugin;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.HeadlessInAppWebViewApi;
import com.pichillilorenzo.flutter_inappwebview_android.pigeon.PigeonValues;
import com.pichillilorenzo.flutter_inappwebview_android.webview.in_app_webview.FlutterWebView;

import java.util.Collection;
import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;

public class HeadlessInAppWebViewManager implements HeadlessInAppWebViewApi.HeadlessInAppWebViewManagerHostApi {
  protected static final String LOG_TAG = "HeadlessInAppWebViewManager";

  public final Map<String, HeadlessInAppWebView> webViews = new HashMap<>();
  @Nullable
  public InAppWebViewFlutterPlugin plugin;
  @Nullable
  private BinaryMessenger messenger;

  public HeadlessInAppWebViewManager(final InAppWebViewFlutterPlugin plugin) {
    this.plugin = plugin;
    this.messenger = plugin.messenger;
    HeadlessInAppWebViewApi.HeadlessInAppWebViewManagerHostApi.setUp(plugin.messenger, this);
  }

  @Override
  public void run(@NonNull String id, @NonNull Map<String, Object> params) {
    try {
      // Settings and user script parsers cast ints to Integer; Pigeon sends Long.
      createWebView(id, PigeonValues.restoreMap(params));
    } catch (RuntimeException e) {
      if (e instanceof HeadlessInAppWebViewApi.FlutterError) {
        throw e;
      }
      throw new HeadlessInAppWebViewApi.FlutterError("error", e.getMessage(), Log.getStackTraceString(e));
    }
  }

  public void createWebView(String id, HashMap<String, Object> params) {
    if (plugin == null || (plugin.activity == null && plugin.applicationContext == null)) return;
    Context context = plugin.activity;
    if (context == null) {
      context = plugin.applicationContext;
    }
    FlutterWebView flutterWebView = new FlutterWebView(plugin, context, id, params);
    HeadlessInAppWebView headlessInAppWebView = new HeadlessInAppWebView(plugin, id, flutterWebView);
    webViews.put(id, headlessInAppWebView);

    headlessInAppWebView.prepare(params);
    headlessInAppWebView.onWebViewCreated();
    flutterWebView.makeInitialLoad(params);
  }

  public void dispose() {
    if (messenger != null) {
      HeadlessInAppWebViewApi.HeadlessInAppWebViewManagerHostApi.setUp(messenger, null);
      messenger = null;
    }
    Collection<HeadlessInAppWebView> headlessInAppWebViews = webViews.values();
    for (HeadlessInAppWebView headlessInAppWebView : headlessInAppWebViews) {
      if (headlessInAppWebView != null) {
        headlessInAppWebView.dispose();
      }
    }
    webViews.clear();
    plugin = null;
  }
}
