#ifndef ELDORIA_ENGINE_H
#define ELDORIA_ENGINE_H

/*
 * Next Engine 2.0
 * --------------------
 * Motor proprio do Eldoria, inspirado na arquitetura da Godot 3.5.x
 * (cenas compostas por nos, sinais entre objetos e qualidade escalavel
 * pensada para hardware antigo), implementado sobre a base atual do jogo.
 * Nao e um fork da Godot e nao usa codigo da Godot/O3DE: e uma camada
 * pequena, em C99 e sem dependencias, que o jogo e os testes usam.
 *
 * Por que Godot 3.5.x como referencia e nao O3DE? A O3DE exige APIs
 * graficas modernas (Vulkan/Metal) e nao roda num iMac 2011 (macOS ate
 * High Sierra, OpenGL antigo). A linha 3.5 da Godot, com GLES2/GLES3,
 * e a referencia viavel para o minimo de 256 MB de VRAM e 6 GB de RAM.
 */

#include <stdbool.h>
#include <stddef.h>

#define EE_ENGINE_VERSION "2.0"
#define EE_NODE_MAX_CHILDREN 16
#define EE_SIGNAL_MAX_SLOTS 8
#define EE_FRAME_STATS_CAPACITY 240

typedef enum EeQualityPreset {
    EE_QUALITY_LOW = 0,    /* iMac 2011 / 256 MB VRAM: 960x540, 30 FPS */
    EE_QUALITY_MEDIUM = 1, /* padrao: 1280x720, 60 FPS */
    EE_QUALITY_HIGH = 2    /* 1600x900, 60 FPS, MSAA e shader liberados */
} EeQualityPreset;

typedef struct EeQualityProfile {
    EeQualityPreset preset;
    const char *name;          /* "Baixo", "Medio", "Alto" */
    int windowWidth;
    int windowHeight;
    int targetFps;
    int vegetationCount;       /* arvores desenhadas no Vale */
    int particleCount;         /* particulas de atmosfera */
    float viewDistance;        /* distancia de culling (unidades do mundo) */
    int msaa;                  /* 0 ou 4 */
    bool shaderAllowed;        /* shader realista opcional */
    bool vignette;             /* vinheta leve de pos-processo */
} EeQualityProfile;

/* Retorna o perfil do preset (valores fora da faixa sao limitados). */
EeQualityProfile ee_quality_profile(int preset);
const char *ee_quality_name(int preset);
int ee_quality_clamp(int preset);
int ee_quality_next(int preset);          /* Baixo -> Medio -> Alto -> Baixo */
int ee_fps_limit_next(int fpsLimit);      /* 30 -> 60 -> 120 -> 30 */
/* Estimativa simples de VRAM (framebuffer + texturas), em MB. */
float ee_estimate_vram_mb(const EeQualityProfile *profile, float textureMb);

/* Qualidade dinamica: reduz a escala de detalhes quando o FPS cai e
 * recupera devagar quando sobra folga. Escala entre 0.5 e 1.0. */
typedef struct EeDynamicQuality {
    float scale;
    float cooldown;
} EeDynamicQuality;
void ee_dynamic_quality_init(EeDynamicQuality *dynamic);
float ee_dynamic_quality_update(EeDynamicQuality *dynamic, float fps,
                                float targetFps, float dt);

/* Estatisticas de frame (anel com os ultimos tempos de frame). */
typedef struct EeFrameStats {
    float frameMs[EE_FRAME_STATS_CAPACITY];
    int count;
    int head;
    float worstMs;
} EeFrameStats;
void ee_frame_stats_init(EeFrameStats *stats);
void ee_frame_stats_push(EeFrameStats *stats, float dtSeconds);
float ee_frame_stats_average_fps(const EeFrameStats *stats);
float ee_frame_stats_worst_ms(const EeFrameStats *stats);

/* ---- Cenas e nos (inspirado na arvore de cenas da Godot 3.5) ---- */
typedef struct EeNode {
    char name[32];
    struct EeNode *parent;
    struct EeNode *children[EE_NODE_MAX_CHILDREN];
    int childCount;
    bool active;
    void *userData;
} EeNode;
void ee_node_init(EeNode *node, const char *name);
/* Liga filho ao pai. Rejeita nulo, ele mesmo, ciclo e pai cheio. */
bool ee_node_add_child(EeNode *parent, EeNode *child);
EeNode *ee_node_find(EeNode *root, const char *name);
void ee_node_set_active_recursive(EeNode *node, bool active);
int ee_node_count_active(const EeNode *node);

/* ---- Sinais (inspirado nos sinais da Godot 3.5) ---- */
typedef void (*EeSignalFn)(void *userData, int argument);
typedef struct EeSignal {
    EeSignalFn slots[EE_SIGNAL_MAX_SLOTS];
    void *userData[EE_SIGNAL_MAX_SLOTS];
    int slotCount;
} EeSignal;
void ee_signal_init(EeSignal *signal);
bool ee_signal_connect(EeSignal *signal, EeSignalFn fn, void *userData);
void ee_signal_emit(EeSignal *signal, int argument);

#endif
