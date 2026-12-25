# Eldoria — plano de versionamento p/ 1.0.0 (não executado)

> A virada p/ 1.0.0 **não foi feita** nesta preparação. Ela só acontece
> depois dos testes da 0.2.4 em iMac/Windows/Android + aprovação do
> criador (Badrezin). Este documento é o mapa de onde mexer quando esse dia chegar.

## Onde a versão aparece hoje (0.2.4)

### Projeto Godot (`godot/`)
| Lugar | Hoje |
|---|---|
| `godot/project.godot` → `config/description` | "Eldoria 0.2.4 - Vale das Lanternas. Next Engine 2.0 sobre Godot 3.5." |
| `godot/next_engine/next_events.gd` → `VERSION` / `ENGINE_LABEL` | `"0.2.4"` / "Eldoria 0.2.4 • Next Engine 2.0 sobre Godot 3.5" (aparece no menu) |
| `godot/export_presets.cfg` | **não existe ainda** — ao criar, preencher versão por plataforma (Windows `file_version`, macOS `short_version`/`version`, Android `version/code`+`version/name`, iOS idem) |

### Legado C/raylib + Android
| Lugar | Hoje |
|---|---|
| `CMakeLists.txt` → `project(Eldoria VERSION ...)` | `0.2.4` |
| `CMakeLists.txt` → `ELDORIA_VERSION` | `"0.2.4"` |
| `include/eldoria/config.h` → `ELDORIA_VERSION` | `"0.2.4"` |
| `android/app/build.gradle` → `versionName` / `versionCode` | `'0.2.4'` / `24` |
| `android/app/src/main/cpp/CMakeLists.txt` → `ELDORIA_VERSION` | `"0.2.4"` |
| `tools/launcher/eldoria_launcher.py` → `LAUNCHER_VERSION` | `"0.2.4"` |
| `tools/launcher/manifest.example.json` → `game.version` + URL | `"0.2.4"`, `.../v0.2.4/...` |

### Documentos
`CHANGELOG.md`, `README_BUILD_0.2.4.md`, `docs/RELEASE_NOTES_0.2.4.md`,
`docs/GRAFICOS_0.2.4.md`, `docs/NEXT_ENGINE_2.0.md`, `docs/LAUNCHER.md`,
`ROADMAP_1.0.md`, telas do jogo (menu/HUD mostram a versão via
`ELDORIA_VERSION`/`ENGINE_LABEL`). Next Engine continua **2.0**
(versionamento próprio, não vira 1.0.0 junto).

## Passo a passo da virada (quando aprovado)

1. Confirmar portão: testes reais OK + licenças OK + "pode virar 1.0.0"
   do criador (Badrezin) registrado.
2. Trocar `0.2.4` → `1.0.0` em todos os lugares da tabela acima
   (busca global por `0.2.4` no repo e revisão manual de cada hit —
   notas históricas antigas **não** mudam).
3. Android: `versionName '1.0.0'` e `versionCode` maior que o último
   enviado (ex.: 100; nunca reutilizar/diminuir).
4. Criar `docs/RELEASE_NOTES_1.0.0.md` (o que foi testado, onde, com
   quais presets — sem prometer plataforma não testada) e entrada no
   `CHANGELOG.md`.
5. Rebuild completo por plataforma + testes automáticos + smoke test
   manual abrindo cada pacote.
6. Conferir versão visível no menu/HUD de cada build e metadados dos
   executáveis (Windows file version, macOS Info.plist, AAB).
7. Tag `v1.0.0` no GitHub + release com checksums SHA-256 dos pacotes.
8. Só então enviar às lojas (`CHECKLIST_LOJAS.md`), uma de cada vez,
   começando pela itch.io.
9. Pós-lançamento: correções viram 1.0.1, 1.0.2... (Android: versionCode
   sempre subindo); conteúdo novo, 1.1.0.
