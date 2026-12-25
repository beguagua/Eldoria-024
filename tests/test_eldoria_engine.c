#include "eldoria/engine.h"

#include <assert.h>
#include <stdio.h>
#include <string.h>

static void test_quality_presets(void)
{
    EeQualityProfile low = ee_quality_profile(EE_QUALITY_LOW);
    EeQualityProfile medium = ee_quality_profile(EE_QUALITY_MEDIUM);
    EeQualityProfile high = ee_quality_profile(EE_QUALITY_HIGH);

    /* Baixo precisa caber no orcamento do iMac 2011. */
    assert(low.windowWidth == 960 && low.windowHeight == 540);
    assert(low.targetFps == 30);
    assert(low.msaa == 0 && !low.shaderAllowed);
    assert(ee_estimate_vram_mb(&low, 32.0f) < 256.0f);
    assert(medium.windowWidth == 1280 && medium.targetFps == 60);
    assert(high.windowWidth == 1600 && high.msaa == 4);
    assert(low.vegetationCount < medium.vegetationCount);
    assert(medium.vegetationCount < high.vegetationCount);
    assert(low.viewDistance < high.viewDistance);

    assert(ee_quality_clamp(-5) == EE_QUALITY_LOW);
    assert(ee_quality_clamp(99) == EE_QUALITY_HIGH);
    assert(ee_quality_next(EE_QUALITY_LOW) == EE_QUALITY_MEDIUM);
    assert(ee_quality_next(EE_QUALITY_HIGH) == EE_QUALITY_LOW);
    assert(strcmp(ee_quality_name(EE_QUALITY_LOW), "Baixo") == 0);
    assert(ee_fps_limit_next(30) == 60);
    assert(ee_fps_limit_next(60) == 120);
    assert(ee_fps_limit_next(120) == 30);
}

static void test_dynamic_quality(void)
{
    EeDynamicQuality dynamic;
    ee_dynamic_quality_init(&dynamic);
    assert(dynamic.scale == 1.0f);
    /* FPS baixo reduz a escala; o cooldown impede oscilacao. */
    assert(ee_dynamic_quality_update(&dynamic, 15.0f, 30.0f, 0.1f) == 0.75f);
    assert(ee_dynamic_quality_update(&dynamic, 15.0f, 30.0f, 0.1f) == 0.75f);
    assert(ee_dynamic_quality_update(&dynamic, 15.0f, 30.0f, 2.1f) == 0.5f);
    assert(ee_dynamic_quality_update(&dynamic, 10.0f, 30.0f, 2.1f) == 0.5f);
    /* Com folga, recupera devagar ate 1.0. */
    assert(ee_dynamic_quality_update(&dynamic, 30.0f, 30.0f, 2.1f) == 0.75f);
    assert(ee_dynamic_quality_update(&dynamic, 30.0f, 30.0f, 4.1f) == 1.0f);
}

static void test_frame_stats(void)
{
    EeFrameStats stats;
    ee_frame_stats_init(&stats);
    assert(ee_frame_stats_average_fps(&stats) == 0.0f);
    for (int i = 0; i < 60; i++) ee_frame_stats_push(&stats, 1.0f / 60.0f);
    float fps = ee_frame_stats_average_fps(&stats);
    assert(fps > 59.0f && fps < 61.0f);
    ee_frame_stats_push(&stats, 0.05f);
    assert(ee_frame_stats_worst_ms(&stats) > 49.0f);
}

static void test_scene_nodes(void)
{
    EeNode root, player, pet, hud;
    ee_node_init(&root, "Eldoria");
    ee_node_init(&player, "Jogador");
    ee_node_init(&pet, "Companheiro");
    ee_node_init(&hud, "HUD");
    assert(ee_node_add_child(&root, &player));
    assert(ee_node_add_child(&player, &pet));
    assert(ee_node_add_child(&root, &hud));
    assert(!ee_node_add_child(&pet, &root));  /* ciclo */
    assert(!ee_node_add_child(&root, &root)); /* ele mesmo */
    assert(ee_node_find(&root, "Companheiro") == &pet);
    assert(ee_node_find(&root, "NaoExiste") == NULL);
    assert(ee_node_count_active(&root) == 4);
    ee_node_set_active_recursive(&player, false);
    assert(ee_node_count_active(&root) == 2);
}

static int g_signalTotal;
static void on_signal(void *userData, int argument)
{
    int *total = (int *)userData;
    *total += argument;
    g_signalTotal += argument;
}

static void test_signals(void)
{
    EeSignal signal;
    int total = 0;
    g_signalTotal = 0;
    ee_signal_init(&signal);
    assert(ee_signal_connect(&signal, on_signal, &total));
    assert(ee_signal_connect(&signal, on_signal, &total));
    ee_signal_emit(&signal, 3);
    assert(total == 6 && g_signalTotal == 6);
    ee_signal_emit(NULL, 1); /* nao pode quebrar */
}

int main(void)
{
    test_quality_presets();
    test_dynamic_quality();
    test_frame_stats();
    test_scene_nodes();
    test_signals();
    puts("Eldoria Engine tests OK");
    return 0;
}
