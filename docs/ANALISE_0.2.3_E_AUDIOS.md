# Eldoria — Análise da 0.2.3 (C/raylib) e inventário de áudios

> Pesquisa/QA para portar fielmente à versão Godot. Nenhum código do jogo Godot foi alterado nesta análise.
> Fontes: `src/main.c` (2.884 linhas), `src/combat.c`, `include/eldoria/*.h` (incl. `cutscene_dialogue.h`),
> `docs/HISTORIA.md`, `docs/RELEASE_NOTES_0.2.0/0.2.1/0.2.3.md` (+ 0.2.4 para separar o que é novo),
> medição de áudio com ffprobe/ffmpeg (`loudnorm` + `volumedetect`) em 2026-12-26.

## 0. Aviso de versão (importante)

O código em `repo/` **já não é a 0.2.3 pura**: `CMakeLists.txt` e `include/eldoria/config.h` dizem
`0.2.4`, o save é v7 (a 0.2.3 era v6, migrado automaticamente) e há acréscimos da 0.2.4 por cima
(presets de qualidade Baixo/Médio/Alto, opções novas, pausa de verdade no ESC, texturas/modelos novos,
céu/vegetação, modo QA `ELDORIA_QA=1`, Next Engine 2.0). O **gameplay** (movimento, combate, chefões,
crafting, XP, dimensões, NPCs, cutscenes, finais) é o da 0.2.3 — as novidades da 0.2.3 listadas nas
release notes (esquiva, combo de 3 golpes, chefão enfurecido, XP/nível, touch no iOS) estão todas no
código atual. Onde algo é acréscimo 0.2.4, está marcado **[0.2.4]** abaixo. Para o porte Godot, trate
este documento como "0.2.3 + polimento 0.2.4 já presente no C".

## 1. Teste de compilação e QA (2026-12-26, VM Linux x86_64 sem GPU)

### 1.1 Configure fresco do CMake — FALHOU (ambiente, não código)

```
$ cmake ../repo -DCMAKE_BUILD_TYPE=Release     # em ~/workspace/eldoria-work/build-qa023
CMake Error at external/raylib-5.5/src/external/glfw/src/CMakeLists.txt:186 (message):
  RandR headers not found; install libxrandr development package
-- Configuring incomplete, errors occurred!
```

Faltam os headers de desenvolvimento X11 (`libxrandr-dev`, `libxinerama-dev`, `libxcursor-dev`,
`libxi-dev`); só as bibliotecas runtime existem. `apt-get install` sem listas → "Unable to locate
package"; `apt-get update` não completou (sem rede p/ os repositórios, processo encerrado após ~4 min).
Logs: `~/workspace/eldoria-work/build-qa023/cmake-configure.log`.

### 1.2 O que foi validado mesmo assim

| Teste | Resultado |
|---|---|
| `gcc -std=c99 -Wall -Wextra -Wpedantic -Wshadow -c src/main.c` | **Compila** (exit 0), 1 warning: `-Wformat-truncation` em `DrawOpeningWrappedText` (main.c:644, `snprintf` de até 383 bytes em buffer de 256 — truncamento seguro, mas pode cortar palavra da legenda) |
| `tests/test_combat.c` + `src/combat.c` compilado e executado | **"Eldoria combat tests OK"** (esquiva/custo/i-frames, combo, enrage ≤45%, XP/nível) |
| QA automático `ELDORIA_QA=1` sob Xvfb (binário já existente em `eldoria-work/build/bin/eldoria`, compilado em 2026-12-25 22:51 UTC, **depois** do último `src/main.c` de 22:49 UTC — mesmo código-fonte atual) | **Rodou até o fim, exit 0**, 7 screenshots em `~/workspace/eldoria-work/qa-023/` |

Comando do QA: `ELDORIA_QA=1 ELDORIA_QA_DIR=.../qa-023 ELDORIA_QUALITY=low xvfb-run -a -s "-screen 0 1280x720x24" ./eldoria`
(log completo em `qa-023/qa-run.log`).

Resultado do QA (preset Baixo, janela 960×540, limite 30 FPS, renderização por software):

```
ELDORIA_QA_RESULT fps_medio=29.7 pior_frame_ms=89.6 qualidade=Baixo janela=960x540
```

Screenshots (960×540, todas distintas): `qa-01-menu.png`, `qa-02-opcoes.png`, `qa-03-gameplay.png`,
`qa-04-inventario.png`, `qa-05-crafting.png`, `qa-06-pausa.png`, `qa-07-terceira-pessoa.png`.

Observações visuais do QA:

- Menu, opções, gameplay 1ª pessoa, inventário, crafting, pausa e 3ª pessoa renderizam; HUD completo
  (vida/fôlego/nível/lâmina/armadura, quest, controles, XP/combo, pet, FPS).
- **Áudio não inicializou no Xvfb** (`WARNING: AUDIO: Failed to initialize playback device`) — o jogo
  segue sem som, sem crash (bom comportamento; áudio não pôde ser ouvido neste teste).
- `WARNING: modelo animado do protagonista indisponível; fallback visual ativo` — na 3ª pessoa aparece
  o personagem fallback de blocos, não o modelo animado. Modelos 0.2.4 carregaram (árvore/lanterna/
  cristal/cabana).
- HUD ocupa muito da tela em 960×540 (painéis de controles + quest + status simultâneos) e a fonte
  pixel não tem vários acentos (textos de menu/crafting escritos sem acento de propósito; onde há
  acento, o glifo sai trocado, ex. "Vale das Lanternas"). No Godot, usar fonte com pt-BR completo.
- O roteiro QA só visita o Vale; não testa dimensões, chefões, cutscenes nem final.

## 2. Gameplay da 0.2.3 — sistemas para portar

### 2.1 Estrutura geral

- Estados: splash (cartelas) → menu → jogando / inventário / crafting / pausa / opções / multiplayer /
  história (memórias) / final / créditos (`EldoriaGameState`, types.h).
- Menu (7 itens): INICIAR JORNADA, CONTINUAR, MULTIPLAYER ONLINE, OPCOES, HISTORIA DE ELDORIA,
  CONTROLES (só mostra mensagem), SAIR. Setas ou W/S + ENTER/ESPAÇO; toque seleciona e confirma.
- Simulação em passo fixo de 1/60 s (`ELDORIA_FIXED_STEP`), dt de frame clampado a 0,1 s.
- Mundo: seed fixa `0xA17E0F3D`, jogador limitado a x ∈ [-28, 28], z ∈ [-25, 31] em toda dimensão.
- Início: posição (0, chão+1, 0) no Vale, vida/fôlego 100/100, nível 1, inventário inicial
  **6 madeiras, 4 pedras, 2 bagas**, pet Raposa de Aurora, quest "As Lanternas do Vale".

### 2.2 Movimento e câmera

- WASD relativo ao olhar (W avança para onde a câmera olha), mouse olha (sensibilidade 0,00215 rad/px,
  delta clampado a ±90 px, pitch ∈ [-1,15, 1,15] rad ≈ ±66°). Cursor capturado só no estado jogando.
- Velocidade: andar **3,5 m/s**, correr (Shift) **5,6 m/s**; aceleração/desaceleração exponencial
  (resposta 16/s com input, 11/s sem) — movimento com inércia suave (novidade 0.2.1).
- Fôlego: correr drena **18/s**, parado/andando regenera **24/s** (mesmo andando); sem fôlego, não corre.
- **Não há pulo** (ESPAÇO só avança/pula cutscene e menus). Altura do jogador = chão da dimensão + 1,0
  (terreno analítico por seno/cosseno, sem física de gravidade).
- Colisão deslizante (0.2.1) só contra construções (fundação/parede/pilar/bancada), raio do jogador
  0,45; tenta eixo X e Z separados. Árvores, NPCs, inimigos, portais e lanterna **não** colidem.
- Câmera: 1ª pessoa padrão (olho = posição + 0,82, FOV 68°); **V** alterna 3ª pessoa (4,3 m atrás,
  +1,35 de altura, mira 1,6 à frente). Cutscene usa câmera orbital própria (raio 5,8→4,6, FOV 48°).

### 2.3 Combate, combo, esquiva

- Ataque: clique esquerdo ou **F**, sem custo de fôlego e **sem cooldown** (dá para clicar sem parar).
  Alcance 2,35 m (+0,4 contra chefão), precisa estar à frente (dot > 0,1). Acerta só o **primeiro**
  inimigo no alcance. Dano base = `13 + 7 × tier da arma` (tier 0/1/2 → 13/20/27).
- **Combo de 3 golpes** (0.2.3): multiplicadores **×1,00 / ×1,22 / ×1,48**, janela de **0,82 s** entre
  golpes; depois do 3º volta ao 1º. O combo avança mesmo errando o golpe ("O golpe encontra apenas o ar").
- **Esquiva** (0.2.3): **Q** ou Ctrl esquerdo (touch: botão ROLAR). Custa **28% do fôlego máximo**,
  dura **0,30 s** a **11 m/s** na direção do input de movimento (ou para frente, se parado),
  **invulnerabilidade de 0,38 s**. Não pode re-esquivar durante a esquiva; sem fôlego mostra
  "Fôlego insuficiente para esquivar."
- Dano recebido: inimigo comum `9 × ameaça da dimensão`, chefão `17 × ameaça`; Brasa ×1,18;
  chefão enfurecido ×1,35. Reduzido pela defesa da armadura (ver crafting). Cooldown de ataque do
  inimigo: comum 1,12 s, chefão 0,78 s (0,54 s enfurecido). Alcance do inimigo: 1,3 m (chefão 1,8 m).
- Inimigos perseguem se o jogador estiver a < 10 m; senão vagueiam devagar. Velocidades base:
  comum 1,22, Sentinela 1,7, Brasa 2,0, chefão 1,72 — tudo × ameaça da dimensão; chefão enfurecido
  ×1,38. Sem separação entre inimigos e sem limite de arena (podem sair do mapa atrás do jogador).
- **Morte do jogador**: não há tela de game over — acorda no Vale com **72% da vida** e fôlego cheio
  ("Maela o encontrou antes que a fenda o consumisse."; na Fornalha, mensagem da Placa Rubra).
  Chefão/inimigos da dimensão resetam ao reentrar (PopulateRealm recria tudo; chefão derrotado não volta).
- Recompensas: inimigo comum = **30 XP + 1 baga**; chefão = **220 XP** + itens (ver 2.5).

### 2.4 XP e nível (0.2.3)

- Limiar para subir do nível N: `100 + (N-1) × 60` XP (100, 160, 220, 280…), teto nível 99.
- Por nível: **+10 vida máxima, +7 fôlego máximo**, cura +20 de vida e +18 de fôlego (clampado).
- HUD mostra nível, XP atual (do nível) e combo. Sem árvore de talentos.

### 2.5 Dimensões, portais, chefões e fases

Quatro dimensões, sempre nesta ordem de progressão. Ameaça multiplica vida e dano dos inimigos.

| Dimensão | Chão base | Ameaça | Recursos (nós) | Inimigos comuns | Chefão (vida efetiva*) |
|---|---|---|---|---|---|
| Vale das Lanternas | terreno senoidal | 1,00 | grade 9×9: cristal/madeira/pedra por hash, 1–3 un. | 2 Riscante (58/54), 1 Esporo (48) | — |
| Grutas de Basalto | ≈ -2,1 | 1,28 | 32 nós: 1/3 Ferro Vivo, 2/3 pedra, 2 un. | 2 Escavador (92/82), 1 Esporo (60) | **Escavador de Cinzas (Eren)**: 280 × 1,50 = **420** |
| Fenda de Cobalto | ≈ +1,4 | 1,62 | 34 nós de Cobalto Astral, 1–2 un. | 3 Sentinela (105/105/92) | **Vigia de Cobalto**: 350 × 1,84 = **644** |
| Fornalha Rubra | ≈ -0,4 | 2,05 | 28 nós de Núcleo Rubro, 1 un. | 3 Brasa (132/132/118) | **Arconte da Fornalha (Asha)**: 430 × 2,27 = **976** |

\* Vida do chefão = base × (ameaça + 0,22). Vidas dos comuns na tabela são a base, também × ameaça.

- **Chefão enfurecido** (0.2.3): vida ≤ **45%** → velocidade ×1,38, dano ×1,35, cooldown 0,54 s,
  mensagem "O chefe enfurecido golpeia sem pausa!". Sem fases de padrões novos (só números).
- Portais (interagir com E a < 3,1 m): Vale→Grutas em (-14, 20) sempre; Vale→Cobalto em (14, 20) só
  após vencer o Escavador; Vale→Fornalha em (-4, 29) só após vencer o Vigia; cada dimensão tem portal
  de volta ao Vale em (0, -20). Entrar em Cobalto/Fornalha exige **Chave de Portal no inventário
  (não é consumida)**; Grutas não exige chave. Chegada sempre em (0, -16) da dimensão destino.
- Recompensa de chefão: Escavador → +8 Ferro Vivo e quest do Cobalto; Vigia → +8 Cobalto Astral e
  quest da Fornalha; Arconte → +3 Núcleo Rubro, quest completa e **final** (ver 2.10).
- Quest principal linear (5 estágios): "As Lanternas do Vale" (coletar **3 cristais de Aurora** e
  interagir com a lanterna antiga em (0,7)) → "Ecos Sob a Pedra" → "A Chave de Cobalto" →
  "Coração da Fornalha" → "Ecos das Três Fendas" (completa). HUD mostra título/descrição/progresso.
- Bancada de crafting em (3,1) no Vale (E abre); lanterna em (0,7). Construção com **B** só no Vale:
  parede 1,6×1,5×0,35 a 2,2 m à frente, custa **2 madeiras + 1 pedra** (tipos fundação/pilar existem
  no enum/colisão, mas não são construíveis).

### 2.6 Inventário e crafting

- Itens (9 tipos): Madeira, Pedra, Cristal de Aurora, Baga, Ferro Vivo, Cobalto Astral, Núcleo Rubro,
  Poção de Aurora, Chave de Portal. Pilhas por tipo, máx. 32 pilhas, sem limite por pilha.
  Coleta com **E** a < 3,1 m (prioridade: recurso → construção/portal → NPC).
- Tela de inventário (**TAB**): lista Madeira/Pedra/Cristal/Ferro/Cobalto/Núcleo/Poções —
  **não mostra Baga nem Chave de Portal** (bug/lacuna a corrigir no porte).
- **Poção não pode ser usada** (nenhuma tecla consome; só é fabricada e contada). Baga só serve de ingrediente.
- Crafting (**C** ou bancada; teclas **1–8**; também abre longe da bancada):

| # | Receita | Custo | Efeito |
|---|---|---|---|
| 1 | Poção de Aurora | 2 madeiras + 1 baga | +1 poção (inutilizável) |
| 2 | Espada de Aurora | 3 cristais + 2 Ferros Vivos | arma tier 1 (dano base 20) |
| 3 | Chave de Portal | 3 Ferros Vivos + 2 cristais | +1 chave (não consumida no uso) |
| 4 | Lâmina Rubra | 4 Cobaltos Astrais + 1 Núcleo Rubro | arma tier 2 (dano base 27) |
| 5 | Couraça de Aurora | 4 cristais + 2 madeiras | armadura tier 1, defesa **14%** |
| 6 | Armadura de Ferro Vivo | 5 Ferros Vivos + 2 pedras | armadura tier 2, defesa **28%** |
| 7 | Égide de Cobalto | 6 Cobaltos Astrais + 3 Ferros Vivos | armadura tier 3, defesa **42%** |
| 8 | Placa da Fornalha Rubra | 6 Núcleos Rubros + 3 Cobaltos Astrais | armadura tier 4, defesa **58%** |

- Pegadinhas fiéis ao código: fabricar tier menor **rebaixa** arma/armadura equipada (sem aviso);
  dá para repetir receitas e gastar recurso à toa; Lâmina Rubra/Placa Rubra só são alcançáveis com
  Núcleo Rubro, que só existe na Fornalha (a última dimensão) — na prática, pós-jogo/Modo Prime.

### 2.7 NPCs, diálogos e cutscenes de voz

- Só há NPCs no Vale: **Maela** (guardiã das lanternas, 2.5,5), **Bruma** (cartógrafa, -2.8,5.8),
  **Orin** (artífice, 5.2,6.8), **Tessa** (guardiã das sementes, -5.5,8.2). Andam em círculo lento
  (raio 0,8 m) ao redor do ponto inicial; nome flutua sobre a cabeça. Sem retrato, sem escolhas.
- Interagir (E) dispara **uma cutscene de voz por NPC/estágio** (câmera orbital, letterbox, título da
  cena, legenda com nome + fala sincronizada por tempo, ENTER/ESPAÇO/ESC pula). Depois de vista, o
  NPC só mostra uma frase curta na caixa de mensagem. `dialogueStage` incrementa mas não é usado;
  `reputation` nunca muda. Missões secundárias **não têm rastreio nem recompensa** — são só as cenas.
- As 19 cenas de voz (`include/eldoria/cutscene_dialogue.h`: arquivo, título, duração e legendas
  com tempos) e **onde cada uma dispara no código atual**:

| Cena | Título | Gatilho no C |
|---|---|---|
| 01 | Prólogo — A noite que esqueceu as estrelas | Ao iniciar jornada nova (arquivo `eldoria_opening_scene.wav`, cópia da cena 01; legendas próprias, com tempos diferentes dos do header) |
| 02 | Vale — O viveiro (Maela/Tessa) | Falar com Maela no estágio Lanternas |
| 03 | Missão — Uma ferramenta, dois irmãos (Orin) | Falar com Orin no estágio Lanternas |
| 04 | Basalto — O núcleo e os abrigos (Eren) | Entrar nas Grutas |
| 05 | Basalto — A gravação | Vencer o Escavador de Cinzas |
| 06 | Cobalto — Os cristais e as pontes (Sera) | Entrar na Fenda de Cobalto |
| 07 | Missão — O medalhão de Maela | Falar com Maela no estágio Grutas |
| 08 | Cobalto — A estação (Vigia) | Primeiro ataque a < 5 m do Vigia (consome o ataque) |
| 09 | Fornalha — O núcleo (Asha) | Entrar na Fornalha Rubra |
| 10 | Final — A Fonte Compartilhada | **Nunca dispara** |
| 11 | Final — A Grande Lanterna | **Nunca dispara** |
| 12 | Final — O Silêncio das Fendas | **Nunca dispara** |
| 13 | Missão — Sementes que lembram (Tessa) | Falar com Tessa (qualquer estágio) |
| 14 | Missão — Uma ferramenta, dois irmãos (retorno) | Falar com Orin nos estágios Grutas/Cobalto |
| 15 | Missão — O mapa de Bruma | Falar com Bruma antes do estágio Cobalto |
| 16 | Missão — A última gravação | Reentrar nas Grutas após vencer o Escavador e ver a cena 05 |
| 17 | Missão — O medalhão de Maela (retorno) | Falar com Maela no estágio Cobalto ou depois |
| 18 | Missão — Calor para todos | Falar com Orin no estágio Fornalha ou depois |
| 19 | Missão — Nomes nos cristais | Falar com Bruma no estágio Cobalto ou depois |

- Cada cena toca **uma vez por partida** (`gCutscenePlayed[20]`), mas isso **não vai no save**:
  carregar o jogo (CONTINUAR) reseta as flags e as cenas podem repetir. Durante a cutscene o jogador
  não se move nem ataca; inimigos também param (update do mundo congelado), mas a música continua.
- Pets/companheiros: **P** troca entre Raposa de Aurora, Coruja de Musgo, Salamandra Brasa e Lebre de
  Cobalto. Seguem o jogador a 1,35 m (velocidade 3,8; 7,0 se longe), sem habilidade mecânica.

### 2.8 Cartelas de abertura e tela de história

- Splash de **10,2 s** (pula com ENTER/ESPAÇO/clique/toque): 3 cartelas de 2 s cada, texto exato e
  nesta ordem — `publicada pela Ghosted Studios.` / `feito pela Raycast Corp.` /
  `feito na Next Engine, feito pela Softman Software.` — depois 4,2 s de "RAYCAST CORP APRESENTA".
  Sem música nem voz nas cartelas. (HISTORIA.md pede imagem do Vale sob chuva de cinza antes do menu;
  o C mostra só o logo desenhado.)
- HISTORIA DE ELDORIA no menu: 8 páginas de texto (Prólogo, Cap. I–IV, Finais A/B/C), setas/A/D/
  ESPAÇO/toque para navegar. É onde os três finais estão descritos — não são jogáveis (ver 2.10).

### 2.9 Controles (desktop e touch)

Desktop: WASD mover · mouse olhar · clique/F atacar · E interagir · **Q ou Ctrl esquivar** ·
Shift correr · B construir · C crafting (1–8 receita) · TAB inventário · P pet · V câmera 1ª/3ª ·
F5 salvar · ESC/Pause pausa **[0.2.4: pausa de verdade; na 0.2.3 ESC nas opções/história fechava o jogo]**
· F11 tela cheia **[0.2.4]**. Na pausa: ESC/ENTER continua, F5 salva, M menu (salva antes),
Q sai (salva antes). **Sem suporte a controle/gamepad.**

Touch (Android/iOS; no desktop só aparece se houver toque): joystick virtual à esquerda (centro
96, h-112; raio útil 72 px), arrastar metade direita superior para olhar, botões ATQ (108×108),
E/USAR, B/BUILD, D/ROLAR (esquiva), TAB, C/CRAFT, P/PET, RUN (correr segurado) — todos 68×68.
Menus/opções/história/multiplayer respondem a toque simples. Não há botão touch de pausa, salvar,
câmera (V) nem de receitas 1–8 (crafting touch abre a tela, mas não fabrica).

Multiplayer: menu próprio, TCP direto host/cliente (IP + porta, padrão 127.0.0.1:27815; H/ENTER
hospeda, J conecta). Só sincroniza posição/yaw/vida do outro jogador ("JOGADOR" na cena); sem
combate/inventário/quest compartilhados.

### 2.10 Finais e Modo Prime — o que existe de fato

- HISTORIA.md e a tela de memórias descrevem **três finais** (A Fonte Compartilhada, B Grande
  Lanterna, C Silêncio das Fendas) com condições por escolhas. **No código não há escolha de final**:
  vencer a Arconte sempre cai no mesmo desfecho genérico, e as vozes dos finais (cenas 10–12) nunca tocam.
- Sequência real do final: `sfx_victory` + tema final por **16 s** ("ELDORIA FOI RESTAURADA", cena de
  celebração) → narração `eldoria_ending_voice.wav` com 6 legendas em blocos de tempo, **cortada aos
  36 s** (o arquivo tem 80,88 s — mais da metade nunca é ouvida; ENTER/ESPAÇO pula) → créditos com o
  tema final → após 8 s (ou ENTER após 3 s) desbloqueia o **Modo Prime** e volta ao jogo.
- Modo Prime: vida/fôlego máximos 999999 (sempre cheios), dano 999999, +999999 de todos os itens,
  salvo imediatamente. É o "pós-jogo" — mundo continua explorável, chefões derrotados não voltam.

### 2.11 Save e configurações

- Save binário único `eldoria_save.dat` (magic `0x454C444F`, dump do struct inteiro; v7 atual,
  migra v6 da 0.2.3 e v5 antiga). Salva com F5, ao sair pela pausa e **automaticamente ao fechar o
  jogo**. No iOS vai para Documents; no desktop, pasta do executável/CWD. Sem slots, sem checksum,
  sem validação de conteúdo (save corrompido/adulterado é aceito se magic e tamanho baterem).
- O que **não** persiste: cenas já vistas, combo/esquiva, câmera 1ª/3ª, posição dos inimigos/recursos
  coletados da dimensão atual (reentrar repovoa), estado do multiplayer.
- Configurações em `eldoria_settings.cfg` (texto): shader, qualidade/preset **[0.2.4]**, limite de
  FPS, mostrar FPS, tela cheia, caminho de shader importado. Opções no jogo: teclas 1–6
  (qualidade, FPS 30/60/120, mostrar FPS, tela cheia, shader realista, importar shader .fs/.glsl).
  **Não há opção de volume/mudo** na versão C.

## 3. Inventário de áudios

Medição: ffprobe (duração/formato) + ffmpeg `loudnorm` (LUFS integrado e true peak) +
`volumedetect` (média). LUFS de SFX muito curtos (<0,3 s) não é confiável — marcado "—".
Totais: `assets/audio/` = **45,0 MB** (36 arquivos); `godot/assets/audio/` = **17,5 MB**
(temas/SFX idênticos ao legado, vozes convertidas p/ OGG, +2 SFX de pipoca; sem o `.wav` duplicado).

### 3.1 Músicas e vozes longas (`assets/audio/`)

| Arquivo | Duração | Tamanho | Formato | LUFS | True peak dB | Média dB | Onde entra |
|---|---|---|---|---|---|---|---|
| `eldoria_exploration_theme.mp3` | 1:36,13 | 2,21 MB | mp3 44kHz/2ch | -11,97 | +0,82 | -14,3 | Tema do Vale das Lanternas (loop) |
| `eldoria_basalt_theme.mp3` | 58,00s | 1,33 MB | mp3 44kHz/2ch | -15,54 | -0,47 | -17,7 | Tema das Grutas de Basalto (loop) |
| `eldoria_cobalt_theme.mp3` | 58,00s | 1,33 MB | mp3 44kHz/2ch | -12,96 | -0,28 | -14,8 | Tema da Fenda de Cobalto (loop) |
| `eldoria_furnace_theme.mp3` | 57,37s | 1,31 MB | mp3 44kHz/2ch | -10,17 | -0,07 | -12,6 | Tema da Fornalha Rubra (loop) |
| `eldoria_ending_theme.mp3` | 1:57,39 | 2,69 MB | mp3 44kHz/2ch | -10,94 | +0,06 | -14,3 | **Menu/história/opções/multiplayer** e final/créditos (loop) |
| `eldoria_ending_theme.wav` | 1:57,39 | 2,69 MB | **mp3 disfarçado** | -10,94 | +0,06 | -14,3 | **Duplicado byte a byte do .mp3; não é usado** |
| `eldoria_realm_suite.mp3` | 2:53,37 | 3,98 MB | mp3 44kHz/2ch | -12,14 | +0,14 | -14,3 | **Não usado no C** (ver abaixo) |
| `eldoria_opening_scene.wav` | 32,62s | 1,49 MB | pcm 24kHz/1ch | -17,85 | +0,23 | -18,6 | Voz do prólogo ao iniciar jornada |
| `eldoria_ending_voice.wav` | 1:20,88 | 3,70 MB | pcm 24kHz/1ch | -13,86 | **+1,91** | -15,0 | Narração do final (cortada aos 36 s no C) |

- **`eldoria_realm_suite.mp3` é a concatenação dos 3 temas de dimensão** (confirmado por correlação
  0,998–1,000): 0:00–0:58 basalto + 0:58–1:56 cobalto + 1:56–2:53 fornalha. Não tem o tema do Vale.
  No C ninguém toca esse arquivo; no Godot ele é a música do menu principal
  (`godot/scripts/main_menu.gd`) — ou seja, o menu Godot cicla basalto→cobalto→fornalha.
- Não existe tema de menu próprio no legado: o menu reutiliza o **tema do final** em volume 0,40
  (temas de dimensão em 0,31). Splash/cartelas: silêncio. Pausa: a música **para** e recomeça ao voltar.
  Inventário/crafting mantêm o tema da dimensão. Cutscene: música continua sob a voz, **sem ducking**.

### 3.2 Efeitos sonoros (`assets/audio/sfx_*.wav`, todos pcm 44,1 kHz mono, volume cheio no C)

| Arquivo | Duração | Tamanho | LUFS | True peak dB | Média dB | Onde entra |
|---|---|---|---|---|---|---|
| `sfx_attack.wav` | 0,16s | 14 KB | — | -10,09 | -16,0 | Todo golpe (mesmo errando) |
| `sfx_hit.wav` | 0,20s | 17 KB | — | -7,27 | -14,2 | **Só quando o inimigo morre** (não no acerto) |
| `sfx_hurt.wav` | 0,24s | 21 KB | — | -10,36 | -17,0 | Jogador recebe dano |
| `sfx_pickup.wav` | 0,28s | 24 KB | — | -10,59 | -18,3 | Coletar recurso |
| `sfx_craft.wav` | 0,42s | 36 KB | -18,95 | -10,36 | -18,5 | Receita fabricada com sucesso |
| `sfx_portal.wav` | 0,80s | 69 KB | -20,86 | -13,71 | -20,8 | Usar portal (toca mesmo se a entrada for negada) |
| `sfx_victory.wav` | 1,10s | 95 KB | -19,41 | -10,97 | -19,0 | Início do final (não toca ao vencer chefão comum) |

### 3.3 Cenas de voz (`assets/audio/voice_scenes/`, pcm 24 kHz mono)

| Arquivo | Duração | Tamanho | LUFS | True peak dB | Média dB | Onde entra na história |
|---|---|---|---|---|---|---|
| `eldoria_scene_01_prologue.wav` | 32,62s | 1,49 MB | -17,85 | +0,23 | -18,6 | Prólogo (Maela/Bruma/protagonista) — **duplicado** de `eldoria_opening_scene.wav` |
| `eldoria_scene_02_vale_viveiro.wav` | 35,72s | 1,64 MB | -18,42 | +0,07 | -18,6 | Vale: Maela/Tessa, viveiro e cristais devolvidos |
| `eldoria_scene_03_orin_ferramenta.wav` | 25,92s | 1,19 MB | **-20,40** | -0,26 | -20,7 | Missão do Orin (ferramenta, dois irmãos) — a mais baixa |
| `eldoria_scene_04_basalto_eren.wav` | 41,72s | 1,91 MB | -18,51 | +0,07 | -18,8 | Basalto: encontro com Eren/Escavador |
| `eldoria_scene_05_basalto_gravacao.wav` | 30,72s | 1,41 MB | -18,50 | -0,36 | -18,7 | Basalto: gravação após vencer o Escavador |
| `eldoria_scene_06_cobalto_sera.wav` | 31,62s | 1,45 MB | -18,33 | +0,15 | -18,4 | Cobalto: Sera, cristais com nomes e pontes |
| `eldoria_scene_07_maela_medalhao.wav` | 26,32s | 1,20 MB | -18,57 | +0,12 | -19,0 | Medalhao: Maela e a irmã (1ª parte) |
| `eldoria_scene_08_cobalto_vigia.wav` | 30,12s | 1,38 MB | -17,99 | +0,07 | -18,2 | Cobalto: Vigia e a estação das pontes |
| `eldoria_scene_09_fornalha_asha.wav` | 39,72s | 1,82 MB | -19,30 | -1,41 | -19,6 | Fornalha: Asha/Arconte e o núcleo |
| `eldoria_scene_10_final_fonte_compartilhada.wav` | 22,72s | 1,04 MB | -18,99 | -0,09 | -19,3 | Final A — Fonte Compartilhada (**sem gatilho no C**) |
| `eldoria_scene_11_final_grande_lanterna.wav` | 21,72s | 0,99 MB | -19,70 | -0,68 | -20,5 | Final B — Grande Lanterna (**sem gatilho no C**) |
| `eldoria_scene_12_final_silencio_fendas.wav` | 26,22s | 1,20 MB | -19,37 | -0,19 | -20,4 | Final C — Silêncio das Fendas (**sem gatilho no C**) |
| `eldoria_scene_13_missao_sementes.wav` | 22,82s | 1,04 MB | -19,05 | +0,06 | -19,9 | Missão sementes que lembram (Tessa/Sera) |
| `eldoria_scene_14_missao_chave.wav` | 11,62s | 0,53 MB | -19,06 | -0,15 | -20,2 | Missão chave do Orin (retorno dos dois irmãos) |
| `eldoria_scene_15_missao_mapa.wav` | 13,52s | 0,62 MB | -18,98 | -0,90 | -19,7 | Missão mapa de Bruma |
| `eldoria_scene_16_missao_gravacao.wav` | 12,32s | 0,56 MB | -19,40 | +0,10 | -20,1 | Missão última gravação (memorial das Grutas) |
| `eldoria_scene_17_missao_medalhao.wav` | 15,32s | 0,70 MB | -19,41 | -0,49 | -20,9 | Missão medalhao (retorno, Maela e a irmã) |
| `eldoria_scene_18_missao_calor.wav` | 17,32s | 0,79 MB | -18,02 | -1,03 | -19,2 | Missão calor para todos (Orin/Tessa) |
| `eldoria_scene_19_missao_nomes.wav` | 20,92s | 0,96 MB | -17,63 | -0,08 | -18,0 | Missão nomes nos cristais (Sera/Bruma) — a mais alta |

As durações batem exatamente com `gEldoriaSceneDurations` do header. As legendas do prólogo no
`main.c` (DrawOpeningSubtitles) têm tempos diferentes dos cues do header (ex.: 2ª fala até 11,12 s
no main.c contra 8,83 s no header) — no porte, usar os cues do header para as 19 cenas, inclusive a 01.

### 3.4 Áudios no Godot (`godot/assets/audio/`, estado em 2026-12-26)

- Temas (6 mp3, incl. `realm_suite`) e SFX legados (7 wav): **cópias idênticas** ao `assets/audio/`.
- Vozes: 19 cenas + abertura + voz do final convertidas para **OGG Vorbis 24 kHz mono, ~44–51 kbps**
  (total ~3,2 MB contra ~26 MB em wav). Durações idênticas; LUFS praticamente iguais (diferença
  ≤0,3 dB). `eldoria_opening_scene.ogg` e `voice_scenes/eldoria_scene_01_prologue.ogg` têm o mesmo
  tamanho/duração mas **não são idênticos** (re-encodados separadamente) — continuam sendo a mesma fala.
- Exclusivos do Godot (easter egg da pipoca): `sfx_pipoca.wav` (1,70 s, 0,14 MB, -27,59 LUFS,
  média -26,2 dB, pico -0,7 dB) e `sfx_pipoca_comer.wav` (0,75 s, 65 KB, -19,95 LUFS, média -22,9 dB).
- Não há no Godot: `eldoria_ending_theme.wav` (o duplicado disfarçado) — correto não portar.
- Observação: a pasta `godot/assets/audio/` estava sendo populada durante esta análise (de manhã só
  tinha 5 arquivos); conferir de novo antes de fechar o porte.

### 3.5 Duplicados, faltantes e problemas de volume

**Duplicados / desperdício**

1. `eldoria_ending_theme.wav` = `eldoria_ending_theme.mp3` byte a byte (2,69 MB, extensão errada).
   Apagar do legado; não portar.
2. `eldoria_opening_scene.wav` = `voice_scenes/eldoria_scene_01_prologue.wav` byte a byte (1,49 MB).
   No Godot manter um só e apontar prólogo e cena 01 para ele.
3. `eldoria_realm_suite.mp3` (3,98 MB) = basalto+cobalto+fornalha concatenados. Se o menu Godot quer
   essa suíte, ela está certa; mas são 3,98 MB duplicando temas que já existem separados.

**Problemas de volume (medidos)**

- **Temas desnivelados entre si**: fornalha -10,17 LUFS contra basalto -15,54 LUFS = **5,4 dB de
  diferença** com o mesmo ganho no código (0,31). Trocar de dimensão muda o volume percebido de forma
  brusca (basalto bem mais baixo; fornalha bem mais alta). Vale -11,97 e cobalto -12,96 no meio.
- **Menu mais alto que o jogo**: tema do final (-10,94 LUFS) em ganho 0,40 no menu contra temas em
  0,31 no gameplay.
- **Vozes baixas em relação à música e sem ducking**: cenas entre -17,63 e -20,40 LUFS (variação de
  2,8 dB entre cenas; cena 03 do Orin é a mais baixa, cena 19 a mais alta). Com a música da dimensão
  tocando junto, a fala compete com o tema — no Godot, baixar a música durante cutscene (ducking)
  e/ou normalizar as vozes para um alvo único (ex.: -16 LUFS).
- **Narração do final destoante e clipando**: `eldoria_ending_voice` a -13,86 LUFS (4–6 dB acima das
  cenas) com true peak **+1,91 dB** (OGG do Godot: +2,90 dB) — distorção/clipping provável. E no C
  ela é cortada aos 36 s de 80,88 s.
- **True peaks acima de 0 dB** em várias vozes (01, 02, 04, 06, 07, 08, 13, 16, abertura) e nos temas
  de exploração (+0,82), final (+0,06) e suíte (+0,14): risco de clipping em conversores fracos.
  Recomenda-se teto de -1 dBTP ao normalizar.
- **SFX com picos baixos mas média alta**: picos entre -7,3 e -13,7 dB; `sfx_portal` é o mais baixo
  (-20,86 LUFS, média -20,8 dB) — o portal soa fraco perto do resto. `sfx_hit` é o mais "quente"
  (média -14,2 dB). Nenhum SFX tem variação de pitch/volume no C (mesmo som exato a cada golpe).
- **Pipoca**: `sfx_pipoca.wav` média -26,2 dB com pico -0,7 dB (crista enorme): soa baixo até o
  estouro; `sfx_pipoca_comer.wav` média -22,9 dB. Normalizar ou subir ganho no player.

**Áudios que faltam (não existem em nenhuma pasta)**

- Interface: clique/hover de menu, confirmar/voltar, abrir/fechar inventário e crafting.
- Jogador: esquiva/rolamento, passos, subir de nível, quest concluída, construir parede,
  reacender a lanterna, beber poção, morte/respawn, trocar de pet.
- Combate: acerto sem matar (hoje `sfx_hit` só na morte), morte de inimigo distinta, rugido/entrada
  de chefão, chefão enfurecido, vitória sobre chefão (hoje silêncio + cutscene).
- Ambiente por dimensão (vento do Vale, goteira das Grutas, vento das ilhas de Cobalto, fogo da
  Fornalha) e tema de combate/chefão separado.
- Cartelas de abertura (sting do logo), aplausos da celebração final (o comentário do código fala em
  "música e aplausos", mas só há música), sting de escolha de final.
- Vozes: não há falas curtas de NPC fora das 19 cenas (depois da cena, NPC fica mudo), nem voz para
  Sera/Eren/Asha fora das cenas de chefão.

## 4. Checklist de porte fiel (resumo para a versão Godot)

1. Movimento 3,5/5,6 m/s com inércia, fôlego -18/+24 por s, sem pulo, limites x[-28,28] z[-25,31].
2. Câmera FOV 68°, V alterna 1ª/3ª pessoa; cutscene orbital FOV 48° com letterbox e legenda.
3. Combate: dano 13+7×tier, combo ×1/×1,22/×1,48 janela 0,82 s, esquiva Q/Ctrl custa 28% do fôlego,
   0,30 s a 11 m/s, i-frames 0,38 s; chefão enfurecido a ≤45% (vel ×1,38, dano ×1,35, cd 0,54 s).
4. XP: limiar 100+(N-1)×60; +10 vida/+7 fôlego máximos por nível; comum 30 XP, chefão 220 XP.
5. Dimensões na ordem Vale→Basalto→Cobalto→Fornalha, ameaças 1,00/1,28/1,62/2,05, chefões
   420/644/976 de vida, portais nas posições da seção 2.5, chave não consumida.
6. Crafting 1–8 exatamente como a tabela 2.6 (decidir se corrige: poção usável, baga/chave no
   inventário, não rebaixar tier ao refabricar).
7. NPCs Maela/Bruma/Orin/Tessa no Vale + 19 cenas de voz com os gatilhos da tabela 2.7 —
   **ligar as cenas 10–12 a uma escolha de final de verdade** (no C elas nunca tocam) e persistir
   "cenas vistas" no save.
8. Cartelas exatas na ordem, splash 10,2 s pulável; tela de memórias com 8 páginas.
9. Final: vitória + tema 16 s → narração (não cortar aos 36 s) → créditos → Modo Prime.
10. Áudio: temas por dimensão em loop, menu com tema do final (ou suíte, decidindo de propósito),
    ducking nas cutscenes, normalizar vozes/temas (corrigir os 5,4 dB entre temas e o clipping da
    voz do final), não portar os duplicados da seção 3.5.
11. Controles desktop e touch como a seção 2.9 (corrigir: crafting touch sem receitas, sem botão
    de pausa/salvar/câmera no touch; considerar gamepad).
12. Save único com migração do formato antigo se quiser compatibilidade; no mínimo, não repetir
    cutscenes já vistas após carregar.

*Conteúdo limpo/familiar, sem gore, conforme a direção do projeto. Créditos públicos: publicado pela Ghosted Studios, feito pela Raycast Corp., feito na Next Engine pela Softman Software, como nas cartelas originais.*
