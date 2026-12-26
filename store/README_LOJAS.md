# Eldoria — pacote de preparação 1.0.0 para lojas

> **Isto é preparação, não lançamento.** Nada aqui foi publicado, nenhuma
> conta foi criada e nada foi pago. A versão completa **1.0.0 está em
> produção** na Godot 3.5 (visual voxel); a última versão entregue é a
> **0.2.4** (penúltima). A **1.0.0 só vira "final" depois** de:
> 1. testes da 0.2.4 em hardware real — **iMac 2011, Windows e Android**
>    (e demais plataformas que forem anunciadas);
> 2. correção dos problemas encontrados nesses testes;
> 3. **aprovação do responsável pelo projeto** para virar 1.0.0.
>
> Sem esses três passos, não anunciar "1.0.0 final" em loja nenhuma.

## O que está pronto nesta pasta (`store/`)

| Arquivo | O que é |
|---|---|
| `DESCRICOES_PT.md` | Descrição curta (155 caracteres), versão curta p/ Steam, descrição longa, recursos e "sobre o jogo" — textos honestos, sem "AAA" e sem prometer plataforma não testada |
| `REQUISITOS.md` | Mínimos e recomendados p/ Windows/macOS/Linux/Android, coerentes com i3 2ª geração / 12 GB / 6 GB RAM / 256 MB VRAM e os presets Baixo/Médio/Alto |
| `CLASSIFICACAO_ETARIA.md` | Sugestão de classificação + justificativa (quem classifica é cada loja/IARC, não nós) |
| `POLITICA_PRIVACIDADE_PT.md` | Política simples PT + resumo EN, com placeholders p/ o responsável preencher |
| `THIRD_PARTY_LICENSES.md` | Auditoria de licenças: verificado × pendente de confirmação antes de vender |
| `CHECKLIST_LOJAS.md` | Passo a passo por loja (itch.io, Steam, Google Play, Microsoft Store, App Store), custos de referência e o que exige adulto responsável |
| `PLANO_VERSAO_1.0.0.md` | Onde a versão aparece hoje e o passo a passo p/ virar 1.0.0 quando aprovado (não executado) |
| `ARTES_E_TAMANHOS.md` | Tamanhos exigidos por loja e o que já foi gerado |
| `icons/` | Ícones PNG 16/32/48/64/128/256/512/1024 a partir de `assets/icons/Eldoria_512.png` |
| `art/` | Capsules/hero/feature graphic provisórias geradas da arte existente |
| `make_store_art.py` | Script que gera `icons/` e `art/` (reproduzível) |

Cópia dos textos principais: `~/workspace/your_files/eldoria-1.0.0-lojas/`.
Notas da versão: `docs/RELEASE_NOTES_1.0.0.md`; checklist honesto de
lançamento (pronto × falta por loja, licenças e virada de versão):
`docs/CHECKLIST_LANCAMENTO_1.0.0.md`.

## O que falta (bloqueios honestos, em ordem)

1. **Testes em hardware real da 0.2.4** (iMac 2011, Windows, Android) —
   compilar no CI não é testar. Ver `ROADMAP_1.0.md`.
2. **Licenças pendentes** — origem de músicas/vozes/texturas e modelos
   antigos (pacote 0.1.5) e marcas das cartelas não está documentada.
   **Não vender antes de resolver** (ver `THIRD_PARTY_LICENSES.md`).
3. **Arte original em alta resolução** — o ícone-fonte tem só 512×512;
   o 1024 e as capsules grandes são upscale e ficam suaves/pixelados.
   Antes de publicar, produzir arte original ≥1024 (ideal 2048+).
4. **Screenshots finais do build 1.0.0** — hoje existem screenshots do
   legado C/raylib (`~/workspace/your_files/eldoria-0.2.4/screenshots/`,
   7× 1280×720 + 1× 960×540) e previews dos personagens Blender
   (`~/workspace/eldoria-work/characters-preview/`, grupo 1600×1000).
   Screenshots do projeto Godot ainda não estavam disponíveis nesta
   preparação; tirar do build final, sem HUD de QA.
5. **Contas e contratos em nome de adulto responsável** (pai/mãe) —
   ver `CHECKLIST_LOJAS.md`. Publicamente: publicado pela Ghosted Studios e feito pela Raycast Corp.;
   o nome real dele não entra em material público.
6. **Assinatura/notarização** (macOS Developer ID, Windows code signing,
   keystore Android própria) conforme a loja escolhida.
7. **Export presets do Godot** — `godot/export_presets.cfg` já existe
   (Windows/macOS/Linux/Android, ainda 0.2.4/código 24; sem preset iOS).
   Falta a virada p/ 1.0.0/`versionCode 100`, AAB assinado p/ Play e
   teste de exportação em hardware real por plataforma — instruções
   exatas em `docs/CHECKLIST_LANCAMENTO_1.0.0.md` (seção 5).

## Regras deste pacote

- Não prometer plataforma não testada em hardware real.
- Não chamar o jogo de AAA nem prometer conteúdo que não está no build.
- Valores de taxas das lojas são referência pública conhecida:
  **confirmar na data** da abertura de cada conta.
- Nenhuma loja garante aprovação; cada uma revisa do seu jeito.
