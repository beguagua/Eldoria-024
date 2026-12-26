#!/usr/bin/env python3
"""Eldoria 0.2.4 - texturas de personagem 64px (pixel-art original).

Regra da direção de arte (docs/DIRECAO_DE_ARTE.md): 32px por bloco/prop,
64px por personagem. Gera rostos e frentes de roupa pintados à mão -
sombra roxo-azulada nas laterais, sem preto/branco puros - em
godot/assets/textures/char_*.png. O Blender (tools/blender/
make_voxel_models.py) aplica nos cubos e o glTF embute no .glb.

Uso: python3 tools/textures/make_character_textures.py
"""
import random
from pathlib import Path

from PIL import Image

S = 64
OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "textures"

SKIN = (238, 183, 140); SKIN_HI = (250, 205, 164); SKIN_SH = (206, 142, 118)
SKIN_AO = (168, 116, 122)
EYE = (46, 38, 74); CREAM = (250, 240, 214)
HAIR = (96, 58, 36); HAIR_HI = (138, 90, 52); HAIR_SH = (70, 44, 44)
BEARD = (238, 232, 216); BEARD_SH = (196, 190, 196)
BLUSH = (240, 130, 110); MOUTH = (150, 80, 74)
TEAL = (18, 110, 116); TEAL_SH = (16, 82, 96); GOLD = (232, 176, 74)
LEATHER = (110, 72, 44); GEM = (90, 220, 230)
ROBE = (44, 62, 140); ROBE_SH = (36, 48, 112)
DRESS = (172, 64, 52); DRESS_SH = (140, 52, 52); APRON = (244, 230, 198)
FOX = (232, 126, 52); FOX_HI = (248, 164, 84); FOX_SH = (196, 94, 58)


class C:
    def __init__(self, base):
        self.px = [[base] * S for _ in range(S)]

    def rect(self, x, y, w, h, col):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if 0 <= xx < S and 0 <= yy < S:
                    self.px[yy][xx] = col

    def shade_sides(self, sh, ao, width=7):
        for y in range(S):
            for i in range(width):
                if (y + i) % 3:
                    self.px[y][i] = sh
                    self.px[y][S - 1 - i] = sh
            self.px[y][0] = ao
            self.px[y][S - 1] = ao

    def speckle(self, rng, cols, n):
        for _ in range(n):
            self.px[rng.randrange(S)][rng.randrange(S)] = rng.choice(cols)

    def eyes(self, y=30, gap=13, lashes=False):
        for cx in (S // 2 - gap, S // 2 + gap):
            self.rect(cx - 4, y - 6, 9, 3, HAIR_SH)          # sobrancelha
            self.rect(cx - 4, y, 9, 8, CREAM)               # branco creme
            self.rect(cx - 2, y + 1, 5, 7, EYE)             # íris violeta escura
            self.rect(cx + 1, y + 1, 2, 2, CREAM)           # brilho
            if lashes:
                self.rect(cx - 5, y - 1, 2, 3, EYE)
                self.rect(cx + 4, y - 1, 2, 3, EYE)

    def img(self):
        im = Image.new("RGBA", (S, S))
        im.putdata([self.px[y][x] for y in range(S) for x in range(S)])
        return im


def hero_face(rng):
    c = C(SKIN)
    c.speckle(rng, [SKIN_HI, SKIN], 120)
    c.shade_sides(SKIN_SH, SKIN_AO)
    # franja de cabelo com dentes
    for x in range(S):
        depth = 13 + ((x * 7) % 6)
        c.rect(x, 0, 1, depth, HAIR_HI if x % 5 == 0 else HAIR)
        c.rect(x, depth, 1, 2, HAIR_SH)
    c.eyes(30)
    c.rect(30, 40, 4, 6, SKIN_SH)                            # nariz
    c.rect(26, 52, 12, 3, MOUTH)                             # boca decidida
    c.rect(26, 55, 12, 2, SKIN_SH)
    c.rect(8, 44, 8, 4, BLUSH); c.rect(S - 16, 44, 8, 4, BLUSH)
    c.rect(0, S - 4, S, 4, SKIN_SH)                          # sombra do queixo
    return c.img()


def guardian_face(rng):
    c = C(SKIN)
    c.speckle(rng, [SKIN_HI, SKIN], 80)
    c.shade_sides(SKIN_SH, SKIN_AO)
    c.eyes(26)
    for cx in (S // 2 - 13, S // 2 + 13):                    # sobrancelhas brancas grossas
        c.rect(cx - 6, 18, 13, 5, BEARD)
        c.rect(cx - 6, 23, 13, 2, BEARD_SH)
    c.rect(29, 34, 6, 8, SKIN_SH)                            # nariz grande
    # barba enorme cobrindo a metade de baixo, com fios sombreados
    for y in range(42, S):
        for x in range(S):
            c.px[y][x] = BEARD_SH if (x * 3 + y) % 13 == 0 else BEARD
    for x in range(S):
        c.rect(x, 40 + ((x * 5) % 4), 1, 3, BEARD)           # borda irregular
    c.rect(26, 46, 12, 4, BEARD_SH)                          # bigode/sombra da boca
    return c.img()


def villager_face(rng):
    c = C(SKIN)
    c.speckle(rng, [SKIN_HI, SKIN], 120)
    c.shade_sides(SKIN_SH, SKIN_AO)
    dark = (52, 38, 40)
    for x in range(S):                                      # cabelo escuro c/ franja
        depth = 12 + ((x * 5) % 5)
        c.rect(x, 0, 1, depth, dark)
    c.rect(0, 0, 7, 46, dark); c.rect(S - 7, 0, 7, 46, dark)  # laterais do cabelo
    c.eyes(30, lashes=True)
    c.rect(30, 41, 4, 5, SKIN_SH)
    for i, w in enumerate((14, 10, 6)):                      # sorriso
        c.rect(S // 2 - w // 2, 50 + i * 2, w, 2, MOUTH)
    c.rect(10, 43, 9, 5, BLUSH); c.rect(S - 19, 43, 9, 5, BLUSH)
    c.rect(0, S - 4, S, 4, SKIN_SH)
    return c.img()


def fox_face(rng):
    c = C(FOX)
    c.speckle(rng, [FOX_HI, FOX, FOX_SH], 160)
    c.shade_sides(FOX_SH, (168, 84, 66))
    c.rect(14, 42, 36, 22, CREAM)                            # focinho/bochechas creme
    c.rect(14, 42, 36, 3, (232, 210, 180))
    c.rect(28, 52, 8, 3, (120, 70, 60))  # boca sob o focinho
    c.eyes(26, gap=14)
    # marca de cristal na testa
    for i, w in enumerate((2, 6, 10, 6, 2)):
        c.rect(S // 2 - w // 2, 6 + i * 3, w, 3, GEM)
    return c.img()


def hero_tunic(rng):
    c = C(TEAL)
    c.speckle(rng, [TEAL, TEAL_SH], 100)
    c.shade_sides(TEAL_SH, (20, 62, 82), 8)
    for i in range(20):                                      # decote em V dourado
        c.rect(12 + i, 4 + i, 4, 4, GOLD)
        c.rect(S - 16 - i, 4 + i, 4, 4, GOLD)
    c.rect(28, 26, 8, 8, GEM)                                # gema de Aurora
    c.rect(30, 28, 3, 3, CREAM)
    c.rect(0, 48, S, 10, LEATHER)                            # cinto
    c.rect(0, 48, S, 2, (140, 96, 58))
    c.rect(26, 49, 12, 8, GOLD)                              # fivela
    c.rect(30, 51, 4, 4, LEATHER)
    return c.img()


def guardian_robe(rng):
    c = C(ROBE)
    c.speckle(rng, [ROBE, ROBE_SH], 100)
    c.shade_sides(ROBE_SH, (30, 38, 92), 8)
    c.rect(29, 0, 6, 48, GOLD)                               # faixa central dourada
    c.rect(29, 0, 2, 48, (250, 205, 110))
    c.rect(26, 14, 12, 10, GEM)
    c.rect(0, 48, S, 9, LEATHER)
    c.rect(27, 49, 10, 7, GOLD)
    for x in range(4, S, 10):                                # barra bordada
        c.rect(x, 60, 5, 3, GOLD)
    return c.img()


def villager_dress(rng):
    c = C(DRESS)
    c.speckle(rng, [DRESS, DRESS_SH], 100)
    c.shade_sides(DRESS_SH, (112, 44, 56), 8)
    c.rect(18, 16, 28, 42, APRON)                            # avental creme
    c.rect(18, 16, 28, 3, (252, 244, 220))
    c.rect(18, 16, 3, 42, (222, 204, 168))
    c.rect(24, 40, 16, 12, (232, 214, 178))                  # bolso
    c.rect(0, 10, S, 5, LEATHER)                             # cinto alto
    c.rect(28, 8, 8, 8, GOLD)
    return c.img()


BUILDERS = {
    "char_hero_face": hero_face, "char_guardian_face": guardian_face,
    "char_villager_face": villager_face, "char_fox_face": fox_face,
    "char_hero_tunic": hero_tunic, "char_guardian_robe": guardian_robe,
    "char_villager_dress": villager_dress,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for i, (name, fn) in enumerate(BUILDERS.items()):
        fn(random.Random(0xC0FFEE + i)).save(OUT / f"{name}.png")
        print(name + ".png 64x64")


if __name__ == "__main__":
    main()
