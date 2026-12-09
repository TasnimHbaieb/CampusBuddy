"""Génère le logo CampusBuddy et toutes les icônes d'application.

Le logo reprend la palette de l'application : dégradé sarcelle, toque de
diplômé couleur sable et gland terracotta. Il est dessiné en haute résolution
puis réduit avec un rééchantillonnage Lanczos pour rester net à toutes les
tailles (barre de navigation, lanceur Android, favicon web, icône Windows).

Usage : python tools/generate_logo.py
"""

from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TEAL_LIGHT = (24, 143, 139)
TEAL = (11, 110, 110)
TEAL_DARK = (6, 62, 64)
CREAM = (251, 248, 242)
TERRACOTTA = (231, 111, 81)

# Le dessin est réalisé sur une grille de 1024 puis agrandi pour l'anticrénelage.
BASE = 1024
SUPERSAMPLE = 2
SIZE = BASE * SUPERSAMPLE


def _scaled(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
    return [(x * SUPERSAMPLE, y * SUPERSAMPLE) for x, y in points]


def _gradient(size: int) -> Image.Image:
    small = Image.new("RGB", (96, 96))
    pixels = small.load()
    for y in range(96):
        for x in range(96):
            t = (x + y) / 190.0
            pixels[x, y] = tuple(
                int(TEAL_LIGHT[i] + (TEAL_DARK[i] - TEAL_LIGHT[i]) * t)
                for i in range(3)
            )
    return small.resize((size, size), Image.LANCZOS).convert("RGBA")


def _soft_glow(size: int) -> Image.Image:
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(glow)
    draw.ellipse(
        [-size * 0.30, -size * 0.42, size * 0.78, size * 0.56],
        fill=(96, 214, 202, 70),
    )
    return glow.filter(ImageFilter.GaussianBlur(size * 0.11))


def _draw_cap(draw: ImageDraw.ImageDraw, offset: tuple[float, float] = (0, 0)) -> None:
    """Dessine la toque de diplômé dans le repère 1024, avec un décalage."""

    def move(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
        return _scaled([(x + offset[0], y + offset[1]) for x, y in points])

    def circle(cx: float, cy: float, radius: float) -> None:
        x = (cx + offset[0]) * SUPERSAMPLE
        y = (cy + offset[1]) * SUPERSAMPLE
        r = radius * SUPERSAMPLE
        draw.ellipse([x - r, y - r, x + r, y + r])

    # Plateau de la toque.
    draw.polygon(
        move([(512, 268), (808, 420), (512, 576), (216, 420)]),
        fill=CREAM,
    )
    # Légère ombre sous le plateau pour donner du relief.
    draw.polygon(
        move([(216, 420), (512, 576), (808, 420), (808, 438), (512, 596), (216, 438)]),
        fill=(5, 55, 56, 40),
    )
    # Calotte sous le plateau.
    draw.polygon(
        move([(414, 498), (610, 498), (584, 636), (440, 636)]),
        fill=CREAM,
    )
    draw.ellipse(
        [
            (440 + offset[0]) * SUPERSAMPLE,
            (596 + offset[1]) * SUPERSAMPLE,
            (584 + offset[0]) * SUPERSAMPLE,
            (686 + offset[1]) * SUPERSAMPLE,
        ],
        fill=CREAM,
    )
    # Bouton central terracotta.
    x = (512 + offset[0]) * SUPERSAMPLE
    y = (590 + offset[1]) * SUPERSAMPLE
    radius = 15 * SUPERSAMPLE
    draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=TERRACOTTA)


def _draw_tassel(draw: ImageDraw.ImageDraw, offset: tuple[float, float] = (0, 0)) -> None:
    def point(x: float, y: float) -> tuple[float, float]:
        return ((x + offset[0]) * SUPERSAMPLE, (y + offset[1]) * SUPERSAMPLE)

    def segment(
        start: tuple[float, float],
        end: tuple[float, float],
        width: float,
        color: tuple[int, int, int],
    ) -> None:
        a, b = point(*start), point(*end)
        draw.line([a, b], fill=color, width=int(width * SUPERSAMPLE))
        radius = width * SUPERSAMPLE / 2
        for x, y in (a, b):
            draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color)

    segment((808, 420), (792, 536), 19, TERRACOTTA)
    segment((792, 536), (758, 676), 19, TERRACOTTA)
    for start, end in (
        ((744, 700), (728, 762)),
        ((758, 702), (758, 772)),
        ((772, 700), (788, 758)),
    ):
        segment(start, end, 12, TERRACOTTA)
    radius = 24 * SUPERSAMPLE
    knot = point(758, 692)
    draw.ellipse(
        [knot[0] - radius, knot[1] - radius, knot[0] + radius, knot[1] + radius],
        fill=TERRACOTTA,
    )


def _draw_sparkle(draw: ImageDraw.ImageDraw) -> None:
    def star(cx: float, cy: float, outer: float, inner: float) -> None:
        points: list[tuple[float, float]] = []
        for index in range(8):
            radius = outer if index % 2 == 0 else inner
            angle = -1.5707963267948966 + index * 0.7853981633974483
            points.append(
                (
                    (cx + radius * math.cos(angle)) * SUPERSAMPLE,
                    (cy + radius * math.sin(angle)) * SUPERSAMPLE,
                )
            )
        draw.polygon(points, fill=(251, 248, 242, 210))

    star(806, 250, 34, 9)
    star(856, 306, 14, 4)


def make_logo_image() -> Image.Image:
    background = _gradient(SIZE)
    background = Image.alpha_composite(background, _soft_glow(SIZE))

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    _draw_cap(shadow_draw, offset=(0, 20))
    _draw_tassel(shadow_draw, offset=(0, 20))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18 * SUPERSAMPLE))
    shadow = shadow.point(lambda value: int(value * 0.55))
    background = Image.alpha_composite(background, shadow)

    foreground = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    foreground_draw = ImageDraw.Draw(foreground)
    _draw_cap(foreground_draw)
    _draw_tassel(foreground_draw)
    _draw_sparkle(foreground_draw)
    return Image.alpha_composite(background, foreground)


def _save(image: Image.Image, relative_path: str, size: int) -> None:
    target = os.path.join(ROOT, relative_path)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    image.resize((size, size), Image.LANCZOS).save(target)
    print("generated", relative_path, size, "x", size)


def generate_logo() -> None:
    logo = make_logo_image()

    _save(logo, "assets/images/logo.png", 512)

    android = "android/app/src/main/res"
    _save(logo, f"{android}/mipmap-mdpi/ic_launcher.png", 48)
    _save(logo, f"{android}/mipmap-hdpi/ic_launcher.png", 72)
    _save(logo, f"{android}/mipmap-xhdpi/ic_launcher.png", 96)
    _save(logo, f"{android}/mipmap-xxhdpi/ic_launcher.png", 144)
    _save(logo, f"{android}/mipmap-xxxhdpi/ic_launcher.png", 192)

    _save(logo, "web/favicon.png", 64)
    _save(logo, "web/icons/Icon-192.png", 192)
    _save(logo, "web/icons/Icon-512.png", 512)
    _save(logo, "web/icons/Icon-maskable-192.png", 192)
    _save(logo, "web/icons/Icon-maskable-512.png", 512)

    ico_path = os.path.join(ROOT, "windows/runner/resources/app_icon.ico")
    logo.save(
        ico_path,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("generated windows/runner/resources/app_icon.ico")


if __name__ == "__main__":
    generate_logo()
