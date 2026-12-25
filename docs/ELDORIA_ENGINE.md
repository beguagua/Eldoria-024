# Next Engine 2.0 — o que estudamos da Godot 3.5 e o que fizemos com isso

Este documento explica, em português simples, como o **Next Engine 2.0**
(a camada própria do jogo, em `include/eldoria/engine.h` e `src/engine.c`)
foi inspirado na arquitetura da **Godot 3.5.x**, o que foi adaptado com
ideias próprias e — muito importante — o que **não** foi copiado.

## Resumo em 4 linhas

- Baixamos o código-fonte oficial da Godot 3.5.3 só para **estudar**.
- Pegamos **ideias de arquitetura** (cenas feitas de nós, sinais, qualidade
  escalável para hardware antigo) e reimplementamos do nosso jeito, em C99
  pequeno e sem dependências, sobre a base atual do jogo (raylib 5.5).
- **Nenhum código da Godot foi copiado** para o Eldoria.
- **Não compilamos um fork da Godot.** O jogo não usa o executável nem as
  bibliotecas da Godot; o código-fonte dela não vai no pacote do jogo.

## O que foi baixado (referência de estudo)

- Origem: https://github.com/godotengine/godot (repositório oficial)
- Tag: **`3.5.3-stable`** (a tag oficial tem o sufixo `-stable`; não existe
  tag chamada só `3.5.3`)
- Commit: `6c814135b69d4e703956bacc2073b4b179ff5a00`
- Como: clone raso (`git clone --depth 1 --branch 3.5.3-stable`), guardado
  **fora** do repositório do jogo, numa pasta de trabalho separada.
- Tamanho medido: cerca de **305 MB** no disco (261 MB de código-fonte,
  sem contar a pasta `.git`), com **7.778 arquivos** de código-fonte.
- Conferimos que vieram as pastas `scene/`, `core/`, `drivers/gles2/`,
  `drivers/gles3/` e o arquivo `LICENSE.txt`. O arquivo `version.py` do
  download confirma: major 3, minor 5, patch 3, status "stable".

Para comparar: o Next Engine 2.0 inteiro tem 105 linhas de cabeçalho +
223 linhas de implementação. A Godot é uma engine completa, com editor;
o nosso é uma camada mínima para este jogo. São coisas de tamanhos
completamente diferentes — por isso só fazia sentido estudar as ideias.

## O que estudamos na Godot 3.5.3 (caminhos reais no código-fonte dela)

### 1. Cenas feitas de nós — `scene/main/node.h` e `scene/main/node.cpp`

Na Godot, quase tudo é um **nó** (`class Node : public Object`, em
`scene/main/node.h`). Cada nó guarda um ponteiro para o pai
(`Node *parent`), uma lista de filhos (`Vector<Node *> children`), um nome
e a árvore a que pertence. Você monta a cena ligando nós uns nos outros com
`add_child()` e busca filhos com `get_child()` / `get_child_count()`.
Os nós recebem avisos do sistema (`_notification`, por exemplo
`NOTIFICATION_PROCESS` a cada frame) e podem ligar/desligar o processamento
com `set_process()`. É uma árvore: o pai organiza, os filhos penduram nele.

### 2. A árvore da cena rodando — `scene/main/scene_tree.h`

A `SceneTree` é quem faz a árvore viver: ela tem a raiz (`Viewport *root`),
roda o passo de física (`iteration`) e o passo de desenho/lógica (`idle`),
e distribui esses avisos para os nós. Ou seja: existe um "relógio" central
e os nós reagem a ele, em vez de cada um ter seu próprio loop.

### 3. Objetos e sinais — `core/object.h` e `core/object.cpp`

(Na Godot 3.5 não existe pasta `core/object/`; o `Object` mora direto em
`core/object.h`.) Todo objeto pode ter **sinais**: eventos nomeados que ele
emite com `emit_signal()` e que outros objetos escutam ligando-se com
`connect(sinal, objeto_alvo, metodo)`. Por dentro, cada sinal guarda um
mapa de "slots" (quem escuta) — ver `struct Signal` e `signal_map` em
`core/object.h`. A ideia boa aqui: quem emite **não precisa conhecer** quem
escuta. Um botão avisa "fui apertado" e quem quiser reage. Isso desacopla o
código.

### 4. Recursos compartilhados — `core/resource.h`, `scene/resources/`

Texturas, materiais, malhas e o ambiente são **recursos**
(`class Resource : public Reference`, em `core/resource.h`), guardados em
`scene/resources/` (`texture.h`, `material.h`, `mesh.h`, `environment.h`,
`sky.h`, entre outros). Recurso é dado reutilizável e contável por
referência: vários nós podem usar a mesma textura sem duplicar memória.
Detalhe que aproveitamos como ideia: em `scene/resources/texture.h`, o
padrão de uma textura já inclui mipmaps + filtro
(`FLAGS_DEFAULT = FLAG_MIPMAPS | FLAG_REPEAT | FLAG_FILTER`) — textura
longe fica suave e barata de desenhar.

### 5. Ambiente: céu, neblina e ajuste de cor — `scene/resources/environment.h`

O `Environment` concentra o "clima visual" da cena: modo de fundo
(`BG_SKY`, `BG_COLOR`...), neblina com cor e distância
(`fog_enabled`, `fog_color`, `fog_depth_begin/end`), brilho/glow
(`glow_enabled`...), tonemap e ajuste de brilho/contraste/saturação
(`adjustment_brightness/contrast/saturation`). A lição: atmosfera é um
conjunto de parâmetros num lugar só, não espalhado pelo código de desenho.

### 6. Dois renderizadores: GLES2 e GLES3 — `drivers/gles2/` e `drivers/gles3/`

A Godot 3.5 tem dois caminhos de desenho completos e separados:

- `drivers/gles2/` — renderizador OpenGL ES 2.0 (arquivos
  `rasterizer_scene_gles2.cpp`, `rasterizer_storage_gles2.cpp`,
  `shader_gles2.cpp` e shaders em `drivers/gles2/shaders/`).
- `drivers/gles3/` — renderizador OpenGL ES 3.0, com mais efeitos: repare
  que só ele tem shaders como `ssao.glsl`, `screen_space_reflection.glsl`,
  `subsurf_scattering.glsl` e `exposure.glsl` em `drivers/gles3/shaders/`.

**Por que o GLES2 roda em hardware antigo (tipo um iMac 2011)?** Porque ele
pede o OpenGL mais básico. No código de macOS da Godot
(`platform/osx/os_osx.mm`), quando o driver escolhido é o GLES2, a janela
pede o perfil OpenGL **"Legacy"** (`NSOpenGLProfileVersionLegacy`, o OpenGL
2.1 antigo); para o GLES3, ela pede o perfil **3.2 Core**
(`NSOpenGLProfileVersion3_2Core`). Um iMac 2011 (macOS até High Sierra,
GPU antiga, pouca VRAM) aguenta o caminho Legacy/GLES2, mas pode não
aguentar — ou nem suportar — o caminho mais novo. É exatamente por isso
que a linha 3.5 da Godot (com GLES2) é uma referência viável para o nosso
mínimo de 256 MB de VRAM e 6 GB de RAM, e uma engine que exige Vulkan/Metal
(como a O3DE) não seria.

### 7. Qualidade como configuração — `rendering/quality/...`

A Godot trata qualidade como um monte de botões nomeados, lidos de
`ProjectSettings`: por exemplo `rendering/quality/filters/msaa`
(Desligado/2x/4x/8x/16x, definido em `scene/main/scene_tree.cpp`),
`rendering/quality/filters/use_fxaa`, `rendering/quality/depth/hdr`,
tamanho de atlas de sombras e de reflexões. A ideia: o mesmo jogo roda em
máquina fraca e forte só mudando parâmetros — resolução, antialiasing,
sombras e efeitos ligam/desligam por configuração, não por código novo.

## O que o Next Engine 2.0 adaptou (ideias próprias, código nosso)

Tudo abaixo está em `include/eldoria/engine.h` + `src/engine.c`, escrito
em C99, sem dependências, pensado para este jogo:

| Ideia estudada na Godot | Como ficou no Next Engine 2.0 |
|---|---|
| Árvore de nós (`scene/main/node.h`) | `EeNode` com pai, filhos em vetor fixo de até 16 (`EE_NODE_MAX_CHILDREN`), nome e flag `active`; funções `ee_node_init`, `ee_node_add_child` (rejeita nulo, ele mesmo, ciclo e pai cheio), `ee_node_find`, `ee_node_set_active_recursive`, `ee_node_count_active` |
| Sinais (`core/object.h`) | `EeSignal` com até 8 "slots" (`EE_SIGNAL_MAX_SLOTS`); `ee_signal_init`, `ee_signal_connect`, `ee_signal_emit` — quem emite não conhece quem escuta, igual à ideia, mas com ponteiros de função C e um argumento `int`, sem nomes de método nem Variant |
| Qualidade por configuração (`rendering/quality/...`) | Presets prontos `EeQualityPreset` (Baixo/Médio/Alto) e `EeQualityProfile` via `ee_quality_profile`: resolução (960×540 / 1280×720 / 1600×900), FPS alvo (30/60/60), quantidade de vegetação e partículas, distância de visão, MSAA (só no Alto, 4x), shader liberado ou não, vinheta ligada ou não |
| Pensar em VRAM de máquina antiga (caminho GLES2) | Preset Baixo desenhado para 256 MB de VRAM / 6 GB de RAM; `ee_estimate_vram_mb` estima o custo dos buffers + texturas para conferir o orçamento |
| Adaptar em vez de travar | **Qualidade dinâmica** (`EeDynamicQuality`, `ee_dynamic_quality_update`): se o FPS cai abaixo de 80% do alvo, a escala de detalhes desce em passos de 0,25 (mínimo 0,5); se sobra folga, ela volta devagar, com tempos de espera (cooldown) para não ficar oscilando |
| Medir para decidir | `EeFrameStats`: anel com os últimos 240 tempos de frame, FPS médio e pior frame (`ee_frame_stats_*`) — é o que alimenta a qualidade dinâmica |

Diferenças de propósito: a Godot é genérica (editor, scripts, física,
áudio, rede...). O Next Engine 2.0 só tem o que este jogo usa hoje, com
limites fixos e previsíveis (16 filhos por nó, 8 ouvintes por sinal) —
menos memória, zero alocação dinâmica nessas estruturas e comportamento
fácil de testar.

## O que NÃO foi copiado (conferido comparando)

- **Nenhum código-fonte da Godot foi copiado** para o Eldoria: nem funções,
  nem trechos, nem shaders, nem arquivos. Conferimos comparando as linhas
  significativas de `include/eldoria/engine.h` e `src/engine.c` com os
  arquivos centrais estudados (`scene/main/node.h`, `scene/main/node.cpp`,
  `scene/main/scene_tree.h`, `core/object.h`, `core/object.cpp`,
  `scene/resources/environment.h`): **zero linhas idênticas**. Além disso,
  a Godot é C++ com classes e templates; o Next Engine 2.0 é C99 com
  structs e funções `ee_*` — nem a linguagem é a mesma.
- Não usamos nomes internos, APIs nem formatos de arquivo da Godot. Os
  nomes `ee_node_*`, `ee_signal_*` e `ee_quality_*` são nossos.
- Não incluímos assets, ícones, fontes ou qualquer arquivo do download.
- **Não compilamos um fork da Godot**: nunca rodamos o sistema de build
  dela (SCons), nunca geramos executável da Godot e o jogo não linka com
  nada dela. O download ficou fora do repositório do jogo, só como
  referência de leitura, e **o código-fonte inteiro da Godot não vai no
  pacote do jogo** — no máximo este documento e o arquivo de licença.

## Licença: a Godot é MIT

A Godot é software livre sob a **licença MIT** (texto completo em
`docs/GODOT_LICENSE.txt`, copiado do `LICENSE.txt` do download). Em
resumo, a MIT permite usar, copiar, modificar e distribuir o software,
desde que o aviso de copyright e o texto da permissão acompanhem as
cópias; o software é fornecido "como está", sem garantia.

No nosso caso, como **não copiamos código**, a licença nem seria uma
obrigação — mas guardamos o aviso e damos o crédito mesmo assim, porque
as ideias de arquitetura vieram do estudo dela e é o certo a fazer. Se um
dia algum trecho de código da Godot for realmente aproveitado, o arquivo
`docs/GODOT_LICENSE.txt` já deixa o aviso no lugar, como a MIT pede.

Créditos: Godot Engine — Copyright (c) 2014-present Godot Engine
contributors; Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
Site: https://godotengine.org
