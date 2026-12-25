# Eldoria — artes e tamanhos por loja (preparação 1.0.0)

Fonte: `assets/icons/Eldoria_512.png` (512×512, RGBA, válido).
Gerador reproduzível: `python3 store/make_store_art.py` (Pillow).
Nada foi deformado: ícones são quadrado→quadrado; capsules usam o ícone
em "cover" (corta bordas, mantém proporção) escurecido + título em
Cinzel Decorative. **Limite honesto:** a fonte tem só 512px, então
1024 e capsules grandes são upscale (suaves/pixelados). Antes de
publicar, produzir arte original ≥1024 (ideal 2048+) e regenerar.

## Ícones gerados (`store/icons/`)

`Eldoria_16.png`, `_32`, `_48`, `_64`, `_128`, `_256`, `_512`, `_1024`
— todos conferidos como PNG válido nas dimensões exatas.

## Artes geradas (`store/art/`) × exigência de cada loja

| Loja | Peça (tamanho de referência*) | Arquivo |
|---|---|---|
| Steam | Header capsule 920×430 | `steam-header-capsule-920x430.png` |
| Steam | Small capsule 462×174 | `steam-small-capsule-462x174.png` |
| Steam | Main capsule 1232×706 | `steam-main-capsule-1232x706.png` |
| Steam | Vertical capsule 748×896 | `steam-vertical-capsule-748x896.png` |
| Steam | Library capsule 600×900 | `steam-library-capsule-600x900.png` |
| Steam | Library hero 3840×1240 | `steam-library-hero-3840x1240.png` |
| Steam | Library logo 1280×720 (transparente) | `steam-library-logo-1280x720.png` |
| Steam | Page background 1438×810 | `steam-page-background-1438x810.png` |
| Google Play | Ícone 512×512 | `google-play-icon-512.png` |
| Google Play | Feature graphic 1024×500 | `google-play-feature-graphic-1024x500.png` |
| App Store | Ícone 1024×1024 | `app-store-icon-1024.png` (upscale; refazer s/ transparência) |
| Microsoft Store | Logos 300/150/71/44 | `microsoft-store-logo-{300,150,71,44}.png` |
| Microsoft Store | Hero 1920×1080 / Box art 1080×1080 | `microsoft-store-hero-1920x1080.png`, `microsoft-store-box-art-1080x1080.png` |
| itch.io | Capa 630×500 | `itch-cover-630x500.png` |

\* Tamanhos são a referência pública conhecida de cada loja —
**confirmar no painel da loja na data do envio** (mudam com o tempo).

## O que ainda falta de arte

- **Arte original em alta resolução** (key art) p/ substituir os upscales.
- **Screenshots finais** do build 1.0.0 por plataforma (Steam pede no
  mínimo 5, 1920×1080 recomendado; Play pede screenshots de celular;
  App Store pede por tamanho de aparelho). Hoje disponíveis só como
  referência: legado `~/workspace/your_files/eldoria-0.2.4/screenshots/`
  (7× 1280×720 + 960×540, com HUD) e personagens
  `~/workspace/eldoria-work/characters-preview/` (grupo 1600×1000).
  Screenshots do projeto Godot ainda não existiam nesta preparação.
- **Trailer** (opcional; Steam/Play aceitam vídeo — só com gameplay real
  do build final, sem prometer o que não está no jogo).
- Ícone adaptativo Android (foreground/background) e `.icns`/`.ico`
  regenerados da arte final (hoje: `assets/icons/Eldoria.{ico,icns}`).
