package com.pedravale.dueloverde;

import android.app.Activity;
import android.content.Context;
import android.os.Build;
import android.os.Bundle;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.view.View;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayInputStream;
import java.io.IOException;

/** Casca do jogo: um WebView em tela cheia que serve os arquivos de assets/www. Nada sai para a internet. */
public class MainActivity extends Activity {
  private static final String SITE = "https://duelo.local/";
  private WebView web;

  @Override protected void onCreate(Bundle b) {
    super.onCreate(b);
    getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    web = new WebView(this);
    web.setBackgroundColor(0xFF24453A);
    web.setOverScrollMode(View.OVER_SCROLL_NEVER);
    WebSettings s = web.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setMediaPlaybackRequiresUserGesture(false);
    s.setAllowFileAccess(false);
    s.setAllowContentAccess(false);
    s.setTextZoom(100);
    web.addJavascriptInterface(new Ponte(), "Android");
    web.setWebViewClient(new WebViewClient() {
      @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
        String u = r.getUrl().toString();
        if (!u.startsWith(SITE)) return vazio();
        String c = r.getUrl().getPath().substring(1);
        try { return new WebResourceResponse(tipo(c), texto(c) ? "utf-8" : null, getAssets().open("www/" + (c.isEmpty() ? "index.html" : c))); }
        catch (IOException e) { return vazio(); }
      }
      @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) { return !r.getUrl().toString().startsWith(SITE); }
    });
    setContentView(web);
    imersivo();
    web.loadUrl(SITE + "index.html");
  }

  private static WebResourceResponse vazio() { return new WebResourceResponse("text/plain", "utf-8", 404, "Nao achei", null, new ByteArrayInputStream(new byte[0])); }
  private static boolean texto(String c) { return c.isEmpty() || c.endsWith(".html") || c.endsWith(".js"); }
  private static String tipo(String c) {
    if (c.isEmpty() || c.endsWith(".html")) return "text/html";
    if (c.endsWith(".js")) return "text/javascript";
    if (c.endsWith(".woff2")) return "font/woff2";
    return "application/octet-stream";
  }

  private void imersivo() {
    web.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
      | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
  }
  @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) imersivo(); }
  @Override protected void onPause() { super.onPause(); web.onPause(); }
  @Override protected void onResume() { super.onResume(); web.onResume(); }
  @Override protected void onDestroy() { web.destroy(); super.onDestroy(); }

  /** voltar: pausa a luta ou volta ao menu; no menu, fecha o jogo */
  @Override public void onBackPressed() {
    web.evaluateJavascript("window.voltar ? window.voltar() : false", new ValueCallback<String>() {
      @Override public void onReceiveValue(String r) { if (!"true".equals(r)) finish(); }
    });
  }

  private class Ponte {
    @JavascriptInterface public void vibrar(int ms) {
      Vibrator v = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
      if (v == null || !v.hasVibrator()) return;
      int d = Math.max(1, Math.min(ms, 300));
      if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createOneShot(d, VibrationEffect.DEFAULT_AMPLITUDE)); else v.vibrate(d);
    }
  }
}
