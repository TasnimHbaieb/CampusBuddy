"""Génère les ressources PNG locales de CampusBuddy sans dépendance externe.

Usage : python tools/generate_assets.py
Le script écrit dans assets/images/ des illustrations vectorielles simples
rasterisées en PNG (RGBA) : bannière, logo, vignettes d'événements, avatar et plan.
"""

from __future__ import annotations

import math
import os
import struct
import zlib

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "images")


class Canvas:
    def __init__(self, width: int, height: int):
        self.w = width
        self.h = height
        self.px = bytearray(width * height * 4)

    def _blend(self, x: int, y: int, color, alpha: float = 1.0) -> None:
        if x < 0 or y < 0 or x >= self.w or y >= self.h or alpha <= 0:
            return
        i = (y * self.w + x) * 4
        a = max(0.0, min(1.0, alpha))
        r, g, b = color[:3]
        new_a = a + (self.px[i + 3] / 255.0) * (1.0 - a)
        if new_a <= 0:
            return
        self.px[i] = int((r * a + self.px[i] * (self.px[i + 3] / 255.0) * (1 - a)) / new_a)
        self.px[i + 1] = int((g * a + self.px[i + 1] * (self.px[i + 3] / 255.0) * (1 - a)) / new_a)
        self.px[i + 2] = int((b * a + self.px[i + 2] * (self.px[i + 3] / 255.0) * (1 - a)) / new_a)
        self.px[i + 3] = int(new_a * 255)

    def gradient(self, top, bottom, diagonal: bool = False) -> None:
        for y in range(self.h):
            for x in range(self.w):
                t = (x / max(1, self.w - 1) + y / max(1, self.h - 1)) / 2 if diagonal else y / max(1, self.h - 1)
                t = max(0.0, min(1.0, t))
                color = tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3))
                self._blend(x, y, color, 1.0)

    def rect(self, x0, y0, x1, y1, color, alpha: float = 1.0) -> None:
        for y in range(int(y0), int(y1)):
            for x in range(int(x0), int(x1)):
                self._blend(x, y, color, alpha)

    def circle(self, cx, cy, radius, color, alpha: float = 1.0) -> None:
        r2 = radius * radius
        for y in range(int(cy - radius), int(cy + radius) + 1):
            for x in range(int(cx - radius), int(cx + radius) + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                    self._blend(x, y, color, alpha)

    def ring(self, cx, cy, radius, width, color, alpha: float = 1.0) -> None:
        outer, inner = radius * radius, max(0, radius - width) ** 2
        for y in range(int(cy - radius), int(cy + radius) + 1):
            for x in range(int(cx - radius), int(cx + radius) + 1):
                d = (x - cx) ** 2 + (y - cy) ** 2
                if inner <= d <= outer:
                    self._blend(x, y, color, alpha)

    def line(self, x0, y0, x1, y1, width, color, alpha: float = 1.0) -> None:
        steps = int(max(abs(x1 - x0), abs(y1 - y0))) * 2 + 1
        for s in range(steps + 1):
            t = s / max(1, steps)
            self.circle(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, width / 2, color, alpha)

    def polygon(self, points, color, alpha: float = 1.0) -> None:
        ys = [p[1] for p in points]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            xs = []
            for i in range(len(points)):
                x0, y0 = points[i]
                x1, y1 = points[(i + 1) % len(points)]
                if (y0 <= y < y1) or (y1 <= y < y0):
                    xs.append(x0 + (y - y0) * (x1 - x0) / (y1 - y0))
            for x in sorted(set(int(v) for v in xs))[::2]:
                self._blend(x, y, color, alpha)

    def save(self, path: str) -> None:
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            row = self.px[y * self.w * 4 : (y + 1) * self.w * 4]
            raw.extend(row)

        def chunk(tag: bytes, data: bytes) -> bytes:
            return (
                struct.pack(">I", len(data))
                + tag
                + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
            )

        png = b"\x89PNG\r\n\x1a\n"
        png += chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        png += chunk(b"IEND", b"")
        with open(path, "wb") as f:
            f.write(png)
        print("generated", os.path.basename(path), self.w, "x", self.h)


def make_logo() -> None:
    c = Canvas(512, 512)
    c.gradient((79, 70, 229), (37, 99, 235), diagonal=True)
    c.circle(256, 256, 210, (255, 255, 255), 0.10)
    # Bâtiment universitaire stylisé
    c.rect(120, 270, 392, 380, (255, 255, 255))
    c.polygon([(105, 270), (256, 165), (407, 270)], (255, 255, 255))
    c.rect(232, 330, 280, 380, (79, 70, 229))
    for x in (150, 186, 326, 362):
        c.rect(x, 292, x + 22, 322, (79, 70, 229))
    c.rect(80, 392, 432, 414, (255, 255, 255), 0.85)
    # Livre ouvert
    c.polygon([(170, 432), (250, 414), (250, 470), (170, 486)], (255, 215, 120))
    c.polygon([(262, 414), (342, 432), (342, 486), (262, 470)], (255, 215, 120))
    c.line(256, 414, 256, 470, 4, (79, 70, 229))
    c.save(os.path.join(OUT_DIR, "logo.png"))


def make_banner() -> None:
    c = Canvas(1200, 600)
    c.gradient((99, 102, 241), (196, 181, 253))
    c.circle(985, 130, 70, (255, 236, 160), 0.95)
    # Collines
    c.polygon([(0, 430), (260, 330), (520, 430), (800, 320), (1200, 440), (1200, 600), (0, 600)], (67, 56, 202), 0.55)
    # Bâtiments
    for x, w, h, col in [(110, 150, 200, (255, 255, 255)), (300, 190, 260, (238, 242, 255)), (560, 160, 190, (255, 255, 255)), (780, 230, 240, (238, 242, 255))]:
        y = 470 - h
        c.rect(x, y, x + w, 470, col, 0.93)
        c.polygon([(x - 10, y), (x + w / 2, y - 55), (x + w + 10, y)], col, 0.93)
        for wx in range(int(x + 18), int(x + w - 18), 34):
            for wy in range(int(y + 22), 450, 42):
                c.rect(wx, wy, wx + 16, wy + 20, (79, 70, 229), 0.55)
    # Arbres
    for tx, ty in [(70, 470), (490, 480), (1040, 470), (1140, 490)]:
        c.rect(tx - 6, ty, tx + 6, ty + 55, (91, 33, 182), 0.9)
        c.circle(tx, ty - 10, 34, (16, 185, 129), 0.9)
    c.rect(0, 470, 1200, 600, (30, 41, 99), 0.35)
    c.save(os.path.join(OUT_DIR, "banner.png"))


def make_event(kind: str) -> None:
    palettes = {
        "study": ((37, 99, 235), (14, 165, 233)),
        "sport": ((249, 115, 22), (239, 68, 68)),
        "culture": ((124, 58, 237), (219, 39, 119)),
        "social": ((5, 150, 105), (20, 184, 166)),
    }
    top, bottom = palettes[kind]
    c = Canvas(800, 500)
    c.gradient(top, bottom, diagonal=True)
    c.circle(690, 80, 140, (255, 255, 255), 0.08)
    c.circle(90, 430, 160, (255, 255, 255), 0.07)
    if kind == "study":
        c.polygon([(170, 330), (370, 290), (370, 430), (170, 465)], (255, 255, 255), 0.92)
        c.polygon([(430, 290), (630, 330), (630, 465), (430, 430)], (255, 255, 255), 0.92)
        c.line(400, 280, 400, 450, 8, (30, 64, 175), 0.7)
        for x in (205, 240, 275):
            c.line(x, 335, x + 10, 445, 3, (30, 64, 175), 0.35)
    elif kind == "sport":
        c.ring(400, 250, 150, 16, (255, 255, 255), 0.85)
        c.line(400, 100, 400, 400, 4, (255, 255, 255), 0.5)
        c.circle(400, 250, 62, (255, 255, 255), 0.95)
        c.polygon([(400, 205), (440, 235), (425, 285), (375, 285), (360, 235)], (234, 88, 12), 0.9)
    elif kind == "culture":
        c.circle(290, 240, 105, (255, 255, 255), 0.92)
        c.circle(510, 240, 105, (255, 255, 255), 0.92)
        c.circle(262, 230, 16, (124, 58, 237))
        c.circle(318, 230, 16, (124, 58, 237))
        c.circle(482, 230, 16, (124, 58, 237))
        c.circle(538, 230, 16, (124, 58, 237))
        c.line(255, 300, 325, 285, 8, (124, 58, 237))
        c.line(475, 285, 545, 300, 8, (124, 58, 237))
        c.line(400, 120, 400, 360, 6, (255, 255, 255), 0.6)
    else:
        for cx, cy, r in [(280, 200, 52), (400, 170, 58), (530, 205, 50)]:
            c.circle(cx, cy, r, (255, 255, 255), 0.92)
            c.rect(cx - 60, cy + r, cx + 60, cy + r + 150, (255, 255, 255), 0.92)
        c.line(220, 420, 580, 420, 10, (255, 255, 255), 0.5)
    c.save(os.path.join(OUT_DIR, f"event_{kind}.png"))


def make_avatar() -> None:
    c = Canvas(400, 400)
    c.gradient((129, 140, 248), (167, 139, 250))
    c.circle(200, 200, 196, (255, 255, 255), 0.10)
    c.circle(200, 165, 72, (255, 224, 178), 1.0)
    c.polygon([(60, 400), (95, 300), (150, 270), (250, 270), (305, 300), (340, 400)], (255, 255, 255), 0.95)
    c.ring(200, 165, 80, 12, (55, 65, 81), 1.0)
    c.rect(112, 155, 130, 210, (55, 65, 81))
    c.rect(270, 155, 288, 210, (55, 65, 81))
    c.circle(176, 158, 6, (55, 65, 81))
    c.circle(224, 158, 6, (55, 65, 81))
    c.save(os.path.join(OUT_DIR, "avatar.png"))


def make_map() -> None:
    c = Canvas(1000, 600)
    c.gradient((241, 245, 249), (226, 232, 240))
    # Îlots
    for x, y, w, h in [(60, 60, 200, 130), (330, 50, 240, 150), (660, 70, 260, 120), (80, 260, 180, 250), (350, 270, 250, 220), (690, 250, 230, 240)]:
        c.rect(x, y, x + w, y + h, (203, 213, 225), 0.75)
    # Routes
    c.rect(0, 220, 1000, 250, (255, 255, 255))
    c.rect(300, 0, 330, 600, (255, 255, 255))
    c.rect(640, 0, 670, 600, (255, 255, 255))
    c.line(0, 80, 1000, 520, 14, (255, 255, 255), 0.9)
    # Espaces verts
    c.circle(160, 380, 60, (167, 243, 208), 0.9)
    c.circle(800, 170, 55, (167, 243, 208), 0.9)
    # Repère
    c.circle(470, 330, 34, (239, 68, 68))
    c.circle(470, 330, 12, (255, 255, 255))
    c.line(470, 330, 470, 285, 6, (239, 68, 68))
    c.save(os.path.join(OUT_DIR, "campus_map.png"))


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    make_logo()
    make_banner()
    for kind in ("study", "sport", "culture", "social"):
        make_event(kind)
    make_avatar()
    make_map()
