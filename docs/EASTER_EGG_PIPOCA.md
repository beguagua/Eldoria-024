# Easter egg — Pipoca Explosiva do Vale Duvidosa (0.2.4)

Um segredinho escondido no Vale das Lanternas do projeto Godot (`godot/`).
A marca **Vale Duvidosa** é fictícia, inventada para o jogo.

## Como jogar

1. **Ache o saco de milho** — encostado na porta da cabana do vale, com a
   etiqueta "VALE DUVIDOSA — milho de pipoca" e uma plaquinha ao lado.
   Chegue perto e aperte **R** para pegar um **Milho Vale Duvidosa**
   (dá para carregar até 5).
2. **Plante no canteiro** — no quintal da cabana, à esquerda da porta, tem
   um canteiro de terra com a placa "Canteiro Vale Duvidosa". Chegue perto
   e aperte **R** para plantar (gasta 1 milho).
3. **Espere crescer** — leva uns **10 segundos**: o broto sobe, as folhas
   abrem e a espiga amarela aparece. Quando estiver pronto, a planta
   brilha, solta faisquinhas e mostra **"PRONTO!"**.
4. **Colha com cuidado...** — aperte **R** perto do canteiro e a pipoca
   **EXPLODE**: pipocas branquinhas e grãozinhos amarelos voam para todo
   lado, com som de estouro, um clarão na tela, a mensagem
   **"PIPOCA EXPLOSIVA DO VALE DUVIDOSA!"** e um pulinho do herói.
   Você ganha **+3 Pipocas Explosivas**.
5. **Coma** — aperte **C** a qualquer momento para comer 1 pipoca e
   recuperar **+30 de vida** e **+45 de fôlego** (sem passar do máximo;
   se você já estiver cheio, a pipoca fica guardada).

O contador de milho/pipocas aparece no canto inferior direito da tela
depois que você descobre o easter egg. O ciclo pode repetir quantas
vezes quiser: o saco da porta nunca acaba.

> Por que **R** e **C**? Porque Q/E já giram a câmera, F é a esquiva e
> Espaço pula. **R** = interagir (pegar/plantar/colher), **C** = comer.

## Implementação

- `godot/scripts/pipoca_easter_egg.gd` — tudo do easter egg (saco, canteiro,
  planta, explosão de partículas, HUD próprio, sons), ligado como nó
  `PipocaEasterEgg` em `godot/scenes/World.tscn`. Não altera os scripts de
  gameplay existentes; usa o barramento `NextEvents` para as mensagens e
  lê/escreve `health`/`stamina` do jogador respeitando os máximos (100).
- `godot/assets/audio/sfx_pipoca.wav` — estouro da explosão (gerado por
  script, boom + chuva de estouros de pipoca).
- `godot/assets/audio/sfx_pipoca_comer.wav` — "croc croc" ao comer.

## Teste automático

Como o `NextShot`, o easter egg aceita argumentos de teste (só agem se
passados na linha de comando):

```sh
# ciclo completo com asserts (pegar -> plantar -> crescer -> explodir -> comer -> repetir)
Godot --path godot res://scenes/World.tscn -- --pipoca-test
# imprime PIPOCA_TEST_OK

# screenshots encenados
Godot --path godot res://scenes/World.tscn -- --pipoca-shot=saco     --pipoca-shot-out=/tmp/pipoca-saco.png
Godot --path godot res://scenes/World.tscn -- --pipoca-shot=canteiro --pipoca-shot-out=/tmp/pipoca-canteiro.png
Godot --path godot res://scenes/World.tscn -- --pipoca-shot=explosao --pipoca-shot-out=/tmp/pipoca-explosao.png
```
