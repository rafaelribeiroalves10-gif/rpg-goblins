# ARCA-7 para Android (APK)

App Android que roda o jogo de `../nave/` numa WebView, offline (os arquivos vão dentro do APK, em `assets/www`).

## Instalar
1. Copie `ARCA-7.apk` para o celular (Android 7.0 ou mais novo).
2. Abra o arquivo e permita "instalar apps de fontes desconhecidas" quando o Android pedir.
3. O jogo abre deitado (paisagem), em tela cheia. O save fica no próprio app.

## Gerar de novo (depois de mexer em `nave/`)
Precisa de JDK 17+ e Android SDK com `platforms;android-34` e `build-tools;35.0.0` (sem Gradle):

    ANDROID_HOME=/caminho/do/sdk ./build-apk.sh

O script copia `nave/{index.html,js,lib}`, compila com aapt2 + javac + d8, alinha e assina.
`arca7-teste.keystore` é uma chave de TESTE (senha `arca7teste`), versionada para que
atualizações instalem por cima da versão anterior. Para publicar na loja, gere uma chave própria.
Suba o `versionCode` no script a cada versão nova.
