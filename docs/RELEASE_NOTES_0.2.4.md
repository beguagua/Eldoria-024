# Eldoria 0.2.4 — notas de versão

A 0.2.4 é a **penúltima versão antes da 1.0 final**. O foco dela não é conteúdo novo: é deixar o jogo rodando bem em mais computadores — Windows, Linux e macOS, em processadores x86_64 (Intel/AMD) e ARM64 — e provar que ele roda num computador bem antigo, o iMac de 2011.

## O que muda

- **Presets de qualidade Baixo / Médio / Alto.** Em vez de uma configuração única, o jogo passa a ter três níveis de qualidade para caber em máquinas diferentes:
  - **Baixo** — feito para o iMac 2011: pensado para placas de vídeo com 256 MB de VRAM e 6 GB de RAM, resolução interna de 960×540 e alvo de 30 FPS, com efeitos reduzidos.
  - **Médio** — para computadores comuns: resolução e efeitos intermediários (referência 1280×720, alvo de 60 FPS).
  - **Alto** — para computadores fortes: 1600×900, MSAA 4x, texturas inteiras, alvo de 60 FPS.
  - Os valores são referências de projeto; o desempenho real depende do computador. Se travar, baixe o preset.
- **Next Engine 2.0.** A base do jogo foi organizada como uma engine própria, **inspirada na arquitetura da Godot 3.5.x** — cenas, nós, sinais e qualidade escalável — construída sobre a raylib 5.5. Importante ser honesto: **não é um fork da Godot** e não usa código da Godot; é uma arquitetura parecida, escrita em C99 para este jogo.
- **Por que não O3DE?** A O3DE foi avaliada e descartada: ela exige Vulkan/Metal modernos, e o iMac 2011 (macOS High Sierra, OpenGL antigo) não tem isso. Um jogo que precisa rodar no iMac 2011 não pode depender de uma engine que esse computador não suporta.
- **Mais plataformas no pacote:** Windows x86_64, Windows ARM64, Linux x86_64, Linux ARM64, macOS Intel (10.13+) e macOS Apple Silicon (11.0+). Android e iOS ficam fora desta versão de propósito — o foco da 0.2.4 é desktop.
- **Tela de Opções nova:** qualidade Baixo/Médio/Alto, limite de FPS (30/60/120), mostrar FPS, tela cheia (F11 também alterna) e shader realista (desligado no Baixo para economizar VRAM). Mac Intel começa no Baixo automaticamente.
- **Texturas por preset:** as texturas 1920×1920 são reduzidas antes de ir para a placa de vídeo (512 no Baixo, 1024 no Médio, inteiras no Alto), com mipmaps e filtro trilinear — menos VRAM e menos cintilação.
- **Qualidade dinâmica:** se o FPS cair abaixo de 80% do limite, o jogo reduz vegetação/partículas sozinho e avisa na tela; quando sobra folga, volta ao normal.
- **Pausa de verdade (ESC):** antes, apertar ESC nas Opções/História fechava o jogo (bug). Agora ESC pausa durante o jogo, com continuar/salvar/menu/sair, e volta nas telas de menu.
- **Menu e HUD polidos:** versão 0.2.4 visível, preset atual no menu, contador de FPS opcional no HUD e telas que cabem em 960×540.
- **Save compatível:** saves da 0.2.3 são migrados automaticamente; as novas opções ficam em `eldoria_settings.cfg`.
- **Modo QA automático** (`ELDORIA_QA=1`): roteiro que passa por menu, opções, gameplay, inventário, crafting, pausa e terceira pessoa, tirando screenshots e medindo FPS — foi assim que o vídeo de teste foi gravado.
- **Presets de compilação** (`CMakePresets.json`) para cada plataforma, para compilar do mesmo jeito no computador de desenvolvimento e no CI.

## Gráficos, texturas e modelos novos

- **Céu de verdade:** gradiente em faixas por reino, sol com halo e nuvens
  derivando (quantidade por preset).
- **Profundidade:** montanhas distantes em cor de neblina com topo claro,
  neblina de horizonte e color grading leve por reino (quente na Fornalha,
  frio no Cobalto), além da vinheta no Médio/Alto.
- **Vegetação viva:** árvores em camadas com sombra no chão, flores, tufos
  e pedrinhas; manchas de grama e caminho de terra quebram o chão chapado.
- **Texturas novas próprias** (512×512, tileáveis, geradas por script em
  `tools/textures/`): grama, pedra, madeira, folhas e terra/caminho.
- **Modelos 3D novos feitos no Blender** (low-poly, `.glb`, fontes `.blend`
  e script em `tools/blender/`): árvore do Vale, lanterna, cristal de
  Aurora e cabana — aparecem no gameplay do Vale das Lanternas.
- O que foi estudado de tutoriais e onde foi aplicado: `docs/GRAFICOS_0.2.4.md`.

## Next Engine 2.0 e Eldoria Launcher

- O jogo roda na **Next Engine 2.0**, nosso motor reutilizável para outros
  jogos (`docs/NEXT_ENGINE_2.0.md`, exemplo em `examples/`).
- Novo **Eldoria Launcher** (`tools/launcher/`): baixa o código-fonte
  hospedado, confere o SHA-256, pede autorização antes de baixar
  ferramentas de desenvolvedor, compila numa pasta oculta de cache e,
  depois do sucesso, apaga o source deixando só o jogo pronto.
  Detalhes e segurança em `docs/LAUNCHER.md`.

## Requisitos mínimos oficiais

- CPU: Intel Core i3 de 2ª geração ou equivalente
- Armazenamento: 12 GB livres (ferramentas e compilação do Launcher
  ocupam espaço temporário, mesmo apagando o source depois)
- RAM: 6 GB
- VRAM: 256 MB (preset Baixo)

## Como testar no iMac 2011 (passo a passo)

1. Baixe o arquivo **`Eldoria-0.2.4-macOS-Intel.zip`** (é o pacote Intel; o Apple Silicon **não** roda no iMac 2011).
2. Dê dois cliques no `.zip` para descompactar. Vai aparecer uma pasta com o **`Eldoria.app`** dentro.
3. Arraste o `Eldoria.app` para onde quiser (por exemplo, a pasta Aplicativos) e dê dois cliques nele.
4. Se o macOS bloquear dizendo que o app é de um desenvolvedor não identificado (o app ainda não é assinado), faça assim:
   - Clique com o **botão direito** (ou segure Control e clique) no `Eldoria.app` e escolha **Abrir**; na janela que aparece, clique em **Abrir** de novo.
   - Se mesmo assim não abrir: abra **Ajustes do Sistema** (no High Sierra é **Preferências do Sistema**) → **Segurança e Privacidade** → aba **Geral** → clique em **Abrir Mesmo Assim** ao lado do aviso do Eldoria.
5. Dentro do jogo, escolha o preset de qualidade **Baixo** — é o feito para o iMac 2011 (960×540, 30 FPS).
6. Jogue um pouco e anote: abriu? Travou em alguma parte? O som funcionou? Ficou lento em qual tela? Esse retorno é o que decide o que falta para a 1.0.

## Estado dos testes (honesto)

- O build **Linux x86_64** é compilado e testado localmente (incluindo os testes automáticos via `ctest`).
- Os pacotes de **Windows (x86_64 e ARM64), Linux ARM64 e macOS (Intel e Apple Silicon)** são gerados pelo GitHub Actions (workflow `build-024.yml`). Compilar no CI **não** é o mesmo que testar: eles ainda precisam de **teste em hardware real** — em especial o iMac 2011, um Windows ARM64 e um Linux ARM64 — antes de qualquer promessa de compatibilidade.
- O app de macOS e o executável de Windows ainda **não são assinados**; por isso os avisos de segurança descritos acima podem aparecer.

## O que vem depois

A próxima versão é a **1.0 final**. O que falta está listado em `ROADMAP_1.0.md` na raiz do repositório.

## Medições reais (Linux x86_64, VM sem GPU — renderização por software)

- Testes automatizados: 3/3 aprovados (`ctest`): Next Engine, Next Engine 2.0 e combate.
- Preset **Baixo** (960×540, limite 30 FPS): FPS médio 29,4 no roteiro automático de QA; RAM máxima do processo medida por amostragem de RSS: **227 MB**.
- Preset **Médio** (1280×720, limite 60 FPS): FPS médio 28,3 nesta VM sem GPU (não representa um computador com placa de vídeo; gravando o vídeo ao mesmo tempo cai para ~18); RAM máxima medida: **240 MB**.
- VRAM não pode ser medida nesta VM sem GPU. Estimativa fundamentada (texturas descomprimidas com mipmaps + framebuffers + modelos): Baixo ≈ 30–40 MB, Médio ≈ 55–65 MB, Alto ≈ 130–150 MB — todos abaixo do mínimo de 256 MB.
- Windows, macOS e ARM64 são gerados pelo GitHub Actions (workflow `build-024.yml`) e ainda precisam de teste em hardware real, incluindo o iMac 2011.
