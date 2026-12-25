# Eldoria 0.2.4 — projeto Godot 3.5 (Next Engine 2.0)

O Eldoria recriado como **projeto Godot 3.5 de verdade**, rodando na
**Godot 3.5.3-stable** oficial. A **Next Engine 2.0** é a nossa camada por
cima da Godot: autoloads GDScript reutilizáveis em `next_engine/`
(qualidade/presets, save, eventos/sinais, UI, captura/teste automático).
Nenhum código da Godot foi copiado — usamos o motor oficial como base
(licença MIT em `../docs/GODOT_LICENSE.txt`). A versão C99+raylib na raiz do
repositório continua como legado/referência.

Conteúdo limpo e para toda a família. Um jogo do Badrezin.

## Como abrir e rodar

1. Baixe a **Godot 3.5.3-stable** (editor) em
   https://godotengine.org/download/3.x ou nos releases do GitHub
   (`godotengine/godot`, tag `3.5.3-stable`).
2. Abra o editor → **Import** → escolha `godot/project.godot`.
3. Aperte **F5** (rodar) — abre o menu principal.

Pela linha de comando (Linux):

```bash
Godot_v3.5.3-stable_x11.64 --path godot/
# teste automático (menu -> mundo -> 3 cristais -> pausa -> qualidade -> menu):
Godot_v3.5.3-stable_x11.64 --path godot/ -- --eldoria-test --eldoria-quality=Baixo
# screenshot automático:
Godot_v3.5.3-stable_x11.64 --path godot/ -- --eldoria-shot=vale --eldoria-shot-out=/tmp/vale.png
```

## O jogo

- **Menu principal** → Jogar / Continuar / Opções / Sair.
- **Vale das Lanternas**: terreno com grama e caminho de terra, céu com sol,
  montanhas com neve, lago, cabana, árvores, lanternas acesas, cristais,
  flores/tufos/pedras instanciados, pólen/vagalumes (Médio/Alto).
- **Quest "As Lanternas do Vale"**: coletar os **3 Cristais de Aurora**
  (contador no HUD, mensagem e fanfarra ao completar).
- **Personagens**: herói em 3ª pessoa (`assets/models/characters/hero.glb`),
  guardião, aldeã e a raposa pet que acompanha o herói. Se algum `.glb`
  faltar, o jogo monta um personagem estilizado de reserva (fallback).
- **Controles**: WASD/setas andar, mouse (clique captura) ou Q/E câmera,
  roda do mouse zoom, Shift correr (fôlego), Espaço pular, F esquiva,
  ESC pausa. HUD com vida e fôlego.
- **Save** automático em `user://eldoria_save.cfg` (qualidade, volumes,
  cristais coletados).

## Presets de qualidade (Next Engine)

| Preset | Resolução | Sombras | Glow | Partículas | Luzes pontuais | MSAA |
|---|---|---|---|---|---|---|
| **Baixo** | 960×540 | desligadas | desligado | desligadas | 2 | off |
| **Médio** | 1280×720 | ligadas (70 m) | ligado | ligadas | 5 | 2× |
| **Alto** | 1920×1080 | ligadas (110 m) | ligado | ligadas | 9 | 4× |

Mínimo pensado: **iMac 2011 / i3 2ª geração / 6 GB RAM / 256 MB VRAM**
(preset Baixo). Troque em **Opções** no menu ou na pausa.

### GLES3 × GLES2 (iMac 2011)

O padrão é **GLES3** (glow, fog e tonemap bonitos; no macOS usa OpenGL 3.3).
Num iMac 2011 com GPU Intel HD 3000 o OpenGL 3.3 pode falhar — nesse caso
rode o executável exportado com `--video-driver GLES2` ou troque
`rendering/quality/driver/driver_name` para `"GLES2"` no `project.godot`.
No preset Baixo (sem glow/sombras/partículas) o GLES2 continua jogável.

## Exportar

`export_presets.cfg` já traz **Windows Desktop**, **macOS** (Intel,
mínimo 10.13 configurado; Apple Silicon 11.0), **Linux/X11** e **Android**
(arm64 + armv7, pacote `com.badrezin.eldoria`, versão 0.2.4/código 24).

1. No editor: **Editor → Manage Export Templates → Download** (3.5.3).
2. **Project → Export** → escolha a plataforma → Export Project.

Ou pela linha de comando, com os templates instalados em
`~/.local/share/godot/templates/3.5.3.stable/`:

```bash
Godot_v3.5.3-stable_linux_headless.64 --headless --path godot/ \
  --export "Linux/X11" build/godot/linux/Eldoria.x86_64
```

Android exige SDK/JDK e keystore (debug serve para testar); macOS sai sem
assinatura/notarização (abrir com botão direito → Abrir na primeira vez).
O workflow `.github/workflows/build-godot-024.yml` faz esses exports no
GitHub Actions e guarda os pacotes como artifacts (sem publicar release).

## Estrutura

```
godot/
  project.godot          # Eldoria, 1280x720 stretch, GLES3, inputs
  export_presets.cfg     # Windows / macOS / Linux / Android
  next_engine/           # Next Engine 2.0 (autoloads + UI + teste)
  scenes/                # MainMenu, World, HUD, PauseMenu, OptionsPanel
  scripts/               # mundo, jogador, NPCs, HUD, menus, personagens
  assets/                # texturas, modelos .glb, áudio e fontes (autocontido)
```

## O que foi portado × legado C

Portado: Vale das Lanternas, quest dos 3 cristais, HUD vida/fôlego,
presets Baixo/Médio/Alto, menu/pausa/opções, música/SFX, modelos e
texturas 0.2.4, personagens novos em `.glb`.
Ainda só no legado C: demais regiões/bosses, inventário/craft, vozes das
cenas e o launcher — candidatos para a 1.0 sobre esta base Godot.

## Limitações conhecidas

- Sem animações de esqueleto nos personagens (idle/caminhada por código).
- Export macOS/Android ainda não testados em hardware real (iMac 2011 e
  celular) — os presets e o workflow estão prontos para isso.
- FPS medido na VM de desenvolvimento (sem GPU, llvmpipe) não representa
  hardware real; RAM do processo ficou em ~45 MB no preset Baixo.
