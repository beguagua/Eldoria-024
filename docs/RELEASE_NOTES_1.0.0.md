# Eldoria 1.0.0 — notas de versão (versão completa)

> **Estado em 2026-12-26: em produção, ainda não lançada.**
> Estas notas descrevem a **campanha completa planejada para a 1.0.0**
> (Godot 3.5 + Next Engine 2.0, visual voxel/blocky), a partir da bíblia
> narrativa em `docs/HISTORIA.md`. Elas só viram notas oficiais de
> lançamento depois do portão do `docs/CHECKLIST_LANCAMENTO_1.0.0.md`:
> conferir **item a item contra o build final testado** (do início ao fim,
> em hardware real, em cada plataforma anunciada) e remover/ajustar
> qualquer item que não esteja de fato no jogo. Compilar no CI não é
> testar, e nenhuma plataforma deve ser anunciada sem teste real.
>
> Publicado pela **Ghosted Studios** e feito pela **Raycast Corp.** Conteúdo limpo e para
> toda a família: sem sangue/gore, sem palavrões, sem ocultismo.

Eldoria é um RPG de aventura em terceira pessoa, de fantasia acolhedora,
feito de forma independente. Roda na **Next Engine 2.0** (camada própria
do projeto, reutilizável em outros jogos) sobre a **Godot 3.5**. O legado
em C/raylib continua no repositório como referência; a 1.0.0 é o jogo
completo na base Godot, com visual voxel (modelos quadrados, texturas
pixel-art) inspirado em jogos blocky — sem prometer "AAA": é uma aventura
completa e fechada, honesta no tamanho, feita para rodar também em
computador antigo.

## A história (sem spoilers do final)

Uma força chamada **Vazio** está inundando Eldoria: uma maré de trevas que
apaga as estrelas, desfaz os caminhos e consome a memória dos lugares. O
**Canto** — a energia antiga que sustenta a vida e liga as quatro
dimensões — está sendo drenado por três estações, uma em cada terra além
do Vale, e cada drenagem abre espaço para o Vazio avançar.

Você não é o escolhido de profecia nenhuma: é uma pessoa comum que chega
ao **Vale das Lanternas** com um fragmento morno do Canto na mão e decide
ajudar. É essa escolha que faz o Canto responder. Ao seu lado, a **Raposa
de Aurora** fareja caminhos e segredos. O tema do jogo é simples e é o
coração dele: **ninguém precisa carregar a luz sozinho** — coragem,
cuidado, esperança e a responsabilidade pelas próprias escolhas.

### As quatro dimensões

1. **Vale das Lanternas** (Capítulo I — *As Lanternas do Vale*): recolha
   cristais de Aurora, reacenda a lanterna antiga e descubra as três rotas
   para as terras feridas. Conheça **Maela** (guardiã das lanternas),
   **Bruma** (cartógrafa das fendas), **Orin** (artífice) e **Tessa**
   (guardiã das sementes).
2. **Grutas de Basalto** (Capítulo II — *Ecos sob a Pedra*): minas e
   abrigos abandonados, trilhos e marcas de evacuação. O chefão é
   **Eren, o Escavador de Cinzas**, antigo engenheiro fundido à própria
   armadura, que mantém ligada a máquina que drena o Canto acreditando
   proteger os mineiros.
3. **Fenda de Cobalto** (Capítulo III — *A Chave de Cobalto*): arquipélago
   de rochas suspensas e pontes flexíveis. A chefã é **Sera, a Vigia de
   Cobalto**, que protege o povo e os cristais que guardam a memória de
   quem viveu ali — e exige que parem de levar o que não é do Vale.
4. **Fornalha Rubra** (Capítulo IV — *Coração da Fornalha*): a cidade que
   se aquece com uma máquina enorme cujo coração drena o Canto de todas
   as outras terras. A chefã final é **Asha, a Arconte da Fornalha**, que
   tentou concentrar o Canto num núcleo para ninguém congelar — e já não
   controla o que libertou.

Cada chefão tem motivos, rosto e responsabilidade: o jogo não os absolve
nem os transforma em monstros sem história. A cada capítulo, você
interrompe uma estação de drenagem e recupera um fragmento do Canto.

### Escolhas e três finais

O jogo registra **escolhas verificáveis** — cristais devolvidos, pontes
preservadas, moradores ouvidos, máquinas desativadas sem colapso — e não
uma barra de "bom/mau". Essas escolhas levam a **três finais diferentes**
e a um epílogo que reconhece o final escolhido, com exploração livre
depois dos créditos. Os detalhes ficam para quem jogar; a condição de
cada final é comunicada com clareza dentro do jogo, sem escolha escondida
por limite de tempo.

<details>
<summary>⚠️ Spoilers: os três finais (só abra depois de zerar)</summary>

- **Final A — A Fonte Compartilhada:** preservar contenções, devolver
  cristais e completar os pedidos de cada povo. Asha abre o núcleo
  devagar; Orin e Sera constroem uma rede de distribuição; o Canto volta a
  circular incluindo as vozes de quem foi esquecido.
- **Final B — A Grande Lanterna:** concentrar o Canto na lanterna do Vale
  e fechar as fendas rápido. O Vale fica seguro por uma estação; a
  Fornalha perde calor e as pontes de Cobalto escurecem. Desbloqueia uma
  missão de reparação.
- **Final C — O Silêncio das Fendas:** destruir o núcleo para nenhum reino
  controlar o Canto. As fendas fecham, a magia diminui e os povos
  reconstroem trilhas e comércio com ferramentas comuns, conversando sem
  garantias.

Nenhum final é apresentado como vitória perfeita sem custo.
</details>

### Missões secundárias

Pedidos dos povos de Eldoria, além da campanha principal:

- **Sementes que lembram** — sementes do Cobalto, plantadas só com
  consentimento.
- **Uma ferramenta, dois irmãos** — a mensagem de Orin ao irmão da
  Fornalha, sem obrigar reconciliação.
- **O mapa de Bruma** — marcos físicos para um caminho de volta, que ela
  pode decidir não usar.
- **A última gravação** — reconstruir a mensagem de Eren aos mineiros para
  o memorial das Grutas.
- **A irmã de Maela** — levar o medalhão ao Cobalto e ouvir a resposta,
  em vez de um resgate imposto.

*(Conferir contra o build final quais missões entraram; a bíblia lista
cinco sugestões e o pacote de vozes do legado traz cenas adicionais de
missão — só anunciar as que estiverem jogáveis e testadas.)*

## Sistemas de jogo

- **Exploração em terceira pessoa** nas quatro dimensões, com visual
  voxel/blocky, paleta e clima próprios por terra, lanternas, cristais e
  segredos — incluindo um easter egg escondido no Vale (sem spoiler aqui;
  quem explorar a cabana descobre).
- **Missões principais e secundárias** com objetivos claros no HUD,
  diálogos em blocos curtos (nome, texto, continuar/escolher, sem limite
  de tempo) e registro das escolhas que afetam o final.
- **Combate de ação limpo**: esquiva com custo de fôlego e breve
  invulnerabilidade, combos de três golpes, três chefões com fases
  próprias (incluindo fase enfurecida abaixo de metade da vida, herdada
  do legado — conferir no build final), experiência e níveis que aumentam
  vida e fôlego máximos. Sem sangue, sem gore, sem morte gráfica.
- **Crafting e inventário**: transformar recursos em soluções — poções,
  espadas, armaduras e a **Chave de Portal** — além de comida que recupera
  vida e fôlego. *(Conferir a lista final de receitas no build.)*
- **Companheiro pet**: a Raposa de Aurora acompanha o herói e ajuda a
  encontrar caminhos. *(Outros pets da bíblia — coruja, salamandra, lebre
  — só anunciar se entrarem no build final.)*
- **Save local automático** (progresso, cristais, qualidade e volumes) no
  próprio aparelho, sem conta e sem nuvem. Testar migração de save da
  0.2.4 antes de prometer compatibilidade.
- **Menu, pausa e opções**: Jogar/Continuar/Opções/Sair, pausa de verdade
  (ESC), preset de qualidade e volumes persistindo entre sessões.
- **Offline, um jogador**: sem conta, sem anúncios, sem compras no jogo,
  sem coleta de dados (ver `store/POLITICA_PRIVACIDADE_PT.md`). O modo de
  sessão direta entre dois jogadores do legado **não** é anunciado na
  1.0.0 salvo se entrar no build final e for declarado nas lojas.

## Controles (desktop)

| Ação | Tecla |
|---|---|
| Andar | **W A S D** ou setas |
| Câmera | **Mouse** (clique captura o mouse) ou **Q / E** |
| Zoom da câmera | Roda do mouse |
| Correr (gasta fôlego) | **Shift** |
| Pular | **Espaço** |
| Esquiva | **F** |
| Interagir (pegar/plantar/colher etc.) | **R** |
| Comer pipoca (easter egg) | **C** |
| Pausa / voltar | **ESC** (ou **P**) |

*(A confirmar no build final antes de publicar: tecla/botão de ataque,
suporte a controle/gamepad e controles touch no Android. Não anunciar
gamepad/touch sem teste em hardware real.)*

## Requisitos e presets de qualidade

Mínimos oficiais do projeto: **Intel Core i3 de 2ª geração ou equivalente ·
6 GB de RAM · 256 MB de VRAM · 12 GB de armazenamento livre** (margem para
instalação/atualizações e, no Eldoria Launcher, ferramentas temporárias).
Detalhes por sistema em `store/REQUISITOS.md`.

| Preset | Resolução interna | Sombras | Glow | Partículas | Luzes pontuais | MSAA | Para quem |
|---|---|---|---|---|---|---|---|
| **Baixo** | 960×540 (alvo 30 FPS) | desligadas | desligado | desligadas | 2 | off | iMac 2011 / 256 MB VRAM / 6 GB RAM |
| **Médio** | 1280×720 (alvo 60 FPS) | ligadas (70 m) | ligado | ligadas | 5 | 2× | computadores comuns |
| **Alto** | 1920×1080 (alvo 60 FPS) | ligadas (110 m) | ligado | ligadas | 9 | 4× | computadores fortes |

Os valores são referências de projeto; o desempenho real depende da
máquina. Se travar, baixe o preset. No iMac 2011 (Intel HD 3000), se o
GLES3/OpenGL 3.3 falhar, o executável exportado aceita
`--video-driver GLES2` (preset Baixo continua jogável sem glow/sombras/
partículas) — confirmar esse caminho no teste real antes de documentá-lo
como instrução oficial ao jogador.

## Plataformas (só as testadas)

A 1.0.0 nasce do projeto Godot (`godot/`), com presets de exportação para
**Windows Desktop, macOS, Linux/X11 e Android** (`godot/export_presets.cfg`)
e workflow de exportação no GitHub Actions. **iOS/iPhone não faz parte da
1.0.0** salvo projeto à parte (exportação iOS na Godot 3.5 exige Mac com
Xcode, assinatura e teste em aparelho). Nenhuma plataforma entra na página
da loja antes de abrir e jogar bem em hardware real — ver o checklist.

## O que mudou desde a 0.2.4

- Campanha completa das quatro dimensões (na 0.2.4 Godot, o Vale das
  Lanternas e a quest dos 3 Cristais de Aurora eram a parte jogável; as
  demais terras/chefões viviam no legado C/raylib e na bíblia).
- Visual voxel/blocky consolidado (personagens, cabana, árvore, lanterna e
  cristal quadrados; texturas pixel-art próprias).
- Chefões Eren, Sera e Asha, missões secundárias, escolhas registradas e
  três finais com epílogo.
- Versionamento 1.0.0 em todos os pacotes (Android `versionName 1.0.0` /
  `versionCode 100`) — ver instruções exatas no checklist de lançamento.

## Estado dos testes (preencher no lançamento, sem inventar)

- [ ] Build final zerado do início ao fim (cada final alcançável).
- [ ] Hardware real por plataforma anunciada (máquina, sistema, preset,
      FPS e problemas registrados).
- [ ] Save da 0.2.4 migrado ou incompatibilidade documentada.
- [ ] Licenças de terceiros fechadas (`store/THIRD_PARTY_LICENSES.md`).
- [ ] Screenshots/trailer tirados deste build, sem HUD de QA.

Enquanto qualquer item acima estiver aberto, esta página é **rascunho de
lançamento**, não anúncio.
