package com.arca7.jogo;

import android.app.Activity;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;

// ARCA-7: o jogo roda numa WebView. Os arquivos ficam em assets/www e são servidos
// por um endereço https "falso" (appassets.androidplatform.net) para os módulos JS funcionarem.
public class MainActivity extends Activity {
    private static final String HOST = "appassets.androidplatform.net";
    private WebView web;

    @Override
    protected void onCreate(Bundle estado) {
        super.onCreate(estado);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        web.setBackgroundColor(Color.BLACK);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(false);
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest req) {
                Uri u = req.getUrl();
                if (!HOST.equals(u.getHost())) return null;
                String caminho = u.getPath();
                if (caminho == null || caminho.equals("/") || caminho.isEmpty()) caminho = "/index.html";
                try {
                    InputStream in = getAssets().open("www" + caminho);
                    String tipo = tipoMime(caminho);
                    WebResourceResponse r = new WebResourceResponse(tipo, tipo.startsWith("image") ? null : "UTF-8", in);
                    Map<String, String> h = new HashMap<>();
                    h.put("Access-Control-Allow-Origin", "*");
                    h.put("Cache-Control", "no-cache");
                    r.setResponseHeaders(h);
                    return r;
                } catch (Exception e) {
                    return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found", null, null);
                }
            }
        });
        setContentView(web);
        telaCheia();
        if (estado != null) web.restoreState(estado);
        else web.loadUrl("https://" + HOST + "/index.html");
    }

    private static String tipoMime(String c) {
        if (c.endsWith(".html")) return "text/html";
        if (c.endsWith(".js")) return "text/javascript";
        if (c.endsWith(".css")) return "text/css";
        if (c.endsWith(".png")) return "image/png";
        if (c.endsWith(".json")) return "application/json";
        return "application/octet-stream";
    }

    @SuppressWarnings("deprecation")
    private void telaCheia() {
        web.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
    }

    @Override
    public void onWindowFocusChanged(boolean foco) { super.onWindowFocusChanged(foco); if (foco) telaCheia(); }

    @Override
    protected void onSaveInstanceState(Bundle estado) { super.onSaveInstanceState(estado); web.saveState(estado); }

    @Override
    protected void onPause() {
        // salva o jogo sempre que o app vai para segundo plano
        web.evaluateJavascript("window.ARCA && ARCA.salvar && ARCA.salvar()", null);
        web.onPause();
        super.onPause();
    }

    @Override
    protected void onResume() { super.onResume(); web.onResume(); telaCheia(); }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        // o botão voltar fecha o painel aberto; se não houver, manda o app para segundo plano
        web.evaluateJavascript("(function(){var p=document.querySelector('#painel:not(.oculto) [data-fechar]');if(p){p.dispatchEvent(new PointerEvent('pointerdown',{bubbles:true,button:0}));return 1}return 0})()",
            new ValueCallback<String>() {
                @Override public void onReceiveValue(String r) { if (!"1".equals(r)) moveTaskToBack(true); }
            });
    }
}
