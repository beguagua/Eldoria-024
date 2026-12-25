# Next Engine 2.0

A **Next Engine** é o motor próprio reutilizável dos nossos jogos.
O **Eldoria 0.2.4** roda na **Next Engine 2.0** — e os próximos jogos
podem usar a mesma engine sem carregar código específico do Eldoria.

## O que tem na 2.0

- **Núcleo** (`include/next_engine/ne_core.h`): janela, relógio, perfis de
  qualidade, estatísticas de frame e jobs simples.
- **Física** (`include/next_engine/ne_physics.h`): corpos, colisão,
  raycast e controlador de personagem.
- **Render** (`include/next_engine/ne_render.h`): camada de desenho sobre
  a raylib 5.5.
- **Cenas, nós e sinais** (`include/eldoria/engine.h`, módulo `ee_*` da
  Next Engine 2.0): árvore de cena, sinais entre objetos, presets de
  qualidade Baixo/Médio/Alto, qualidade dinâmica que reduz detalhe para
  manter o FPS, estatísticas de frame e estimativa de VRAM. Este módulo
  não depende da raylib e é testado isolado (`tests/test_eldoria_engine.c`).

A arquitetura foi inspirada no estudo do código-fonte da **Godot 3.5.3**
(cenas/nós, sinais, renderização GLES2/GLES3 para hardware antigo).
Nenhum código da Godot foi copiado; detalhes e licença MIT em
`docs/ELDORIA_ENGINE.md` e `docs/GODOT_LICENSE.txt`. A O3DE foi descartada
por exigir Vulkan/Metal modernos, que um iMac 2011 não tem.

## Reutilizar em outro jogo

1. Copie `include/next_engine/`, `include/eldoria/engine.h`,
   `src/next_engine/` e `src/engine.c` para o projeto novo.
2. Compile como biblioteca estática (veja o alvo `next_engine` no
   `CMakeLists.txt` do Eldoria) e ligue no seu executável.
3. Comece pelo exemplo mínimo em `examples/next_engine_minimal.c`.

## Exemplo mínimo

```c
#include "eldoria/engine.h"
#include <stdio.h>

int main(void) {
    EeQualityProfile profile = ee_quality_profile(EE_QUALITY_LOW);
    printf("Next Engine %s - preset %s: %dx%d, %d FPS\n",
           EE_ENGINE_VERSION, profile.name,
           profile.windowWidth, profile.windowHeight, profile.targetFps);
    return 0;
}
```

## Plataformas

Windows, Linux e macOS, em x86_64 e ARM64 (builds pelo GitHub Actions,
workflow `build-024.yml`). O preset Baixo é calibrado para o mínimo:
256 MB de VRAM e 6 GB de RAM (ex.: iMac 2011).
