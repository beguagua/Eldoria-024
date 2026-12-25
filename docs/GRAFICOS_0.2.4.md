# Gráficos da 0.2.4 — tutoriais estudados e onde cada ideia foi aplicada

Este documento lista as referências de gráficos que estudamos para a
versão 0.2.4 do Eldoria, o que cada uma ensina e onde a ideia aparece no
jogo. Regra da casa: **só entra aqui fonte que foi realmente aberta e
lida** (ou, quando foi só o resumo da busca, isso está dito). Nenhum
código de tutorial foi copiado — pegamos a técnica e implementamos do
nosso jeito, barato o bastante para rodar no preset Baixo (pensado para
hardware antigo, tipo iMac 2011, 256 MB de VRAM).

Onde o código do jogo mora: quase tudo em `src/main.c` — `DrawSky`
(céu), `DrawAtmosphere` (neblina, cor e vinheta), `DrawVegetation`
(árvores, flores e pedras), `LoadTextureOptional` (texturas) — e os
presets de qualidade em `include/eldoria/engine.h` / `src/engine.c`
(ver `docs/ELDORIA_ENGINE.md`).

---

## 1. Neblina (fog) e iluminação em raylib — Bedroom Coders

- **Link:** https://bedroomcoders.co.uk/posts/160
- **O que ensina:** como adicionar fog ao exemplo de iluminação básica da
  raylib: no shader, a cor final de cada pixel é misturada com a cor da
  neblina conforme a distância até a câmera
  (`fogFactor = 1 / exp((dist * densidade)^2)`, depois
  `mix(fogColor, finalColor, fogFactor)`). O artigo lembra duas coisas
  importantes: a cor de fundo da tela deve combinar com a cor da neblina,
  e um pouquinho de fog já cria "atmosfera" (haze) mesmo quando dá para
  ver até o horizonte — não serve só para esconder o fim do cenário.
- **Onde foi aplicado no Eldoria 0.2.4:** a ideia virou **neblina de
  horizonte barata, sem shader**: em `DrawAtmosphere` (`src/main.c`),
  faixas em gradiente translúcido na altura do horizonte fundem o mundo
  com o céu; em `DrawSky`, o céu em gradiente termina numa cor clara de
  horizonte que combina com essa neblina; e as montanhas ao fundo são
  desenhadas em dois tons já "lavados" pela distância (cor de neblina:
  tom distante mais claro/azulado, tom perto mais escuro), com topo claro
  de neve no Vale. Ou seja: o mesmo efeito de profundidade do tutorial,
  feito com cor e gradiente em vez de shader por pixel — custo quase zero
  no preset Baixo.

## 2. Shadow mapping em raylib — exemplo oficial `shaders_shadowmap_rendering`

- **Link:** https://git.quartznet.info/quartznet/raylib/src/branch/master/examples/shaders/shaders_shadowmap_rendering.c
  (espelho do exemplo oficial da raylib, `examples/shaders/shaders_shadowmap_rendering.c`,
  criado com raylib 5.0; complexidade 4/4 no próprio exemplo)
- **O que ensina:** o algoritmo padrão da indústria para sombras em tempo
  real, na versão mais simples possível: desenhar a cena **do ponto de
  vista da luz** guardando só a profundidade num render texture de
  1024×1024 (passo 1), e depois desenhar a cena normalmente consultando
  esse mapa para saber o que a luz alcança e o que está em sombra
  (passo 2), com shader próprio e câmera ortográfica para a luz
  direcional. É bonito, mas custa: a cena é desenhada duas vezes, exige
  shader (GLSL 330 no desktop / 100 no ES) e uma textura de profundidade
  extra na VRAM.
- **Onde foi aplicado no Eldoria 0.2.4:** **não** usamos shadow map —
  estudamos o exemplo justamente para medir o custo e decidir pelo
  substituto barato: **sombras blob** (ver item 3). A direção da luz do
  exemplo virou regra visual nossa: o sol desenhado em `DrawSky` (círculo
  com halo em camadas translúcidas, no alto à direita) combina com o
  deslocamento das sombras blob das árvores em `DrawVegetation`, então o
  jogador "lê" de onde vem a luz sem nenhum mapa de sombra. Se um dia o
  preset Alto ganhar shadow map, este é o exemplo de referência.

## 3. Sombra blob (sombra falsa barata) — UDK/Unreal e guias de sprite

- **Links:** https://docs.unrealengine.com:443/udk/Three/DevelopmentKitGemsCreatingASimpleBlobShadow.html
  e https://www.spritecook.ai/blog/2d-sprite-shadows-blob-drop-skewed
- **O que ensinam:** quando uma sombra dinâmica de verdade não é
  necessária, uma forma escura e translúcida no chão, embaixo do objeto,
  já "cola" o objeto no cenário — e mantém a performance quando há muitos
  objetos na tela (guia do UDK). O guia de sprites reforça que o blob é a
  opção mais barata, funciona para qualquer objeto e que opacidade parcial
  (na casa de ~35% de preto) evita o efeito de "buraco no chão".
- **Onde foi aplicado no Eldoria 0.2.4:** em `DrawVegetation`, cada árvore
  ganha um círculo escuro translúcido no chão (`DrawCircle3D`, preto a
  26% de opacidade), levemente deslocado na direção oposta ao sol de
  `DrawSky`. O mesmo truque aparece nos recursos coletáveis
  (`DrawResource`), no pet e nos personagens da cena de celebração —
  sempre um círculo só, sem custo de shader nem de render target.

## 4. Pós-processamento e vinheta — exemplo oficial `shaders_postprocessing` da raylib

- **Link:** https://github.com/raysan5/raylib/blob/master/examples/shaders/shaders_postprocessing.c
- **O que ensina:** o caminho clássico de pós-processo: desenhar a cena
  num `RenderTexture2D` (`BeginTextureMode`), depois desenhar essa textura
  na tela passando por um shader de tela cheia (`BeginShaderMode`) —
  o exemplo traz 12 efeitos (grayscale, posterização, bloom, blur...).
  Ele avisa que isso exige OpenGL 3.3 ou ES2 com shaders; OpenGL 1.1 não
  suporta. Também aparece na busca um tutorial de vinheta por distância
  ao centro da tela (escurecer as bordas como numa foto antiga):
  https://learn.yotsubashader.com/en/get-started/raylib/underwater/
  (esse foi lido pelo resumo da busca, não aberto por inteiro).
- **Onde foi aplicado no Eldoria 0.2.4:** fizemos a versão **sem render
  target e sem shader**, para não excluir hardware antigo: em
  `DrawAtmosphere`, a vinheta são 4 faixas em gradiente translúcido nas
  bordas da tela (ligada só nos presets Médio/Alto, via campo `vignette`
  do `EeQualityProfile`), e o **color grading** é um retângulo de tela
  cheia em blend aditivo com alfa bem baixo (0,045), com cor por reino —
  quente na Fornalha, fria no Cobalto, dourada no Vale. É a mesma ideia
  de "ajustar o clima da imagem no final" do pós-processo e do
  `adjustment_*` da Godot 3.5 (ver `docs/ELDORIA_ENGINE.md`), pagando só
  alguns retângulos por frame.

## 5. Céu em gradiente + neblina combinando com o horizonte

- **Links:** https://fynkel.com/graphics/sky-and-fog/ e
  https://docs.plume3d.com/guides/sky-fog-ambient/
  (lidos pelos resumos detalhados da busca; as páginas não foram abertas
  por inteiro)
- **O que ensinam:** o padrão "céu em gradiente de três cores" — azul
  forte no alto (zênite), cor pálida no horizonte, cor de chão embaixo —
  combinado com fog cuja cor **é a cor do horizonte do céu**, para as
  coisas distantes "derreterem" no céu em vez de terminarem num corte
  seco. Um dos guias mostra ainda o fog linear simples: limpo até certa
  distância, totalmente neblina depois dela.
- **Onde foi aplicado no Eldoria 0.2.4:** `DrawSky` desenha o céu com dois
  gradientes verticais (topo → meio → horizonte) com paleta própria por
  reino (Vale, Fornalha, Cobalto, Cavernas), sol com halo e **nuvens**
  achatadas (3 elipses translúcidas por nuvem) derivando devagar, em
  quantidade por preset (4 no Baixo, 8 no Médio, 12 no Alto). A cor clara
  do horizonte é a mesma família da faixa de neblina de `DrawAtmosphere`
  e dos tons lavados das montanhas — céu, neblina e fundo combinam, como
  os guias recomendam.

## 6. Mipmaps e filtro trilinear nas texturas — raylib

- **Link:** https://www.raylibhelp.com/reference/GenTextureMipmaps/GenTextureMipmaps.htm
  (e o exemplo `text_font_filters` da raylib, visto nos resumos da busca,
  que mostra o par `GenTextureMipmaps` + `SetTextureFilter(...,
  TEXTURE_FILTER_TRILINEAR)` com o comentário "gerar níveis de mipmap
  para usar filtro trilinear")
- **O que ensina:** gerar mipmaps (versões menores da textura, prontas na
  GPU) e ligar o filtro trilinear deixa a textura suave e sem tremulação
  quando vista de longe ou em ângulo, em vez de serrilhada. É a mesma
  ideia do padrão da Godot 3.5 (`FLAGS_DEFAULT` com mipmaps + filtro em
  `scene/resources/texture.h`).
- **Onde foi aplicado no Eldoria 0.2.4:** em `LoadTextureOptional`
  (`src/main.c`), toda textura carregada passa por `GenTextureMipmaps` +
  `SetTextureFilter(texture, TEXTURE_FILTER_TRILINEAR)`. E para caber nos
  256 MB de VRAM do preset Baixo, a textura é **reduzida antes de subir
  para a GPU**: teto de 512 px no Baixo e 1024 px nos demais presets
  (`gTextureMaxSize`), porque uma textura 1920×1920 inteira custa cerca de
  14 MB de VRAM. Textura menor + mipmap = menos memória e imagem mais
  limpa de longe.

## 7. Vegetação e detalhes baratos em camadas (síntese nossa)

- **Fonte:** não é um tutorial específico; é a combinação das ideias
  acima (cor em camadas, variação por objeto, custo por preset) aplicada
  ao nosso cenário.
- **Onde foi aplicado no Eldoria 0.2.4:** em `DrawVegetation`, a copa de
  cada árvore é feita de **3 camadas** de cubos chanfrados com tons de
  verde diferentes (menos chapada que um cubo só), com variação de tom e
  tamanho por árvore via hash determinístico (`Hash01`) — mesma árvore,
  mesmo visual, sem guardar estado. Frutinhas/pontos de luz em 1 de cada
  4 árvores, e o chão ganha **flores, tufos e pedrinhas** espalhados,
  tudo em quantidade que escala com o preset (a contagem de vegetação vem
  do `EeQualityProfile`: 18 no Baixo, 34 no Médio, 54 no Alto). Manchas de
  grama e caminho de terra quebram o chão chapado do Vale.

---

## Resumo: técnica → custo → onde

| Técnica | Custo no preset Baixo | Onde |
|---|---|---|
| Céu gradiente + sol com halo + nuvens | alguns retângulos/elipses 2D | `DrawSky` |
| Neblina de horizonte + montanhas em cor de neblina | 2 gradientes 2D | `DrawAtmosphere`, montanhas em `src/main.c` |
| Color grading por reino (blend aditivo) | 1 retângulo de tela cheia | `DrawAtmosphere` |
| Vinheta por faixas (Médio/Alto) | 4 gradientes 2D | `DrawAtmosphere` |
| Sombra blob deslocada | 1 círculo por objeto | `DrawVegetation`, `DrawResource` |
| Copas em 3 camadas + flores/pedras | escala com o preset | `DrawVegetation` |
| Textura reduzida por preset + mipmaps/trilinear | economiza VRAM | `LoadTextureOptional` |
| Shadow map de verdade | **não usado** (custo alto) | estudado, adiado — ver item 2 |
