# Direção de arte do Eldoria — voxel quadradinho, menos infantil

Pedido que originou esta direção: o jogo estava com cara "muito infantil"
(chão verde liso, cones e esferas pastel). A nova direção é **gráfico
quadradinho (voxel/blocky) de aventura**: blocos visíveis em tudo, textura
pixel-art pintada à mão, cores quentes e saturadas, luz contrastada e
sombras coloridas.

Regra da casa: **só o estilo** dos jogos de referência foi estudado.
Nenhum asset, personagem, nome ou marca deles entra no Eldoria — toda a
arte abaixo é original, gerada pelos nossos scripts.

---

## 1. Estudo (resumo das referências)

### Hytale — voxel estilizado moderno + pixel-art retrô

- Fontes: https://hytale-docs.com/docs/modding/art-assets/textures e
  https://www.hytalecreators.net/help/how-to/how-to-make-models-for-hytale
- O estilo é descrito como *"modern stylized voxel with retro pixel-art
  textures"*.
- **Luz, sombra e AO são pintados na própria textura** (highlight em cima,
  sombra embaixo, escurecimento nas bordas/cantos) — sem PBR, sem normal
  map. É a textura que dá volume ao cubo.
- **Cores quentes e saturadas; sombras coloridas (roxo/azul), nunca preto
  ou branco puros.**
- Resolução: **32px por bloco e props, 64px para personagens**.
- Modelos feitos **só de cubos e quads**, proporções **chunky**
  (larguinhos, cabeças/membros grossos).
- Pós seletivo: bloom, fog e SSAO com moderação, para dar profundidade
  sem lavar a pixel-art.

### Minecraft Legends — cel-shading sobre voxel

- Fonte: https://bleacherreport.com/articles/10072284-minecraft-legends-review-gameplay-impressions-videos-and-speedrunning-tips?ref=upstract.com
- **Cel-shading (toon) sobre formas voxel**, com contornos marcados.
- **Cores vibrantes por bioma**, iluminação dinâmica e **sombras fortes**
  que ancoram os blocos no chão.

### O que isso vira no Eldoria

| Ideia estudada | Como aplicamos |
|---|---|
| Luz/sombra/AO pintados na textura | `tools/textures/make_voxel_textures.py` pinta highlight, sombra roxo-azulada e AO de borda em cada textura 32px |
| 32px/bloco, 64px/personagem | Blocos/props em 32px agora; personagens seguem `.glb` colorido (64px é o próximo passo) |
| Só cubos/quads, chunky | Terreno, caminho, árvores, montanhas, nuvens, pedras e vegetação em cubos; personagens +16% de largura |
| Sombras coloridas, sem preto/branco puros | `shadow_color` violeta, ambiente violeta, neve/nuvens em creme, contorno violeta escuro |
| Cel-shading + contorno | `DIFFUSE_TOON`/`SPECULAR_TOON` nos materiais do mundo e dos personagens; contorno via `next_pass` com `params_grow` nos personagens |
| Bloom/fog/SSAO seletivos | Glow com bloom baixo (só emissivos), fog lavanda, SSAO só no Médio/Alto |
| Sombras fortes dinâmicas | Sol quente mais forte/contrastado, sombras 4 splits no Médio/Alto (Baixo sem sombra, como antes) |

---

## 2. Paleta Eldoria (hex)

Quente e saturada; sombra sempre roxo-azulada.

| Uso | Cor |
|---|---|
| Grama (luz / base / sombra / AO) | `#8EC656` / `#4C983C` / `#346E42` / `#2C5C46` |
| Terra (luz / base / sombra) | `#C48A54` / `#9A663E` / `#60423E` |
| Caminho (luz / base) | `#E2B274` / `#C49058` |
| Pedra (luz / base / sombra / AO) | `#B2B6C4` / `#848CA0` / `#4C5276` / `#3C4268` |
| Madeira/tábuas (luz / base / sombra) | `#D6A466` / `#B6824E` / `#8A6042` |
| Folhas (luz / base / sombra) | `#80C05A` / `#429244` / `#2A6648` |
| Telha (luz / base / sombra) | `#E88054` / `#C45C3E` / `#803E42` |
| Areia / água | `#E8C684` / `#40A0D6` (luz `#96E0EE`) |
| Sol / horizonte do céu | `#FFCC8C` / `#F5B880` |
| Céu profundo / fog lavanda | `#123380` / `#948FD6` |
| Sombra (luz direcional) / contorno | `#59528C` / `#291F47` |
| Creme (nunca branco puro) | `#F5EBD1` |

Regras rápidas:

1. **32px por bloco/prop, 64px por personagem** (quando houver textura
   de personagem). Filtro **nearest** sempre (`flags/filter=false`),
   `repeat` ligado e mipmaps ligados (nítido de perto, sem tremular longe).
2. Toda textura nova nasce do script (`make_voxel_textures.py`), com
   highlight em cima-esquerda, sombra roxo-azulada embaixo-direita e AO
   nas bordas — é o AO de borda que desenha a grade de blocos no chão.
3. Forma nova = **cubo ou quad**. Esfera/cone liso só em efeito
   (partícula, feixe de cristal), nunca em cenário.
4. Cor nova entra saturada e quente; pastel só se for acento pequeno.
5. Preset **Baixo continua leve** (960×540, sem sombra/glow/SSAO/vento):
   o visual voxel tem que funcionar pela textura e pela forma, não pelo
   pós-processamento.

---

## 3. O que foi aplicado agora (0.2.4, projeto Godot)

- **Texturas próprias 32×32 tileáveis** em `godot/assets/textures/`:
  `voxel_grass_top`, `voxel_grass_side` (franja de grama + terra),
  `voxel_dirt`, `voxel_path`, `voxel_stone`, `voxel_stone_brick`,
  `voxel_log`, `voxel_planks`, `voxel_leaves`, `voxel_leaves_dark`,
  `voxel_roof`, `voxel_sand`, `voxel_water` — geradas por
  `tools/textures/make_voxel_textures.py` (folha de contato em
  `tools/textures/voxel_preview.png`).
- **Mundo quadradinho** (`godot/scripts/world.gd`):
  - chão em grade de blocos de 2m + degraus/blocos de grama espalhados
    com lateral de terra visível;
  - caminho em lajes-bloco com espessura e bloquinhos de borda;
  - árvores voxel (tronco em cubo + copa em camadas de cubos, dois tons
    de folha, pinheiros em degraus, frutinhas âmbar) via MultiMesh;
  - montanhas em degraus de cubos com neve creme, colinas em terraços;
  - nuvens em blocos achatados derivando; lago e praça quadrados;
  - pedras, tufos, flores e cogumelos em cubinhos; vegetação balança no
    vento por shader (desligado no Baixo);
  - cabana/lanternas `.glb` retexturizadas (telha, tábuas, pedra,
    tronco, folhas) por nome de material, com triplanar; chaminé e
    lenha em blocos; poço quadrado de tijolo de pedra.
- **Luz/cor de aventura**: sol quente e contrastado com sombra violeta,
  ambiente violeta, céu azul profundo com horizonte quente, fog lavanda,
  saturação/contraste maiores, glow seletivo e SSAO (Médio/Alto), toon
  shading nos materiais.
- **Personagens** (`godot/scripts/character_factory.gd`): proporções
  chunky (+16% largura, −2% altura), paleta aprofundada (menos pastel,
  pele/olhos preservados), toon shading e contorno violeta leve.
  Os modelos `.glb` não foram refeitos nesta rodada.

Onde o visual novo aparece (para trailer/screenshots): vale inteiro a
partir do spawn olhando para a cabana (grade de blocos, caminho em lajes,
árvores em camadas, nuvens em blocos), perto da cabana (telha/tábuas
pixel-art, praça de tijolo, poço quadrado, guardião com contorno) e no
lago quadrado à direita do caminho.

## 4. Próximos passos (não feitos agora)

1. Texturas de personagem 64px pintadas à mão (rosto/roupa pixel-art nos
   `.glb`), mantendo as proporções chunky.
2. Remodelar cabana/lanterna/cristal 100% em cubos no Blender (hoje são
   `.glb` retexturizados) e blocos de terreno com colisão/degraus
   jogáveis em áreas de exploração.
3. Biomas com paletas próprias (ex.: área de pinheiros mais fria,
   margem do lago mais quente) reaproveitando as mesmas texturas com
   tints por instância.
4. Contorno também em props grandes (cabana) se o custo no Médio/Alto
   compensar; no Baixo, contorno só nos personagens.

### Atualização — modelos 3D quadrados no Blender (correção do o responsável pelo projeto)

Depois de ver o clipe do vale antigo, o o responsável pelo projeto pediu modelos 3D
quadrados de verdade. Feito em `tools/blender/make_voxel_models.py`
(headless, .blend em `tools/blender/voxel/`): **herói, guardião, aldeã,
Raposa de Aurora, árvore, cabana, lanterna e cristal refeitos só com
cubos chunky**, substituindo os `.glb` da Godot (mesma escala/orientação;
48–204 faces por modelo, 15–55 KB por `.glb`). Rostos e frentes de roupa
são pixel-art **64px** (`tools/textures/make_character_textures.py`,
`char_*.png`); cabana/árvore/lanterna/cristal usam as texturas voxel
32px embutidas no `.glb`. Materiais externos antigos (`.material` com
`keep_on_reimport`) foram removidos — eles sobrescreviam as cores novas;
o import agora embute os materiais (`materials/location=0`).

Screenshots conferidos: `godot-screenshots/voxel-01-vale.png`,
`voxel-02-personagens.png` e `voxel-03-cabana.png` (preset Baixo,
960×540), com cópia em `your_files/eldoria-0.2.4/voxel-vale.png`.
`ELDORIA_TEST_OK` no teste automático.
