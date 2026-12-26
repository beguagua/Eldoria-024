# Eldoria — checklist por loja (preparação 1.0.0)

> Nada aqui foi executado: nenhuma conta criada, nada pago, nada enviado.
> Valores são referência pública conhecida — **confirmar na data** de
> abrir cada conta. Nenhuma loja garante aprovação.
>
> **Adulto responsável:** como o responsável pelo projeto é menor de idade,
> contas de desenvolvedor, taxas, contratos, dados fiscais/bancários e
> recebimento de vendas precisam ficar em nome do **pai ou da mãe**
> (ou responsável legal), conforme as regras de cada loja. O criador
> continua sendo o responsável pelo projeto; publicamente, publicado pela Ghosted Studios e feito pela Raycast Corp.

Ordem sugerida: **itch.io primeiro** (grátis, aprende o processo),
depois Steam e/ou Google Play, e só então Microsoft/App Store.
Checklist geral de lançamento (portão 1.0.0, licenças e virada de
versão/presets/workflows): `docs/CHECKLIST_LANCAMENTO_1.0.0.md`.

## Pré-requisitos comuns (todas as lojas)

- [ ] Testes 0.2.4 em hardware real aprovados (iMac/Windows/Android)
- [ ] Licenças pendentes resolvidas (`THIRD_PARTY_LICENSES.md`)
- [ ] Build 1.0.0 testado do início ao fim em cada plataforma anunciada
- [ ] Arte original ≥1024, screenshots finais do build (sem HUD de QA)
- [ ] Política de privacidade hospedada em URL pública (placeholders
      preenchidos pelo responsável)
- [ ] Classificação respondida com honestidade (`CLASSIFICACAO_ETARIA.md`)
- [ ] E-mail de suporte que o responsável lê de verdade

## itch.io — começar por aqui

- Custo: **grátis** p/ publicar; itch fica com uma parte das vendas
  (percentual configurável pelo criador, confirmar na data).
- [ ] Conta itch.io (responsável adulto) + página do jogo
- [ ] Upload dos zips por plataforma (Windows/macOS/Linux) ou build web
- [ ] Capa 630×500 (`store/art/itch-cover-630x500.png`, provisória),
      screenshots, descrição (`DESCRICOES_PT.md`)
- [ ] Se for vender: configurar pagamento (PayPal/Stripe) em nome do
      adulto; impostos conforme o país
- [ ] Marcar classificação/conteúdo e idioma PT-BR

## Steam

- Custo: **Steam Direct US$ 100 por jogo** (referência; confirmar na
  data). Valor pode ser recuperável conforme regras da Valve.
- [ ] Conta Steamworks do adulto responsável + dados fiscais/bancários
      e contrato (exige maioridade)
- [ ] Pagar Steam Direct e criar o app (AppID)
- [ ] Página da loja: capsules (`store/art/steam-*`), screenshots,
      descrição curta/longa, requisitos, classificação (questionário)
- [ ] Builds via **SteamPipe** (depots por plataforma: Windows/Linux/
      macOS — só as testadas), branches de teste antes do lançamento
- [ ] Revisão da Valve da página e do build (leva dias; pode pedir
      ajustes) + período mínimo de "em breve" antes de lançar
- [ ] Conquistas/cartas/nuvem: opcionais, só se implementados e testados

## Google Play (Android)

- Custo: **Play Console US$ 25, pagamento único** (referência; confirmar).
- [ ] Conta Play Console do adulto responsável + verificação de identidade
- [ ] **AAB assinado** com keystore de upload própria (guardar com
      segurança; a chave debug do repo não serve) + Play App Signing
- [ ] Target API no nível exigido na data (legado está em targetSdk 35;
      conferir exigência vigente) e teste em aparelhos reais
- [ ] **Contas pessoais novas** podem precisar de **teste fechado** com
      testadores por um período antes da produção (regra atual da Play;
      confirmar na data) — planejar semanas, não dias
- [ ] Ficha: ícone 512, feature graphic 1024×500, screenshots de celular,
      descrição curta/longa, classificação IARC, seção de segurança de
      dados ("não coleta dados" — bater com a política de privacidade)
- [ ] Decidir `applicationId` definitivo antes do 1º envio (não muda depois)

## Microsoft Store (Windows)

- Custo: conta de desenvolvedor (referência histórica: ~US$ 19 pessoa
  física / ~US$ 99 empresa, pagamento único; **confirmar na data**).
- [ ] Conta Partner Center do adulto responsável
- [ ] Pacote **MSIX** (ou instalador EXE/MSI aceito p/ jogos Win32,
      conforme regra vigente) assinado
- [ ] Ficha: logos 300/150/71/44 (`store/art/microsoft-store-logo-*`),
      hero 1920×1080, screenshots, classificação IARC, privacidade
- [ ] Certificação da Microsoft (revisão automatizada + humana)

## App Store (iOS/macOS)

- Custo: **Apple Developer Program US$ 99/ano** (referência; confirmar).
- [ ] Conta Apple Developer do adulto responsável (exige maioridade)
- [ ] **iPhone: hoje não há backend iOS no jogo Godot** — exportar p/ iOS
      na Godot 3.5 exige Mac com Xcode, assinatura e testes em aparelho;
      tratar como projeto à parte, não prometer na 1.0.0 sem isso pronto
- [ ] macOS: assinatura Developer ID + **notarização** (fora da loja) ou
      build Mac App Store com sandbox/entitlements
- [ ] Ícone 1024 sem transparência (`store/art/app-store-icon-1024.png`
      é upscale provisório — refazer de arte original), screenshots por
      tamanho de aparelho, questionário de classificação, privacidade
- [ ] Revisão da Apple (pode recusar e pedir ajustes; sem garantia)

## Resumo de custos de referência (confirmar na data)

| Loja | Custo p/ começar | Recorrente |
|---|---|---|
| itch.io | US$ 0 | % das vendas (configurável) |
| Steam | US$ 100/jogo | % das vendas (regra Valve) |
| Google Play | US$ 25 único | % das vendas |
| Microsoft Store | ~US$ 19–99 único | % das vendas |
| App Store | US$ 99 | US$ 99/ano + % das vendas |
