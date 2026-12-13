# GALACTIC COMMAND — versão 0.2

Protótipo em Godot 4.3 com visual 3D estilizado, câmera superior e interface pensada para Android.

## Instalar no celular
1. Baixe `build/GalacticCommand.apk` no Android.
2. Abra o arquivo e permita "instalar apps de fontes desconhecidas" quando o Android pedir.
3. O jogo abre na horizontal. Requer Android 5.0+ (ARM 32 ou 64 bits).

APK de **debug** (assinado com chave de teste) — serve para testar, não para a Play Store.

## Controles
- Toque: setas na direita movem a nave; botões para minerar, produzir caças, formar esquadrão, combater, disparar, reparar e salvar.
- PC: setas/WASD movem, Espaço dispara.

## Novidades da versão 0.2
- Construção de seis módulos: Reator, Tanques, Hangar, Oficina, Alojamentos e Laboratório.
- Custos de construção em recursos e bônus passivos de produção e capacidade.
- Produção de caças e esquadrão de até três escoltas que seguem a nave e atiram junto.
- Combate espacial com inimigos, integridade da nave, disparo, reparo e progressão de setor.
- Efeitos visuais de laser.
- Salvamento local de recursos, frota, progresso e estações (os módulos reaparecem ao reabrir).

## Gerar o APK de novo
Precisa de Godot 4.3 + export templates 4.3, Android SDK (build-tools 34) e JDK 17+.
Configure o SDK e o debug keystore em Editor > Configurações do Editor > Exportar > Android e rode:

    godot --headless --export-debug "Android" build/GalacticCommand.apk
