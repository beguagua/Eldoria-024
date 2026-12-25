#!/usr/bin/env python3
"""Gera ícones e artes provisórias de loja a partir de assets/icons/Eldoria_512.png.

Sem deformar: ícones são reamostrados mantendo proporção (quadrado -> quadrado);
capsules compõem fundo em degradê (cores do ícone) + ícone + título em
Cinzel Decorative (fonte do próprio repo, OFL 1.1). O 1024 é upscale do 512
e fica mais suave — substituir por arte original >=1024 antes de publicar.
Uso: python3 store/make_store_art.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "store"
ICON_SRC = ROOT / "assets/icons/Eldoria_512.png"
FONT = ROOT / "assets/fonts/CinzelDecorative-Bold.ttf"

icon = Image.open(ICON_SRC).convert("RGBA")
assert icon.size == (512, 512), icon.size

# 1) Ícones quadrados
for size in (16, 32, 48, 64, 128, 256, 512, 1024):
    out = STORE / "icons" / f"Eldoria_{size}.png"
    icon.resize((size, size), Image.LANCZOS).save(out)
    print(out.relative_to(ROOT), size)

# Tamanhos específicos de loja (quadrados)
for name, size in {
    "google-play-icon-512.png": 512,
    "app-store-icon-1024.png": 1024,
    "microsoft-store-logo-300.png": 300,
    "microsoft-store-logo-150.png": 150,
    "microsoft-store-logo-71.png": 71,
    "microsoft-store-logo-44.png": 44,
}.items():
    icon.resize((size, size), Image.LANCZOS).save(STORE / "art" / name)
    print("store/art/" + name, size)


def capsule(w, h, name, title_frac=0.16):
    """Fundo = proprio icone em cover (sem deformar, corta as bordas),
    escurecido, + titulo ELDORIA. Arte provisoria de preparacao."""
    scale = max(w / icon.width, h / icon.height)
    bg = icon.resize((round(icon.width * scale), round(icon.height * scale)),
                     Image.LANCZOS).convert("RGB")
    x, y = (bg.width - w) // 2, (bg.height - h) // 2
    img = bg.crop((x, y, x + w, y + h))
    img = Image.blend(img, Image.new("RGB", (w, h), (5, 26, 32)), 0.45)
    draw = ImageDraw.Draw(img)
    size = int(h * title_frac)
    while size > 10:
        font = ImageFont.truetype(str(FONT), size)
        if draw.textlength("ELDORIA", font=font) <= w * 0.9:
            break
        size -= 4
    ty = int(h * 0.82) if h >= 300 else h // 2
    draw.text((w // 2, ty), "ELDORIA", font=font, fill=(244, 214, 141),
              anchor="mm", stroke_width=max(1, size // 28), stroke_fill=(5, 26, 32))
    img.save(STORE / "art" / name)
    print("store/art/" + name, (w, h))


# Steam (tamanhos de referência — confirmar no Steamworks na data)
capsule(920, 430, "steam-header-capsule-920x430.png")
capsule(462, 174, "steam-small-capsule-462x174.png", 0.30)
capsule(1232, 706, "steam-main-capsule-1232x706.png")
capsule(748, 896, "steam-vertical-capsule-748x896.png")
capsule(600, 900, "steam-library-capsule-600x900.png")
capsule(3840, 1240, "steam-library-hero-3840x1240.png", 0.34)
capsule(1438, 810, "steam-page-background-1438x810.png")
# Google Play / itch.io / Microsoft Store
capsule(1024, 500, "google-play-feature-graphic-1024x500.png")
capsule(630, 500, "itch-cover-630x500.png")
capsule(1920, 1080, "microsoft-store-hero-1920x1080.png")
capsule(1080, 1080, "microsoft-store-box-art-1080x1080.png")

# Logo transparente p/ Steam library (só título, fundo transparente)
logo = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
d = ImageDraw.Draw(logo)
size = 220
while size > 10:
    font = ImageFont.truetype(str(FONT), size)
    if d.textlength("ELDORIA", font=font) <= 1180:
        break
    size -= 4
d.text((640, 360), "ELDORIA", font=font, fill=(244, 214, 141, 255),
       anchor="mm", stroke_width=3, stroke_fill=(7, 32, 38, 255))
logo.save(STORE / "art/steam-library-logo-1280x720.png")
print("store/art/steam-library-logo-1280x720.png", (1280, 720))
