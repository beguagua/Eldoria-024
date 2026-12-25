# Roadmap — Eldoria 1.0

A 0.2.4 é a penúltima versão. A 1.0 é a versão final: o mesmo jogo, mas **testado de verdade** em cada plataforma que promete, assinado, balanceado e completo. Este documento lista o que falta, em ordem de importância. Nada aqui é promessa de data.

## 1. Teste em hardware real (o mais importante)

Compilar no CI não é testar. Antes da 1.0, cada pacote precisa abrir e jogar bem num computador de verdade:

- [ ] **iMac 2011 (macOS High Sierra)** com o pacote macOS Intel e preset Baixo: abre, som funciona, FPS aceitável, sem travar nas quatro dimensões.
- [ ] **Windows x86_64** num PC comum (não só no runner): instalação, antivírus/SmartScreen, controle e teclado.
- [ ] **Windows ARM64** num aparelho ARM real (ex.: notebook Snapdragon): o job hoje é `continue-on-error` justamente por nunca ter sido validado.
- [ ] **Linux x86_64** fora do ambiente de desenvolvimento (distro limpa, X11 e Wayland/XWayland).
- [ ] **Linux ARM64** em hardware real (ex.: Raspberry Pi 4/5 64-bit): desempenho no preset Baixo e drivers de vídeo.
- [ ] **macOS Apple Silicon** (M1 ou mais novo) com o pacote arm64.
- [ ] Registrar resultado de cada teste (máquina, sistema, preset, FPS, problemas) num arquivo de QA no repo.

## 2. Assinatura e distribuição

- [ ] **macOS**: assinar o `.app` com Developer ID e **notarizar** na Apple, para abrir sem o aviso de "desenvolvedor não identificado" (hoje o passo a passo manual nas notas da 0.2.4 contorna isso).
- [ ] **Windows**: assinar o executável (certificado de code signing) para reduzir alertas do SmartScreen.
- [ ] Decidir o canal da 1.0 (GitHub Releases, itch.io ou outro) e automatizar a publicação dos zips a partir da tag, com checksums (SHA-256) publicados.
- [ ] Ícone final do jogo em todos os pacotes (`.app`, `.exe`, Linux) e metadados de versão consistentes.
- [ ] Revisar licenças de todos os assets e marcas citadas antes de qualquer lançamento público/comercial.

## 3. Jogo completo e balanceamento

- [ ] Fechar o conteúdo prometido pela história (`docs/HISTORIA.md`): missões, diálogos e finais que ainda são proposta, não jogo.
- [ ] Balancear combate: dano, stamina da esquiva, combos, fase enfurecida dos chefes e curva de XP/níveis com testes jogando do início ao fim.
- [ ] Dificuldade selecionável ou ajustes equivalentes, sem quebrar o preset de qualidade.
- [ ] Tutorial/primeiros minutos claros para quem nunca jogou.
- [ ] Save robusto: múltiplos slots, backup automático e recuperação se o arquivo corromper; testar migração de save da 0.2.4 para a 1.0.
- [ ] (Opcional, só se sobrar fôlego) Save em nuvem — exige conta/servidor e política de privacidade; não bloquear a 1.0 por isso.

## 4. Qualidade e desempenho

- [ ] Medir FPS e uso de memória nos três presets (Baixo/Médio/Alto) nas máquinas de teste e ajustar os valores de referência.
- [ ] Garantir que o preset Baixo segura ~30 FPS no iMac 2011 nas cenas mais pesadas (Fornalha Rubra).
- [ ] Corrigir vazamentos e travamentos encontrados nos testes; rodar os testes automáticos (`ctest`) em todos os jobs do CI onde for viável, não só no Linux.
- [ ] Remover o `continue-on-error` do job Windows ARM64 depois do primeiro build verde + teste real.
- [ ] Plano B para o runner `macos-15-intel` quando ele sair de linha (cross-compile x86_64 a partir do runner Apple Silicon mantendo deployment 10.13).

## 5. Acessibilidade e localização

- [ ] Remapeamento de teclas e suporte a controle (gamepad) testado.
- [ ] Opções de acessibilidade: tamanho de texto, contraste, reduzir tremida de tela/flashes, legendas para sons importantes.
- [ ] Localização: separar textos do código e traduzir pelo menos PT-BR (original) e EN; revisar se cabe ES.
- [ ] Menu de opções completo (áudio, qualidade, tela cheia/janela, resolução) persistindo entre sessões.

## 6. Mobile (decisão, não obrigação)

- [ ] Decidir se Android/iOS voltam na 1.0 ou ficam para depois. Se voltarem: keystore de upload próprio (Android), assinatura/notarização e revisão da App Store (iOS), testes em aparelhos reais e controles touch revisados.

## Critério de "pronto" da 1.0

A 1.0 só sai quando: todos os pacotes anunciados foram testados em hardware real, o jogo pode ser zerado do início ao fim sem travar, os pacotes estão assinados (ou a falta de assinatura está documentada e aceita) e as notas de versão descrevem exatamente o que foi testado — sem prometer plataforma que ninguém abriu.

## Next Engine e Launcher (pós-0.2.4)

- [ ] Next Engine 2.0: separar a engine em repositório/pacote próprio para
      reutilizar em outros jogos, com versionamento independente.
- [ ] Eldoria Launcher: hospedar o pacote + manifest oficiais (GitHub
      Releases/Cloudflare), testar em Windows (x86_64 e ARM64) e macOS
      reais, incluindo download autorizado do CMake no Windows.
- [ ] Gráficos: shadow mapping de verdade no preset Alto (hoje sombras
      blob), fog por shader opcional, mais modelos Blender e animações.
