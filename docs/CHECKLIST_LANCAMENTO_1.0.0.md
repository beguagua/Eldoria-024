# Eldoria 1.0.0 — checklist honesto de lançamento

> **Estado em 2026-12-26: preparação.** A versão completa 1.0.0 está **em
> produção** na Godot 3.5 (visual voxel). Nada foi publicado em loja,
> nenhuma conta foi criada e nada foi pago nesta preparação. **Nenhuma
> loja garante aprovação** — cada uma revisa do seu jeito e pode pedir
> ajustes ou recusar. Valores de taxas são referência pública conhecida:
> **confirmar na data** de abrir cada conta.
>
> **Adulto responsável:** como o criador é menor de idade, contas de
> desenvolvedor, taxas, contratos, dados fiscais/bancários e recebimento
> de vendas ficam em nome do **pai ou da mãe** (ou responsável legal),
> conforme as regras de cada loja. Publicamente: publicado pela **Ghosted Studios** e feito pela **Raycast Corp.** — o nome real do responsável nunca entra em material público (página,
> créditos, vídeos, metadados dos pacotes).
>
> Conteúdo limpo/cristão em valores: esperança, cuidado, coragem e
> responsabilidade; sem sangue/gore, sem palavrões, sem ocultismo
> (sem possessão, almas, fantasmas, demônios ou rituais).
>
> Documentos irmãos: `docs/RELEASE_NOTES_1.0.0.md` (notas),
> `CHANGELOG.md` (entrada 1.0.0), `store/` (descrições, requisitos,
> classificação sugerida, privacidade, licenças, artes e checklist por
> loja em `store/CHECKLIST_LOJAS.md`).

## 1. O que está pronto (verificado nesta preparação)

- [x] Bíblia narrativa completa (`docs/HISTORIA.md`): 4 dimensões (Vale
      das Lanternas, Grutas de Basalto, Fenda de Cobalto, Fornalha Rubra),
      chefões Eren/Sera/Asha, 3 finais, 5 missões secundárias sugeridas.
- [x] Base Godot 3.5 jogável (0.2.4): menu/pausa/opções, Vale das
      Lanternas voxel, quest dos 3 Cristais de Aurora, HUD vida/fôlego,
      presets Baixo/Médio/Alto, save local, easter egg da pipoca,
      Next Engine 2.0 como camada própria (autoloads).
- [x] `godot/export_presets.cfg` existe com 4 presets: Windows Desktop,
      macOS, Linux/X11 e Android (`com.badrezin.eldoria`) — ainda em
      versão 0.2.4/código 24; virada exata na seção 5 abaixo.
- [x] Workflow `.github/workflows/build-godot-024.yml` exporta os 4
      presets no GitHub Actions e guarda artifacts (não publica release).
      Na 0.2.4, exports Godot Linux/Windows/macOS já saíram verdes no CI;
      Android Godot ainda falhava/experimental. **CI verde ≠ teste real.**
- [x] Pacote de lojas em `store/`: descrições PT-BR sem spoiler do final
      (`DESCRICOES_PT.md`), requisitos (`REQUISITOS.md`), classificação
      sugerida (`CLASSIFICACAO_ETARIA.md`), política de privacidade
      offline (`POLITICA_PRIVACIDADE_PT.md`), auditoria de licenças
      (`THIRD_PARTY_LICENSES.md`), artes/ícones provisórios (`art/`,
      `icons/`) e checklist por loja (`CHECKLIST_LOJAS.md`).
- [x] Notas 1.0.0 e entrada no CHANGELOG preparadas (rascunho até o
      portão da seção 2 fechar).

## 2. Portão "pode virar 1.0.0" (antes de qualquer loja)

- [ ] Campanha completa jogável e **zerada do início ao fim** no build
      final; os 3 finais alcançáveis; missões secundárias anunciadas
      existem e completam sem travar.
- [ ] Conferir `RELEASE_NOTES_1.0.0.md`, `CHANGELOG.md` e
      `store/DESCRICOES_PT.md` item a item contra esse build; remover o
      que não entrou (pets extras, receitas, gamepad/touch, multiplayer).
- [ ] **Teste em hardware real** por plataforma anunciada, com registro
      (máquina, sistema, preset, FPS, problemas): iMac 2011 (macOS
      High Sierra, preset Baixo, caminho GLES2 se GLES3 falhar), Windows
      x86_64 comum, Linux x86_64 limpo, Android em aparelho real;
      ARM64/Apple Silicon só anunciar se testados.
- [ ] Save: migração 0.2.4 → 1.0.0 testada ou incompatibilidade
      documentada; save corrompido não trava o jogo.
- [ ] Licenças fechadas (seção 4). **Não vender com item PENDENTE no pacote.**
- [ ] Arte original ≥1024 (ideal 2048+) substituindo os upscales de
      512px; screenshots finais do build 1.0.0 por plataforma (sem HUD de
      QA); trailer só com gameplay real do build final.
- [ ] Política de privacidade com placeholders preenchidos pelo adulto
      responsável e hospedada em URL pública estável.
- [ ] Classificação respondida com honestidade por loja/IARC (quem
      classifica é a loja/órgão, não nós — ver `store/CLASSIFICACAO_ETARIA.md`:
      meta Brasil Livre, PEGI 3–7, ESRB E/E10+, App Store 4+–9+; nada garantido).
- [ ] E-mail de suporte que o responsável lê de verdade.
- [ ] Aprovação do responsável pelo projeto registrada para virar 1.0.0.
- [ ] Busca final por nome real em todo material público/repo público:
      hoje `docs/DIRECAO_DE_ARTE.md` (linhas ~141–143) ainda cita o nome
      real do criador — remover antes de tornar o repo ou
      qualquer pacote público. (Não editado nesta preparação para não
      conflitar com a frente de arte em andamento.)

## 3. O que falta por loja

Ordem sugerida: **itch.io primeiro** (grátis, aprende o processo), depois
Steam e/ou Google Play, e só então Microsoft/App Store. Detalhe completo
em `store/CHECKLIST_LOJAS.md`; resumo honesto:

### itch.io
- Custo: **grátis** p/ publicar; itch fica com parte das vendas
  (percentual configurável, confirmar na data).
- [ ] Conta do adulto responsável + página do jogo; upload dos zips por
      plataforma **testada** (Windows/macOS/Linux) e/ou Android.
- [ ] Capa 630×500 final (hoje provisória), screenshots do build,
      descrição PT-BR, classificação/conteúdo e idioma marcados.
- [ ] Se vender: pagamento (PayPal/Stripe) em nome do adulto; impostos.

### Steam
- Custo: **Steam Direct US$ 100 por jogo** (referência; confirmar na
  data; pode ser recuperável conforme regras da Valve) + % das vendas.
- [ ] Conta Steamworks do adulto responsável (maioridade, dados
      fiscais/bancários, contrato).
- [ ] Pagar Steam Direct, criar o app/AppID, página "em breve" pelo
      período mínimo exigido, capsules finais, ≥5 screenshots
      (1920×1080 recomendado), descrição curta/longa, requisitos,
      questionário de classificação.
- [ ] Builds via **SteamPipe** (depots só das plataformas testadas),
      branch de teste antes do lançamento; revisão da Valve da página e
      do build (leva dias, pode pedir ajustes).
- [ ] Conquistas/nuvem/cartas: só se implementados e testados.

### Google Play (Android)
- Custo: **Play Console US$ 25, pagamento único** (referência; confirmar)
  + % das vendas.
- [ ] Conta Play Console do adulto responsável + verificação de identidade.
- [ ] **AAB assinado** com **keystore de upload própria** (guardar com
      segurança e backup; a chave debug do CI **não** serve) + Play App
      Signing. Hoje o preset Godot exporta **APK** (`export_format=0`,
      gradle desligado) — ver seção 5.
- [ ] `applicationId` definitivo decidido antes do 1º envio (não muda
      depois): Godot usa `com.badrezin.eldoria`; o legado usa
      `com.raycastcorp.eldoria` — escolher um e padronizar (seção 5).
- [ ] Target API no nível exigido na data do envio; teste em aparelhos
      reais (touch, desempenho, tamanhos de tela).
- [ ] Contas pessoais novas podem precisar de **teste fechado** com
      testadores por um período antes da produção (regra atual da Play;
      confirmar na data) — planejar semanas, não dias.
- [ ] Ficha: ícone 512, feature graphic 1024×500, screenshots de celular,
      descrições, IARC, segurança de dados ("não coleta dados" batendo
      com a política e com as permissões reais do build).

### Microsoft Store (Windows)
- Custo: conta de desenvolvedor (referência histórica ~US$ 19 pessoa
  física / ~US$ 99 empresa, único; **confirmar na data**) + % das vendas.
- [ ] Conta Partner Center do adulto responsável.
- [ ] Pacote **MSIX** (ou instalador EXE/MSI aceito p/ jogos Win32,
      conforme regra vigente) assinado; hoje o export Godot é `.exe` +
      `.pck` soltos (embed desligado) — empacotar e testar a instalação.
- [ ] Ficha: logos 300/150/71/44, hero 1920×1080, screenshots, IARC,
      privacidade; certificação da Microsoft (automática + humana).

### App Store (iOS/macOS)
- Custo: **Apple Developer Program US$ 99/ano** (referência; confirmar)
  + % das vendas.
- [ ] Conta Apple Developer do adulto responsável (exige maioridade).
- [ ] **iPhone/iOS: hoje não há preset iOS** em `godot/export_presets.cfg`
      nem backend iOS no jogo Godot. Exportar p/ iOS na Godot 3.5 exige
      Mac com Xcode, assinatura/provisionamento e teste em aparelho —
      tratar como **projeto à parte pós-1.0.0**; não prometer na página.
- [ ] macOS: assinatura Developer ID + **notarização** (distribuição fora
      da loja) ou build Mac App Store com sandbox/entitlements. Hoje o
      preset traz `codesign=1`/`notarization=1` sem identidade
      configurada — confirmar o significado/valores na Godot 3.5 e testar
      num Mac real; sem isso, o jogador cai no "botão direito → Abrir".
- [ ] Ícone 1024 sem transparência de arte original, screenshots por
      tamanho de aparelho, questionário de classificação e privacidade.
- [ ] Revisão da Apple pode recusar/pedir ajustes; sem garantia.

## 4. Auditoria de licenças (bloqueia venda)

Fonte: `docs/ASSET_ATTRIBUTION_AUDIT.md` + `store/THIRD_PARTY_LICENSES.md`
(auditoria de 2026-12-25). Regra: **não vender/publicar comercialmente
com item PENDENTE dentro do pacote** — documentar origem/permissão ou
substituir/remover.

**Verificado:** Godot 3.5 (MIT — incluir licença + créditos de terceiros
embutidos via `Engine.get_license_text()`/`get_copyright_info()`; corrigir
o cabeçalho antigo de `docs/GODOT_LICENSE.txt`, que ainda diz que o jogo
não usa Godot); raylib 5.5 do legado (zlib/libpng, se o legado for
distribuído); fontes Cinzel/Cinzel Decorative/Marcellus/Rajdhani (OFL 1.1
pelos metadados — **falta** salvar o texto da OFL + copyrights junto das
fontes e nos créditos); texturas/modelos/personagens 0.2.4 gerados por
scripts em `tools/` (evidência de origem própria — guardar scripts/.blend).

**Pendente de confirmação (veio do pacote 0.1.5, sem folha de atribuição):**

- [ ] **Músicas** — 6 temas MP3 (exploration/basalt/cobalt/furnace/
      realm_suite/ending) sem autor/compositor registrados; não se sabe
      se é composição própria, banco de áudio ou IA e sob quais termos.
      Os mesmos temas já estão em `godot/assets/audio/` — resolver ou
      recompor antes de vender.
- [ ] **Vozes** — 19 cenas + abertura/final (cara de TTS) já em
      `godot/assets/audio/voice_scenes/` e `eldoria_opening_scene.ogg`/
      `eldoria_ending_voice.ogg`, sem registro de ferramenta/voz nem dos
      termos; se for TTS comercial, conferir se o plano permite uso
      comercial e redistribuição em jogo vendido, ou regravar.
- [ ] **Efeitos sonoros** antigos (`sfx_*`) sem origem documentada
      (os da pipoca foram gerados por script — esses estão ok).
- [ ] **Texturas e modelos antigos** 0.1.5/0.2.1 (atlas/faces/custos,
      chefões `*_devbeta_021*.glb`, lanterna antiga) sem autor/licença —
      substituir pelos voxel próprios ou documentar.
- [ ] **Ícone/arte** `Eldoria_512.png` (+ `.ico`/`.icns`, splash, mipmaps)
      sem autor registrado — confirmar arte própria/autorizada ou refazer
      (casa com a arte original ≥1024 da seção 2).
- [ ] **Shaders** legados `eldoria_realistic.{vs,fs}` sem cabeçalho de
      autor/licença — confirmar autoria própria.
- [ ] **Marcas nas cartelas** de abertura ("Ghosted Studios",
      "Raycast Corp.", "Softman Software", "Next Engine") — validar se
      são nomes inventados do criador ou de terceiros; o `applicationId`
      legado `com.raycastcorp.eldoria` carrega a mesma dúvida.
- [ ] Duplicado de áudio do legado (`eldoria_ending_theme.wav` é MP3 com
      extensão errada) — corrigir/remover no pacote final.
- [ ] Inventário final arquivo → autor → origem → data → licença →
      atribuição → evidência, guardado junto do pacote 1.0.0; créditos no
      jogo/pacote (Godot MIT + terceiros, fontes OFL, raylib se for o
      caso, publicado pela Ghosted Studios e feito pela Raycast Corp.).

## 5. Virada de versão — instruções exatas (NÃO executadas aqui)

> Esta preparação **não editou** `godot/export_presets.cfg`,
> `godot/project.godot`, scripts/cenas nem workflows (coordenador edita
> p/ evitar conflito). Abaixo, o que mudar, onde, de → para.

### 5.1 `godot/export_presets.cfg` (hoje 0.2.4)

| Preset | Campo (linha atual) | De | Para |
|---|---|---|---|
| Windows Desktop | `application/file_version` (l.28) | `"0.2.4.0"` | `"1.0.0.0"` |
| Windows Desktop | `application/product_version` (l.29) | `"0.2.4.0"` | `"1.0.0.0"` |
| Windows Desktop | `application/file_description` (l.32) | `"Eldoria 0.2.4 - Vale das Lanternas"` | `"Eldoria 1.0.0"` (ou + subtítulo da campanha) |
| macOS | `application/info` (l.68) | `"Eldoria 0.2.4 - Vale das Lanternas (Next Engine 2.0 sobre Godot 3.5)"` | `"Eldoria 1.0.0 (Next Engine 2.0 sobre Godot 3.5)"` |
| macOS | `application/short_version` (l.73) | `"0.2.4"` | `"1.0.0"` |
| macOS | `application/version` (l.74) | `"0.2.4"` | `"1.0.0"` (build number; se a loja exigir crescente, usar `100` aqui e manter `short_version="1.0.0"`) |
| Android | `version/code` (l.158) | `24` | `100` |
| Android | `version/name` (l.159) | `"0.2.4"` | `"1.0.0"` |

Conferir/ajustar junto (não é só trocar número):

- [ ] Windows: `application/company_name="Raycast Corp.";
      `application/copyright`: Ghosted Studios / Raycast Corp.
      `binary_format/embed_pck=false`: o zip precisa levar **`.exe` +
      `.pck`** juntos (ou ligar embed e retestar).
- [ ] macOS: `bundle_identifier="com.badrezin.eldoria"` ok;
      `min_macos_version_x86_64="10.13"` / `arm64="11.00"` manter só se o
      teste no iMac 2011 confirmar; `codesign=1`/`notarization=1` sem
      identidade — configurar Developer ID/notarização ou documentar a
      abertura manual; não anunciar "assinado" sem isso.
- [ ] Linux/X11: sem campos de versão no preset (normal na Godot 3.5);
      `embed_pck=false` idem Windows (binário + `.pck` no zip, executável
      com permissão +x).
- [ ] Android: `package/unique_name="com.badrezin.eldoria"` (decidir se é
      o definitivo — seção 3); `gradle_build/use_gradle_build=false` +
      `export_format=0` = **APK**, não AAB: p/ Play, ligar Gradle build,
      `export_format` p/ AAB, preencher `gradle_build/min_sdk`/
      `target_sdk` (hoje vazios = padrão do template; conferir o target
      exigido na data), keystore de **release** própria (hoje
      `package/signed=true` mas o CI assina com debug — seção 5.2),
      ícones adaptativos vazios (`adaptive_foreground/background`) —
      gerar da arte final. Permissões já estão todas `false` (inclusive
      `internet=false`), coerente com a privacidade offline — manter e
      conferir no AAB final.
- [ ] **Não há preset iOS** — criar só no projeto iOS à parte (Mac +
      Xcode + assinatura), fora da 1.0.0.

### 5.2 Workflows (`.github/workflows/`)

Recomendação: **criar `build-godot-100.yml`** copiando o
`build-godot-024.yml` (preserva o histórico da 0.2.4) e, nele:

- [ ] `name: Eldoria 0.2.4 Godot builds` → `Eldoria 1.0.0 Godot builds`
      (+ comentários do cabeçalho).
- [ ] Tag de disparo `'v0.2.4'` → `'v1.0.0'` (manter `workflow_dispatch`).
- [ ] Artifacts da matriz: `Eldoria-0.2.4-Godot-Linux-x86_64` →
      `Eldoria-1.0.0-Godot-Linux-x86_64`; idem `-Windows-x86_64`,
      `-macOS`, `-Android`. (O nome do zip segue `matrix.artifact`, então
      muda junto; conferir o passo Package/upload.)
- [ ] Android: hoje `experimental: true` + `continue-on-error` e keystore
      **debug gerada no job** (`/tmp/debug.keystore`, senhas `android`) —
      p/ loja, trocar por keystore de release via **secrets** do GitHub
      (nunca commitar keystore/senha), exportar **AAB** e só tirar o
      `continue-on-error` depois de build verde + teste em aparelho real.
- [ ] Incluir nos pacotes: `docs/RELEASE_NOTES_1.0.0.md`, licenças
      (Godot MIT + terceiros, OFL das fontes) e checksums SHA-256 dos
      zips; hoje o passo Package só zipa a pasta de saída do export.
- [ ] Conferir que `--export` está gerando build **release** (não debug)
      em cada preset e que a versão visível no menu é 1.0.0.

Legado C/raylib (`build-024.yml`): decidir se o legado é distribuído na
1.0.0 ou se a 1.0.0 é só Godot (recomendado: só Godot; legado fica como
referência). Se for distribuir, criar `build-100.yml` análogo trocando:
nome/tag `v1.0.0`, todos os `Eldoria-0.2.4-*` → `Eldoria-1.0.0-*`
(Windows x86_64/ARM64, Linux x86_64/ARM64, macOS Intel/Apple Silicon,
Android), cópias de `RELEASE_NOTES_0.2.4.md` → `RELEASE_NOTES_1.0.0.md`,
`CFBundleShortVersionString 0.2.4 → 1.0.0` e `CFBundleVersion 24 → 100`
nos dois jobs macOS, `CFBundleIdentifier com.raycastcorp.eldoria` →
padronizar com o Godot se for o caso, e o job Android (hoje
`assembleDebug`, APK de teste) → `assembleRelease`/`bundleRelease`
assinado com a keystore própria. Workflows antigos (`build-020/021/023.yml`)
são histórico — **não** renomear.

### 5.3 Demais lugares com versão (coordenador; fora do escopo desta preparação)

- [ ] `godot/project.godot` → `config/description` "Eldoria 0.2.4 - …" → 1.0.0.
- [ ] `godot/next_engine/next_events.gd` → `VERSION "0.2.4"` → `"1.0.0"` e
      `ENGINE_LABEL` idem (aparece no menu; Next Engine continua **2.0**).
- [ ] Se o legado for junto: `CMakeLists.txt` (`project(... VERSION)` e
      `ELDORIA_VERSION`), `include/eldoria/config.h`,
      `android/app/build.gradle` (`versionName '1.0.0'` / `versionCode 100`),
      `android/app/src/main/cpp/CMakeLists.txt`, launcher
      (`tools/launcher/eldoria_launcher.py` + `manifest.example.json`).
- [ ] Busca global por `0.2.4` no repo e revisão manual de cada hit —
      notas históricas (0.2.0–0.2.4) **não** mudam.
- [ ] Tag `v1.0.0` + release com SHA-256 só depois do portão da seção 2;
      correções viram 1.0.1/1.0.2 (Android: `versionCode` sempre subindo:
      101, 102…); conteúdo novo, 1.1.0.

## 6. Pós-lançamento (planejar, sem prometer)

- [ ] Canal de suporte/bugs que o responsável acompanha; página de status
      honesta por plataforma.
- [ ] Correções pequenas e frequentes (1.0.x) antes de conteúdo novo;
      nunca diminuir `versionCode`.
- [ ] iOS, localização EN/ES, gamepad e acessibilidade ampliada como
      projetos próprios, anunciados só quando testados.
