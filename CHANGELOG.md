# Changelog — Eldoria

Resumo das versões. Detalhes completos ficam nas notas de cada versão em `docs/RELEASE_NOTES_<versão>.md`.

## 0.2.4 (penúltima antes da 1.0)

- Presets de qualidade **Baixo / Médio / Alto**: Baixo feito para o iMac 2011 (256 MB de VRAM, 6 GB de RAM, 960×540, alvo de 30 FPS); Médio e Alto para computadores mais fortes.
- **Next Engine 2.0**: base organizada com arquitetura inspirada na Godot 3.5.x (cenas, nós, sinais, qualidade escalável) sobre a raylib 5.5 — não é um fork da Godot. O3DE avaliada e descartada (exige Vulkan/Metal modernos; não roda no iMac 2011 com High Sierra/OpenGL antigo).
- Builds desktop para seis alvos: Windows x86_64 e ARM64, Linux x86_64 e ARM64, macOS Intel (10.13+, iMac 2011) e macOS Apple Silicon (11.0+), via `.github/workflows/build-024.yml`. Android/iOS fora desta versão.
- `CMakePresets.json` com presets por plataforma (incluindo `macos-universal`, que não roda no High Sierra).
- Validação honesta: só Linux x86_64 compilado/testado localmente; Windows/macOS/ARM64 gerados pelo CI e aguardando teste em hardware real.
- **Easter egg — Pipoca Explosiva do Vale Duvidosa** (projeto Godot): na porta da cabana do Vale das Lanternas há um saco de milho da marca fictícia **Vale Duvidosa**. Pegue o milho (**R**), plante no canteiro ao lado da cabana (**R**), espere ~10 s crescer e colha (**R**): a pipoca **explode** (partículas + som de estouro) e vira comida — coma com **C** para recuperar vida e fôlego. O ciclo pode repetir. Guia: `docs/EASTER_EGG_PIPOCA.md`.

## 0.2.3

- Esquiva com custo de stamina e breve invulnerabilidade; combos de três golpes com janela de continuidade.
- Chefes entram em fase enfurecida abaixo de metade da vida; experiência e níveis aumentam vida e stamina máximas.
- Fluxo do jogo separado em inicialização/atualização/encerramento para desktop, Android e iOS; controles touch no iOS; saves em Documents.
- Android `versionCode 23`; IPA iOS arm64 unsigned (assinatura via SideStore na instalação), iOS mínimo 15.6.
- CI (`build-023.yml`) verde para Windows x86_64, macOS Intel, macOS Apple Silicon, Android e iOS; pacotes baixados e integridade ZIP verificada.

## 0.2.1

- Movimento do jogador com aceleração/desaceleração graduais e colisão deslizante contra estruturas.
- Modelos low-poly GLB (Lanterna do Canto, Escavador de Cinzas, Vigia de Cobalto, Arconte da Fornalha Rubra) com fallbacks geométricos.
- Assets sincronizados para o pacote Android; Android `versionCode 21`.
- Build Linux Release e teste `next_engine_tests` aprovados localmente; demais plataformas dependiam do workflow `build-021.yml`.

## 0.2.0

- Base reconstruída a partir do código-fonte da release 0.1.5, mantendo raylib 5.5; dimensões Vale das Lanternas, Grutas de Basalto, Fenda de Cobalto e Fornalha Rubra preservadas.
- Prólogo em três cartelas, menu com entrada de memórias/história e bíblia de campanha ampliada (`docs/HISTORIA.md`).
- Novo núcleo Next Engine (relógio de frame, perfis de qualidade, pool de jobs, matemática e física inicial); renderer experimental compilando, ainda sem substituir o desenho via raylib.
- Smoke tests de matemática, colisões/raycast/física e jobs; build Linux e cross-build Windows x86_64 concluídos. Linux ainda não era plataforma oficial de distribuição.
