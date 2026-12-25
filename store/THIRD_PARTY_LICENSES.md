# Eldoria — licenças de terceiros e origem de assets (auditoria)

Data da auditoria: 2026-12-25 (preparação 1.0.0; nada publicado).
Método: leitura dos arquivos de licença no repo, metadados internos das
fontes (name table), `file`/hashes do áudio e cabeçalhos dos scripts
geradores em `tools/`. Complementa `docs/ASSET_ATTRIBUTION_AUDIT.md`.

> **Regra: não vender/publicar comercialmente enquanto houver item
> "PENDENTE" que vá dentro do pacote.** Resolver = documentar origem e
> permissão, ou substituir/remover o item.

## ✅ Verificado

### Godot Engine 3.5 — MIT
- Texto em `docs/GODOT_LICENSE.txt` (cópia do LICENSE.txt da Godot
  3.5.3-stable). MIT permite uso comercial, exigindo manter o aviso de
  copyright e o texto da licença.
- **Atenção:** esse arquivo hoje diz "o Eldoria NÃO usa código da Godot"
  (era verdade no legado). Agora existe projeto Godot real em `godot/`
  (Next Engine 2.0 como camada nossa sobre Godot 3.5). Antes de
  distribuir build Godot: atualizar o cabeçalho desse arquivo e incluir
  no jogo/pacote a licença da Godot **e** os créditos de terceiros que a
  Godot embute (FreeType etc.) — a Godot expõe isso via
  `Engine.get_license_text()` / `Engine.get_copyright_info()`; montar
  tela de créditos ou arquivo `LICENSES.txt` no pacote.
- Logo/nome "Godot": seguir as regras de marca da Godot (não sugerir
  endosso oficial).

### raylib 5.5 (legado C) — zlib/libpng
- `external/raylib-5.5/LICENSE`: uso comercial permitido; não
  representar como obra própria; não remover o aviso das distribuições
  de código-fonte. Incluir a licença no pacote legado (já vai nos zips).

### Fontes — SIL Open Font License 1.1 (metadados internos conferidos)
| Arquivo | Copyright (name table) | Licença declarada |
|---|---|---|
| `assets/fonts/CinzelDecorative-Bold.ttf` | © 2012 Natanael Gama, Reserved Font Name 'Cinzel' | OFL 1.1 |
| `assets/fonts/Cinzel[wght].ttf` | © 2020 The Cinzel Project Authors | OFL 1.1 |
| `assets/fonts/Marcellus-Regular.ttf` | © 2012 Brian J. Bonislawsky (Astigmatic), Reserved Font Name "Marcellus" | OFL 1.1 |
| `assets/fonts/Rajdhani-{Bold,Medium,SemiBold}.ttf` | © 2014 Indian Type Foundry | OFL 1.1 |

OFL 1.1 permite embutir e vender junto do jogo. **Falta (fácil):** o repo
não traz o **texto** da OFL nem os copyrights em arquivo — baixar o texto
oficial da OFL 1.1, salvar junto das fontes (ex.: `assets/fonts/OFL.txt`
+ copyrights acima) e incluir nos créditos do pacote. Respeitar os
Reserved Font Names (não renomear fonte modificada com esses nomes).
No projeto Godot vão `CinzelDecorative-Bold`, `Rajdhani-Bold/Medium`
(`godot/assets/fonts/`).

### Assets criados por nós na 0.2.4 (scripts no repo = evidência)
- **Texturas** `assets/textures/{grass,stone,wood,leaves,dirt_path}_024.png`
  (512×512) — geradas por `tools/textures/make_textures.py`
  ("original artwork, no external images", seeds fixas).
- **Modelos** `assets/models/eldoria_{tree,lantern,crystal,cabin}_024.glb`
  — `tools/blender/make_models.py` + `.blend` em `tools/blender/`.
- **Personagens** `assets/models/characters/{hero,npc_guardian,
  npc_villager,pet_fox}.glb` — `tools/blender/make_characters_024.py`
  + `.blend` em `tools/blender/characters/`.
- Blender/Python/Pillow/NumPy são **ferramentas** (não vão no pacote);
  a saída gerada é nossa. Guardar os scripts/fontes como prova de origem.

## ⚠️ Pendente de confirmação (bloqueia venda)

Vieram com o pacote-fonte 0.1.5, **sem folha de atribuição/licença** no
repo (ver `docs/ASSET_ATTRIBUTION_AUDIT.md`). Origem desconhecida ≠
permissão de vender.

1. **Música** — 6 temas MP3 em `assets/audio/` (`exploration`, `basalt`,
   `cobalt`, `furnace`, `realm_suite`, `ending_theme`). Sem tags de
   autor/compositor. Não sabemos se é composição própria, banco de
   áudio ou geração por IA (e sob quais termos).
2. **Vozes** — 19 cenas em `assets/audio/voice_scenes/` +
   `eldoria_opening_scene.wav` + `eldoria_ending_voice.wav` (24 kHz
   mono, cara de TTS). Sem registro de quem gerou/gravou nem dos termos
   da ferramenta/voz. Se for TTS comercial, conferir se o plano permite
   uso comercial e redistribuição dentro de jogo vendido.
3. **Efeitos sonoros** — 7 `sfx_*.wav`. Origem não documentada.
4. **Texturas antigas** — `grass_stylized`, `stone_stylized`,
   `wood_stylized`, `character_costumes_015`, `character_faces_015`,
   `material_atlas_015`, `npc_faces`, `ore_aurora`, `pet_atlas_015`
   (PNGs grandes, 0.1.5). Autor/licença desconhecidos.
5. **Modelos antigos** — chefões `eldoria_*_devbeta_021*.glb` (9 arquivos:
   ash_burrower, cobalt_sentinel, ruby_archon × base/animated/rigged) e
   `eldoria_canto_lantern_devbeta_021.glb`. Origem não documentada.
6. **Ícone e artes** — `assets/icons/Eldoria_512.png` (+ `.ico`/`.icns`),
   `android/.../drawable/eldoria_splash_art.png` e mipmaps. Autor não
   registrado; confirmar que é arte própria/autorizada antes de usar
   como identidade comercial nas lojas.
7. **Shaders** — `assets/shaders/eldoria_realistic.{vs,fs}` sem cabeçalho
   de autor/licença. Confirmar autoria própria.
8. **Marcas nas cartelas** — "Ghosted Studios", "Raycast Corp.",
   "Softman Software" (e "Next Engine") aparecem na abertura
   (`src/main.c`, `docs/HISTORIA.md`). Validar se são nomes inventados
   pelo criador ou de terceiros; se forem de terceiros, trocar. O
   `applicationId` Android `com.raycastcorp.eldoria` também carrega
   "raycastcorp" — decidir antes de publicar (trocar depois quebra
   atualização do app).
9. **Duplicidade/qualidade de áudio** — `eldoria_ending_theme.wav` é, na
   verdade, um MP3 com extensão `.wav` (hash idêntico ao `.mp3`).
   Corrigir/remover duplicado no pacote final.

## Como fechar cada pendência

Para cada item: registrar **arquivo → autor → origem (URL/ferramenta) →
data → licença/termos → atribuição exigida → evidência** (print/recibo/
termos salvos). Sem evidência: **substituir** (ex.: recompor temas,
regravar vozes com ferramenta de termos claros, gerar texturas/modelos
novos com scripts em `tools/` como já fizemos na 0.2.4) ou **remover**.
Guardar esse inventário junto do pacote 1.0.0.

## Créditos mínimos no pacote final

- Godot Engine (MIT) + terceiros embutidos da Godot
- raylib 5.5 (se o legado for distribuído)
- Fontes Cinzel Decorative / Cinzel / Marcellus / Rajdhani (OFL 1.1,
  com copyrights acima)
- Criador publicamente como **Badrezin** (nunca o nome real)
