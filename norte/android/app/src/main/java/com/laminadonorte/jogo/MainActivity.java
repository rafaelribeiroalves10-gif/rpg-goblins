package com.laminadonorte.jogo;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

// O app é só uma janela para o jogo: carrega norte/index.html de dentro do APK, em tela cheia.
public class MainActivity extends Activity {
    private WebView web;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);            // salvamento (localStorage)
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(true);
        web.setWebViewClient(new WebViewClient());
        web.setBackgroundColor(0xff0b0c10);
        setContentView(web);
        telaCheia();
        web.loadUrl("file:///android_asset/index.html");
    }

    private void telaCheia() {
        web.setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
    }

    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) telaCheia(); }

    // voltar: pausa o jogo; se já estiver no menu, fecha o app
    @Override public void onBackPressed() {
        web.evaluateJavascript("(function(){ if (typeof jogando !== 'undefined' && jogando) { if (invAberto) abrirInv(false); else pausar(); return 1; } return 0; })()",
            v -> { if (!"1".equals(v)) finish(); });
    }

    @Override protected void onPause() { super.onPause(); web.evaluateJavascript("try{ if (jogando) { salvar(); pausar(); } }catch(e){}", null); web.onPause(); }
    @Override protected void onResume() { super.onResume(); web.onResume(); }
}
