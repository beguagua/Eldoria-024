/* Next Engine 2.0 - ver include/eldoria/engine.h */
#include "eldoria/engine.h"

#include <string.h>

int ee_quality_clamp(int preset)
{
    if (preset < EE_QUALITY_LOW) return EE_QUALITY_LOW;
    if (preset > EE_QUALITY_HIGH) return EE_QUALITY_HIGH;
    return preset;
}

EeQualityProfile ee_quality_profile(int preset)
{
    EeQualityProfile profile;
    memset(&profile, 0, sizeof(profile));
    profile.preset = (EeQualityPreset)ee_quality_clamp(preset);
    switch (profile.preset) {
    case EE_QUALITY_LOW:
        /* Orcamento: 256 MB de VRAM e 6 GB de RAM (iMac 2011). */
        profile.name = "Baixo";
        profile.windowWidth = 960;
        profile.windowHeight = 540;
        profile.targetFps = 30;
        profile.vegetationCount = 18;
        profile.particleCount = 24;
        profile.viewDistance = 34.0f;
        profile.msaa = 0;
        profile.shaderAllowed = false;
        profile.vignette = false;
        break;
    case EE_QUALITY_HIGH:
        profile.name = "Alto";
        profile.windowWidth = 1600;
        profile.windowHeight = 900;
        profile.targetFps = 60;
        profile.vegetationCount = 54;
        profile.particleCount = 72;
        profile.viewDistance = 80.0f;
        profile.msaa = 4;
        profile.shaderAllowed = true;
        profile.vignette = true;
        break;
    case EE_QUALITY_MEDIUM:
    default:
        profile.name = "Medio";
        profile.windowWidth = 1280;
        profile.windowHeight = 720;
        profile.targetFps = 60;
        profile.vegetationCount = 34;
        profile.particleCount = 48;
        profile.viewDistance = 55.0f;
        profile.msaa = 0;
        profile.shaderAllowed = true;
        profile.vignette = true;
        break;
    }
    return profile;
}

const char *ee_quality_name(int preset)
{
    return ee_quality_profile(preset).name;
}

int ee_quality_next(int preset)
{
    return (ee_quality_clamp(preset) + 1) % 3;
}

int ee_fps_limit_next(int fpsLimit)
{
    if (fpsLimit < 60) return 60;
    if (fpsLimit < 120) return 120;
    return 30;
}

float ee_estimate_vram_mb(const EeQualityProfile *profile, float textureMb)
{
    if (profile == NULL) return textureMb;
    /* Cor + profundidade, com o custo extra do MSAA quando ligado. */
    float pixels = (float)profile->windowWidth * (float)profile->windowHeight;
    float buffers = pixels * 8.0f / (1024.0f * 1024.0f);
    if (profile->msaa > 1) buffers *= (float)profile->msaa * 0.75f;
    return buffers + textureMb;
}

void ee_dynamic_quality_init(EeDynamicQuality *dynamic)
{
    if (dynamic == NULL) return;
    dynamic->scale = 1.0f;
    dynamic->cooldown = 0.0f;
}

float ee_dynamic_quality_update(EeDynamicQuality *dynamic, float fps,
                                float targetFps, float dt)
{
    if (dynamic == NULL) return 1.0f;
    if (dt < 0.0f) dt = 0.0f;
    dynamic->cooldown -= dt;
    if (dynamic->cooldown > 0.0f || targetFps <= 0.0f) return dynamic->scale;
    if (fps > 0.0f && fps < targetFps * 0.8f && dynamic->scale > 0.5f) {
        dynamic->scale -= 0.25f;
        if (dynamic->scale < 0.5f) dynamic->scale = 0.5f;
        dynamic->cooldown = 2.0f;
    } else if (fps >= targetFps * 0.98f && dynamic->scale < 1.0f) {
        dynamic->scale += 0.25f;
        if (dynamic->scale > 1.0f) dynamic->scale = 1.0f;
        dynamic->cooldown = 4.0f;
    }
    return dynamic->scale;
}

void ee_frame_stats_init(EeFrameStats *stats)
{
    if (stats == NULL) return;
    memset(stats, 0, sizeof(*stats));
}

void ee_frame_stats_push(EeFrameStats *stats, float dtSeconds)
{
    if (stats == NULL || dtSeconds <= 0.0f) return;
    float ms = dtSeconds * 1000.0f;
    if (ms > 100.0f) return; /* ignora carregamento/pausa do sistema */
    stats->frameMs[stats->head] = ms;
    stats->head = (stats->head + 1) % EE_FRAME_STATS_CAPACITY;
    if (stats->count < EE_FRAME_STATS_CAPACITY) stats->count++;
    if (ms > stats->worstMs) stats->worstMs = ms;
}

float ee_frame_stats_average_fps(const EeFrameStats *stats)
{
    if (stats == NULL || stats->count == 0) return 0.0f;
    float total = 0.0f;
    for (int i = 0; i < stats->count; i++) total += stats->frameMs[i];
    float averageMs = total / (float)stats->count;
    return averageMs > 0.0f ? 1000.0f / averageMs : 0.0f;
}

float ee_frame_stats_worst_ms(const EeFrameStats *stats)
{
    return stats == NULL ? 0.0f : stats->worstMs;
}

void ee_node_init(EeNode *node, const char *name)
{
    if (node == NULL) return;
    memset(node, 0, sizeof(*node));
    if (name != NULL) {
        size_t length = strlen(name);
        if (length >= sizeof(node->name)) length = sizeof(node->name) - 1;
        memcpy(node->name, name, length);
        node->name[length] = '\0';
    }
    node->active = true;
}

bool ee_node_add_child(EeNode *parent, EeNode *child)
{
    if (parent == NULL || child == NULL || parent == child) return false;
    if (parent->childCount >= EE_NODE_MAX_CHILDREN) return false;
    /* Rejeita ciclo: o filho nao pode ser ancestral do pai. */
    for (EeNode *cursor = parent; cursor != NULL; cursor = cursor->parent) {
        if (cursor == child) return false;
    }
    parent->children[parent->childCount++] = child;
    child->parent = parent;
    return true;
}

EeNode *ee_node_find(EeNode *root, const char *name)
{
    if (root == NULL || name == NULL) return NULL;
    if (strcmp(root->name, name) == 0) return root;
    for (int i = 0; i < root->childCount; i++) {
        EeNode *found = ee_node_find(root->children[i], name);
        if (found != NULL) return found;
    }
    return NULL;
}

void ee_node_set_active_recursive(EeNode *node, bool active)
{
    if (node == NULL) return;
    node->active = active;
    for (int i = 0; i < node->childCount; i++) {
        ee_node_set_active_recursive(node->children[i], active);
    }
}

int ee_node_count_active(const EeNode *node)
{
    if (node == NULL || !node->active) return 0;
    int total = 1;
    for (int i = 0; i < node->childCount; i++) {
        total += ee_node_count_active(node->children[i]);
    }
    return total;
}

void ee_signal_init(EeSignal *signal)
{
    if (signal == NULL) return;
    memset(signal, 0, sizeof(*signal));
}

bool ee_signal_connect(EeSignal *signal, EeSignalFn fn, void *userData)
{
    if (signal == NULL || fn == NULL) return false;
    if (signal->slotCount >= EE_SIGNAL_MAX_SLOTS) return false;
    signal->slots[signal->slotCount] = fn;
    signal->userData[signal->slotCount] = userData;
    signal->slotCount++;
    return true;
}

void ee_signal_emit(EeSignal *signal, int argument)
{
    if (signal == NULL) return;
    for (int i = 0; i < signal->slotCount; i++) {
        signal->slots[i](signal->userData[i], argument);
    }
}
