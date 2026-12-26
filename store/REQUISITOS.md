# Eldoria — requisitos de sistema (preparação 1.0.0)

Mínimos oficiais do projeto (1.0.0, mesmos da 0.2.4): **Intel Core i3 de 2ª geração ou
equivalente · 12 GB de armazenamento livre · 6 GB de RAM · 256 MB de
VRAM** (preset Baixo, 960×540, alvo 30 FPS). Os 12 GB incluem margem p/
instalação/atualizações (e, no Eldoria Launcher, ferramentas temporárias
de compilação). Medições reais na 0.2.4 (Linux x86_64, VM sem GPU):
RAM do processo do legado C/raylib 227 MB (Baixo) / 240 MB (Médio) e do
projeto Godot ~45 MB no Baixo (VM sem GPU); VRAM estimada do legado
30–40 MB (Baixo) / 55–65 MB (Médio) / 130–150 MB (Alto) — abaixo dos
256 MB mínimos. Remedir no build 1.0.0 final em hardware real. Recomendados abaixo são **estimativas p/ validar nos
testes em hardware real**, não medições.

## Windows

| | Mínimo (preset Baixo) | Recomendado (Médio/Alto) |
|---|---|---|
| SO | Windows 10 64-bit *(confirmar no teste; build x86_64 e ARM64 existem no CI, ainda sem teste real)* | Windows 10/11 64-bit |
| Processador | Intel Core i3 2ª geração ou equivalente | Intel Core i5 4ª geração / AMD Ryzen 3 ou melhor |
| Memória | 6 GB RAM | 8 GB RAM |
| Vídeo | 256 MB VRAM, suporte a OpenGL 3.3 / GLES3 *(confirmar c/ build Godot final)* | 1 GB VRAM ou mais |
| Armazenamento | 12 GB livres | 12 GB livres (SSD recomendado) |

## macOS

| | Mínimo (preset Baixo) | Recomendado (Médio/Alto) |
|---|---|---|
| SO | macOS 10.13 High Sierra (Intel) ou 11.0 (Apple Silicon) | macOS 11.0 ou mais recente |
| Processador | Intel Core i3 2ª geração ou equivalente (ex.: iMac 2011) | Intel Core i5 / Apple M1 ou melhor |
| Memória | 6 GB RAM | 8 GB RAM |
| Vídeo | 256 MB VRAM | 1 GB VRAM / GPU integrada Apple Silicon |
| Armazenamento | 12 GB livres | 12 GB livres (SSD recomendado) |

> Atenção: Godot 3.5 exporta p/ macOS, mas o suporte a macOS 10.13 no
> build Godot precisa ser **confirmado no iMac 2011** antes de anunciar.
> O pacote legado C/raylib já mira 10.13 (Intel) / 11.0 (Apple Silicon).

## Linux

| | Mínimo (preset Baixo) | Recomendado (Médio/Alto) |
|---|---|---|
| SO | Linux 64-bit (x86_64; ARM64 no CI, sem teste real ainda) | Linux 64-bit atual |
| Processador | Intel Core i3 2ª geração ou equivalente | Intel Core i5 4ª geração / AMD Ryzen 3 ou melhor |
| Memória | 6 GB RAM | 8 GB RAM |
| Vídeo | 256 MB VRAM, OpenGL 3.3 / GLES3 | 1 GB VRAM ou mais |
| Armazenamento | 12 GB livres | 12 GB livres (SSD recomendado) |

## Android

| | Mínimo | Recomendado |
|---|---|---|
| SO | Android 6.0 (API 23 — `minSdk` atual do projeto legado) | Android 10 ou mais recente |
| Processador | ARM64 (arm64-v8a) ou ARMv7 (armeabi-v7a) | ARM64 octa-core |
| Memória | 3 GB RAM *(estimativa — validar em aparelho real)* | 4 GB RAM ou mais |
| Vídeo | GPU com OpenGL ES 3.0 *(confirmar c/ build Godot final)* | — |
| Armazenamento | 12 GB livres *(margem oficial do projeto; pacote final deve ser bem menor — medir e ajustar)* | idem |

> `targetSdk` atual do legado: 35. A Google Play exige target API recente
> (confirmar o exigido na data do envio) e AAB assinado com keystore
> própria — a chave debug do repo **não** serve p/ publicar.

## Presets de qualidade (referência)

- **Baixo** — 960×540, alvo 30 FPS, efeitos reduzidos; feito p/ 256 MB
  VRAM / 6 GB RAM (iMac 2011).
- **Médio** — 1280×720, alvo 60 FPS, efeitos intermediários.
- **Alto** — 1920×1080 no projeto Godot (1600×900 no legado C/raylib),
  MSAA 4x, sombras/glow/partículas no máximo, alvo 60 FPS.

Valores são referência de projeto; desempenho real depende da máquina.
