/* Exemplo minimo da Next Engine 2.0 (modulo de qualidade/cenas/sinais).
 * Compilar: cc -Iinclude examples/next_engine_minimal.c src/engine.c -o exemplo
 */
#include "eldoria/engine.h"

#include <stdio.h>

static void on_quality_changed(void *userData, int preset)
{
    (void)userData;
    printf("Sinal recebido: qualidade mudou para %s\n", ee_quality_name(preset));
}

int main(void)
{
    EeQualityProfile low = ee_quality_profile(EE_QUALITY_LOW);
    printf("Next Engine %s\n", EE_ENGINE_VERSION);
    printf("Preset %s: %dx%d, limite %d FPS, VRAM estimada %.0f MB\n",
           low.name, low.windowWidth, low.windowHeight, low.targetFps,
           ee_estimate_vram_mb(&low, 32.0f));

    EeNode root, player;
    ee_node_init(&root, "Jogo");
    ee_node_init(&player, "Jogador");
    ee_node_add_child(&root, &player);
    printf("Nos ativos na cena: %d\n", ee_node_count_active(&root));

    EeSignal qualityChanged;
    ee_signal_init(&qualityChanged);
    ee_signal_connect(&qualityChanged, on_quality_changed, NULL);
    ee_signal_emit(&qualityChanged, EE_QUALITY_MEDIUM);
    return 0;
}
