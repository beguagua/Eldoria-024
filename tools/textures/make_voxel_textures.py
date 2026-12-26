#!/usr/bin/env python3
"""Eldoria 0.2.4 - texturas pixel-art voxel próprias (arte original).

Direção de arte (ver docs/DIRECAO_DE_ARTE.md): voxel estilizado moderno com
textura pixel-art "pintada à mão" - luz, sombra colorida (roxo-azulada,
nunca preto puro) e AO pintados na própria textura, sem PBR. Regra de
resolução: 32px por bloco/props (personagens: 64px, passo futuro).

Gera PNGs 32x32 tileáveis em godot/assets/textures/voxel_*.png:
    voxel_grass_top, voxel_grass_side, voxel_dirt, voxel_path,
    voxel_stone, voxel_stone_brick, voxel_log, voxel_planks,
    voxel_leaves, voxel_leaves_dark, voxel_roof, voxel_sand, voxel_water

Tileabilidade por construção: todo "pincel" (cluster de pixels) é desenhado
com coordenadas modulo 32, então o que sai por uma borda reentra na oposta.
O AO de borda é simétrico (escurece as 4 bordas igual), logo também tila e
ainda desenha a grade de blocos quando a textura repete no terreno.

Determinístico (seeds fixas). Requer Pillow.
Uso: python3 tools/textures/make_voxel_textures.py
Depois, na Godot: import com filter=nearest (flags/filter=false),
repeat=enabled e mipmaps ligados (pixel nítido de perto, sem tremular longe).
"""

import random
from pathlib import Path

from PIL import Image

S = 32
OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "textures"

# Paleta Eldoria (quente/saturada; sombras roxo-azuladas, sem preto/branco puros)
PAL = {
    "grass_hi": (122, 186, 82), "grass": (62, 140, 58), "grass_mid": (48, 116, 56),
    "grass_shadow": (52, 110, 66), "grass_ao": (44, 92, 70),
    "dirt_hi": (196, 138, 84), "dirt": (154, 102, 62), "dirt_mid": (126, 82, 54),
    "dirt_shadow": (96, 66, 62), "dirt_ao": (78, 58, 66),
    "path_hi": (226, 178, 116), "path": (196, 144, 88), "path_mid": (170, 120, 76),
    "path_shadow": (132, 96, 78),
    "stone_hi": (178, 182, 196), "stone": (132, 140, 160), "stone_mid": (104, 112, 140),
    "stone_shadow": (76, 82, 118), "stone_ao": (60, 66, 104),
    "log_hi": (170, 118, 72), "log": (128, 86, 52), "log_shadow": (92, 64, 54),
    "plank_hi": (214, 164, 102), "plank": (182, 130, 78), "plank_shadow": (138, 96, 66),
    "leaf_hi": (112, 180, 84), "leaf": (56, 132, 62), "leaf_mid": (42, 108, 60),
    "leaf_shadow": (42, 102, 72), "leaf_ao": (36, 84, 74),
    "leafd_hi": (96, 172, 92), "leafd": (52, 128, 74), "leafd_shadow": (38, 96, 76),
    "roof_hi": (232, 128, 84), "roof": (196, 92, 62), "roof_mid": (168, 74, 58),
    "roof_shadow": (128, 62, 66), "roof_ao": (104, 54, 70),
    "sand_hi": (246, 220, 158), "sand": (232, 198, 132), "sand_shadow": (196, 162, 112),
    "water_hi": (150, 224, 238), "water": (64, 160, 214), "water_mid": (46, 128, 196),
    "water_shadow": (44, 96, 172),
    "cream": (250, 240, 214), "violet": (88, 76, 130),
}


class Canvas:
    def __init__(self, base):
        self.px = [[base] * S for _ in range(S)]

    def put(self, x, y, color):
        self.px[y % S][x % S] = color

    def blob(self, rng, cx, cy, color, w=3, h=2):
        """Cluster irregular 'pincelada' - o coração do look pintado à mão."""
        for dy in range(h):
            for dx in range(w):
                if rng.random() < 0.82:
                    self.put(cx + dx, cy + dy, color)

    def scatter(self, rng, colors, n, w=3, h=2):
        for _ in range(n):
            self.blob(rng, rng.randrange(S), rng.randrange(S),
                      rng.choice(colors), rng.randint(2, w + 1), rng.randint(1, h + 1))

    def speckle(self, rng, colors, n):
        for _ in range(n):
            self.put(rng.randrange(S), rng.randrange(S), rng.choice(colors))

    def ao_border(self, color, inner=None):
        """AO pintado nas bordas: desenha a grade do bloco e tila (simétrico)."""
        for i in range(S):
            for x, y in ((i, 0), (i, S - 1), (0, i), (S - 1, i)):
                self.px[y][x] = color
        if inner:
            for i in range(1, S - 1):
                if (i * 7) % 3:  # falhado, não é moldura perfeita
                    for x, y in ((i, 1), (i, S - 2), (1, i), (S - 2, i)):
                        self.px[y][x] = inner

    def light_gradient(self, hi, shadow):
        """Luz quente de cima-esquerda, sombra roxo-azulada embaixo-direita."""
        for y in range(S):
            for x in range(S):
                t = (x + y) / (2 * (S - 1))  # 0 = canto da luz, 1 = canto da sombra
                if t < 0.16 and (x * 5 + y * 3) % 4:
                    self.px[y][x] = hi
                elif t > 0.86 and (x * 3 + y * 5) % 4:
                    self.px[y][x] = shadow

    def image(self):
        img = Image.new("RGBA", (S, S))
        img.putdata([self.px[y][x] for y in range(S) for x in range(S)])
        return img


def grass_top(rng):
    c = Canvas(PAL["grass"])
    c.scatter(rng, [PAL["grass_mid"], PAL["grass_hi"], PAL["grass"]], 46, 4, 2)
    c.scatter(rng, [PAL["grass_shadow"]], 14, 3, 2)
    # tufinhos: 2-3px verticais claros com sombra ao lado
    for _ in range(26):
        x, y = rng.randrange(S), rng.randrange(S)
        c.put(x, y, PAL["grass_hi"]); c.put(x, y - 1, PAL["grass_hi"])
        c.put(x + 1, y, PAL["grass_shadow"])
    c.speckle(rng, [PAL["cream"]], 3)
    c.light_gradient(PAL["grass_hi"], PAL["grass_ao"])
    c.ao_border(PAL["grass_ao"], PAL["grass_shadow"])
    return c.image()


def dirt_base(rng, hi="dirt_hi", base="dirt", mid="dirt_mid", shadow="dirt_shadow"):
    c = Canvas(PAL[base])
    c.scatter(rng, [PAL[mid], PAL[hi], PAL[base]], 40, 4, 2)
    c.scatter(rng, [PAL[shadow]], 16, 3, 2)
    # pedrinhas com brilho em cima e sombra embaixo (luz pintada)
    for _ in range(9):
        x, y = rng.randrange(S), rng.randrange(S)
        c.put(x, y, PAL["stone_hi"]); c.put(x + 1, y, PAL["stone"])
        c.put(x, y + 1, PAL[shadow]); c.put(x + 1, y + 1, PAL[shadow])
    c.speckle(rng, [PAL[hi], PAL[shadow]], 40)
    return c


def dirt(rng):
    c = dirt_base(rng)
    c.light_gradient(PAL["dirt_hi"], PAL["dirt_ao"])
    c.ao_border(PAL["dirt_ao"], PAL["dirt_shadow"])
    return c.image()


def grass_side(rng):
    c = dirt_base(rng)
    # franja de grama pendurada no topo, com dentes irregulares e sombra sob ela
    for x in range(S):
        depth = 5 + ((x * 11) % 5) - (2 if x % 7 == 3 else 0)
        for y in range(depth):
            c.px[y][x] = PAL["grass_hi"] if y == 0 else (
                PAL["grass"] if y < depth - 2 else PAL["grass_shadow"])
        c.px[depth][x] = PAL["dirt_ao"]  # AO sob a franja
    c.speckle(rng, [PAL["grass_hi"]], 8)
    for y in range(S):  # bordas laterais + base em AO (topo já é grama clara)
        c.px[y][0] = c.px[y][S - 1] = PAL["dirt_ao"] if y > 4 else PAL["grass_shadow"]
    for x in range(S):
        c.px[S - 1][x] = PAL["dirt_ao"]
    return c.image()


def path(rng):
    c = dirt_base(rng, "path_hi", "path", "path_mid", "path_shadow")
    # lajes/pedras do caminho pisado: elipses claras com sombra roxo-azulada
    for _ in range(7):
        x, y = rng.randrange(S), rng.randrange(S)
        c.blob(rng, x, y + 2, PAL["path_shadow"], 6, 2)
        c.blob(rng, x, y, PAL["stone_hi"], 6, 2)
        c.blob(rng, x + 1, y, PAL["cream"], 3, 1)
    c.speckle(rng, [PAL["grass_mid"]], 10)  # graminha entre as pedras
    c.light_gradient(PAL["path_hi"], PAL["dirt_ao"])
    return c.image()  # sem AO de borda: a laje ja tem espessura/bloquinhos


def stone(rng):
    c = Canvas(PAL["stone"])
    c.scatter(rng, [PAL["stone_mid"], PAL["stone_hi"], PAL["stone"]], 38, 4, 3)
    c.scatter(rng, [PAL["stone_shadow"]], 16, 3, 2)
    # rachaduras em degrau (pixel-art, não linha suave)
    for _ in range(4):
        x, y = rng.randrange(S), rng.randrange(S)
        for _ in range(7):
            c.put(x, y, PAL["stone_ao"])
            x += rng.choice((1, 1, 0)); y += rng.choice((0, 1, 1))
    c.speckle(rng, [PAL["grass_mid"]], 8)  # musgo
    c.light_gradient(PAL["stone_hi"], PAL["stone_ao"])
    c.ao_border(PAL["stone_ao"], PAL["stone_shadow"])
    return c.image()


def stone_brick(rng):
    c = Canvas(PAL["stone_mid"])  # argamassa = sombra roxo-azulada
    rows = 4
    bh = S // rows
    for r in range(rows):
        offset = (r % 2) * 8
        for bx in range(-1, 3):
            x0 = bx * 16 + offset
            for y in range(r * bh + 1, (r + 1) * bh - 1):
                for x in range(x0 + 1, x0 + 15):
                    c.put(x, y, PAL["stone"])
            for x in range(x0 + 1, x0 + 15):  # luz no topo do tijolo, sombra na base
                c.put(x, r * bh + 1, PAL["stone_hi"])
                c.put(x, (r + 1) * bh - 2, PAL["stone_shadow"])
    c.scatter(rng, [PAL["stone_hi"], PAL["stone_shadow"]], 18, 3, 1)
    c.speckle(rng, [PAL["grass_mid"]], 6)
    c.ao_border(PAL["stone_ao"])
    return c.image()


def log(rng):
    c = Canvas(PAL["log"])
    for x in range(S):  # casca em faixas verticais com luz/sombra por faixa
        phase = x % 8
        col = PAL["log_hi"] if phase == 1 else (
            PAL["log_shadow"] if phase in (6, 7) else PAL["log"])
        for y in range(S):
            c.px[y][x] = col
    c.scatter(rng, [PAL["log_shadow"], PAL["log_hi"]], 22, 2, 4)
    for _ in range(3):  # nós
        x, y = rng.randrange(S), rng.randrange(S)
        c.blob(rng, x, y, PAL["log_shadow"], 3, 3)
        c.put(x + 1, y + 1, PAL["dirt_ao"])
    c.ao_border(PAL["dirt_ao"])
    return c.image()


def planks(rng):
    c = Canvas(PAL["plank"])
    rows = 4
    bh = S // rows
    for r in range(rows):
        tone = [PAL["plank"], PAL["plank_hi"], PAL["plank"], PAL["plank_shadow"]][r]
        for y in range(r * bh, (r + 1) * bh):
            for x in range(S):
                c.px[y][x] = tone
        for x in range(S):  # luz na borda de cima, sombra/AO na de baixo
            c.px[r * bh][x] = PAL["plank_hi"]
            c.px[(r + 1) * bh - 1][x] = PAL["log_shadow"]
        joint = (r * 13 + 7) % S  # junta vertical desencontrada por tábua
        for y in range(r * bh, (r + 1) * bh):
            c.px[y][joint] = PAL["log_shadow"]
            c.px[y][(joint + 1) % S] = PAL["plank_hi"]
        for nx in (3, S - 4):  # pregos
            c.px[r * bh + bh // 2][nx] = PAL["violet"]
    c.scatter(rng, [PAL["plank_shadow"], PAL["plank_hi"]], 16, 5, 1)
    c.ao_border(PAL["log_shadow"])
    return c.image()


def leaves(rng, hi="leaf_hi", base="leaf", mid="leaf_mid", shadow="leaf_shadow", ao="leaf_ao"):
    c = Canvas(PAL[base])
    c.scatter(rng, [PAL[mid], PAL[hi], PAL[base]], 52, 4, 3)
    c.scatter(rng, [PAL[shadow]], 22, 3, 2)
    # cachos: brilho em cima-esquerda, sombra embaixo-direita (AO entre folhas)
    for _ in range(16):
        x, y = rng.randrange(S), rng.randrange(S)
        c.blob(rng, x, y, PAL[hi], 3, 2)
        c.blob(rng, x + 2, y + 2, PAL[ao], 3, 2)
    c.speckle(rng, [PAL["cream"]], 4)
    c.light_gradient(PAL[hi], PAL[ao])
    c.ao_border(PAL[ao], PAL[shadow])
    return c.image()


def roof(rng):
    c = Canvas(PAL["roof"])
    rows = 4
    bh = S // rows
    for r in range(rows):
        for y in range(r * bh, (r + 1) * bh):
            for x in range(S):
                c.px[y][x] = PAL["roof"] if (x // 8 + r) % 2 else PAL["roof_mid"]
        for x in range(S):  # telha: brilho no topo, sombra forte sob a fileira
            c.px[r * bh][x] = PAL["roof_hi"]
            c.px[(r + 1) * bh - 1][x] = PAL["roof_ao"]
            c.px[(r + 1) * bh - 2][x] = PAL["roof_shadow"]
        for x in range(0, S, 8):  # juntas verticais desencontradas
            jx = (x + (r % 2) * 4) % S
            for y in range(r * bh, (r + 1) * bh):
                c.px[y][jx] = PAL["roof_shadow"]
    c.scatter(rng, [PAL["roof_hi"]], 10, 3, 1)
    c.ao_border(PAL["roof_ao"])
    return c.image()


def sand(rng):
    c = Canvas(PAL["sand"])
    c.scatter(rng, [PAL["sand_hi"], PAL["sand"]], 30, 4, 2)
    c.scatter(rng, [PAL["sand_shadow"]], 12, 3, 1)
    c.speckle(rng, [PAL["cream"], PAL["sand_shadow"], PAL["path"]], 60)
    c.light_gradient(PAL["sand_hi"], PAL["sand_shadow"])
    c.ao_border(PAL["sand_shadow"])
    return c.image()


def water(rng):
    c = Canvas(PAL["water"])
    c.scatter(rng, [PAL["water_mid"], PAL["water"]], 34, 5, 2)
    c.scatter(rng, [PAL["water_shadow"]], 12, 4, 2)
    for _ in range(12):  # ondinhas claras em degrau
        x, y = rng.randrange(S), rng.randrange(S)
        for dx in range(rng.randint(3, 6)):
            c.put(x + dx, y + (1 if dx in (0, 5) else 0), PAL["water_hi"])
    c.speckle(rng, [PAL["cream"]], 6)
    c.ao_border(PAL["water_shadow"])
    return c.image()


BUILDERS = {
    "voxel_grass_top": grass_top,
    "voxel_grass_side": grass_side,
    "voxel_dirt": dirt,
    "voxel_path": path,
    "voxel_stone": stone,
    "voxel_stone_brick": stone_brick,
    "voxel_log": log,
    "voxel_planks": planks,
    "voxel_leaves": lambda r: leaves(r),
    "voxel_leaves_dark": lambda r: leaves(
        r, "leafd_hi", "leafd", "leafd", "leafd_shadow", "leaf_ao"),
    "voxel_roof": roof,
    "voxel_sand": sand,
    "voxel_water": water,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    imgs = {}
    for i, (name, fn) in enumerate(BUILDERS.items()):
        img = fn(random.Random(0xE1D024 + i * 977))
        img.save(OUT / f"{name}.png")
        imgs[name] = img
        # checagem numérica de tile: borda esquerda/direita devem ser vizinhas
        px = img.load()
        edge = sum(abs(px[0, y][k] - px[S - 1, y][k])
                   for y in range(S) for k in range(3)) / (S * 3)
        print(f"{name}.png 32x32  diferenca-media-borda={edge:.1f}")
    # folha de contato (nearest, 6x) para conferir a arte de uma vez
    cols = 5
    rows = (len(imgs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * S * 6, rows * S * 6), (40, 36, 60))
    for i, img in enumerate(imgs.values()):
        big = img.resize((S * 6, S * 6), Image.NEAREST)
        sheet.paste(big, ((i % cols) * S * 6, (i // cols) * S * 6))
    preview = Path(__file__).resolve().parent / "voxel_preview.png"
    sheet.save(preview)
    print("preview:", preview)


if __name__ == "__main__":
    main()
