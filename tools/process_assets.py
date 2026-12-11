#!/usr/bin/env python3
"""Slice and polish AI-generated art sheets into game-ready PNG textures and UI cards."""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ART_DIR = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
    "c7101ed5-c213-4cd7-a4cb-f9c67f804a2d"
)
ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
UI_DIR = ROOT / "assets" / "ui"


def find_latest(prefix: str) -> Path:
    matches = sorted(ART_DIR.glob(f"{prefix}_*.jpg")) + sorted(ART_DIR.glob(f"{prefix}_*.png"))
    if not matches:
        raise FileNotFoundError(f"No generated asset matching {prefix}_* in {ART_DIR}")
    return matches[-1]


def process_trenchcoat_fabric() -> None:
    src = Image.open(find_latest("tex_trenchcoat_fabric")).convert("RGB")
    tex = src.resize((512, 512), Image.Resampling.LANCZOS)
    tex = ImageEnhance.Contrast(tex).enhance(1.06)
    tex.save(TEX_DIR / "trenchcoat_fabric.png", optimize=True)

    # Cozy warm plaid inner lining for inside-coat framing (Arms / Legs view)
    lining = tex.copy()
    px = lining.load()
    for y in range(512):
        for x in range(512):
            r, g, b = px[x, y]
            r = int(r * 0.52)
            g = int(g * 0.46)
            b = int(b * 0.38)
            gx = x % 64
            gy = y % 64
            if gx in (0, 1, 30, 31) or gy in (0, 1, 30, 31):
                r = min(255, r + 44)
                g = min(255, g + 18)
                b = max(0, b - 8)
            elif (8 <= gx <= 13) or (8 <= gy <= 13):
                r = int(r * 0.78)
                g = min(255, int(g * 1.12))
                b = min(255, int(b * 1.08))
            px[x, y] = (r, g, b)
    lining.save(TEX_DIR / "trenchcoat_lining.png", optimize=True)


def build_mart_floor_texture() -> None:
    """Build a crisp stylized hand-painted 512x512 seamless checkered mart floor tile."""
    # Check if an AI-generated floor exists; otherwise craft a high-craft stylized tile
    matches = sorted(ART_DIR.glob("tex_mart_floor_*.jpg")) + sorted(ART_DIR.glob("tex_mart_floor_*.png"))
    if matches:
        img = Image.open(matches[-1]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
        img.save(TEX_DIR / "mart_floor.png", optimize=True)
        return

    size = 512
    half = size // 2
    img = Image.new("RGB", (size, size), (235, 232, 220))
    rng = random.Random(42)

    cream = (244, 240, 226)
    mint = (206, 230, 214)
    grout = (176, 182, 174)
    highlight = (252, 251, 245)

    draw = ImageDraw.Draw(img)
    for ty in range(2):
        for tx in range(2):
            x0, y0 = tx * half, ty * half
            x1, y1 = x0 + half - 1, y0 + half - 1
            base = cream if (tx + ty) % 2 == 0 else mint
            draw.rectangle([x0, y0, x1, y1], fill=base)
            # Subtle warm hand-painted terrazzo speckles
            for _ in range(180):
                sx = rng.randint(x0 + 10, x1 - 10)
                sy = rng.randint(y0 + 10, y1 - 10)
                sr = rng.randint(1, 3)
                delta = rng.randint(-10, 10)
                c = (
                    max(0, min(255, base[0] + delta)),
                    max(0, min(255, base[1] + delta)),
                    max(0, min(255, base[2] + delta)),
                )
                draw.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=c)
            # Soft diagonal glossy reflection streak
            for k in range(38, 72):
                lx0 = x0 + 16
                ly0 = y0 + k * 2
                lx1 = x0 + k * 2
                ly1 = y0 + 16
                if ly0 < y1 - 14 and lx1 < x1 - 14:
                    blend = tuple((base[i] * 4 + highlight[i]) // 5 for i in range(3))
                    draw.line([lx0, ly0, lx1, ly1], fill=blend, width=2)
            # Beveled tile border + grout
            draw.rectangle([x0, y0, x1, y1], outline=grout, width=4)
            bevel_hi = tuple(min(255, base[i] + 12) for i in range(3))
            draw.line([x0 + 4, y0 + 4, x1 - 4, y0 + 4], fill=bevel_hi, width=2)
            draw.line([x0 + 4, y0 + 4, x0 + 4, y1 - 4], fill=bevel_hi, width=2)

    img = img.filter(ImageFilter.SMOOTH)
    img.save(TEX_DIR / "mart_floor.png", optimize=True)


def process_mart_posters() -> None:
    sheet = Image.open(find_latest("sheet_mart_posters")).convert("RGB")
    w, h = sheet.size
    hw, hh = w // 2, h // 2

    quads = [
        ("poster_sale.png", (0, 0, hw, hh)),
        ("poster_no_aliens.png", (hw, 0, w, hh)),
        ("label_milk.png", (0, hh, hw, h)),
        ("label_pizza.png", (hw, hh, w, h)),
    ]

    for out_name, box in quads:
        q = sheet.crop(box)
        qw, qh = q.size
        px = q.load()
        # Trim outer white margin cleanly
        min_x, min_y, max_x, max_y = qw, qh, 0, 0
        for y in range(qh):
            for x in range(qw):
                r, g, b = px[x, y]
                if not (r > 242 and g > 242 and b > 242):
                    if x < min_x:
                        min_x = x
                    if y < min_y:
                        min_y = y
                    if x > max_x:
                        max_x = x
                    if y > max_y:
                        max_y = y
        if max_x > min_x + 32 and max_y > min_y + 32:
            q = q.crop((min_x + 2, min_y + 2, max_x - 2, max_y - 2))
        q = q.resize((384, 384), Image.Resampling.LANCZOS)
        q.save(TEX_DIR / out_name, optimize=True)

    # Stylized Fizzy Green Energy Can label texture
    can = Image.new("RGB", (256, 256), (20, 148, 96))
    draw = ImageDraw.Draw(can)
    for y in range(256):
        t = y / 255.0
        r = int(18 + 26 * math.sin(t * math.pi))
        g = int(155 + 75 * math.sin(t * math.pi))
        b = int(88 + 48 * math.sin(t * math.pi))
        draw.line([0, y, 255, y], fill=(r, g, b))
    # Bold cartoon lightning stripe
    bolt = [(146, 24), (88, 134), (132, 134), (104, 232), (174, 114), (128, 114)]
    draw.polygon(bolt, fill=(252, 234, 62), outline=(18, 42, 30))
    draw.rectangle([0, 0, 255, 22], fill=(215, 228, 232))
    draw.rectangle([0, 234, 255, 255], fill=(215, 228, 232))
    can.save(TEX_DIR / "label_energy.png", optimize=True)


def process_pocket_cards() -> None:
    sheet = Image.open(find_latest("sheet_pocket_cards")).convert("RGBA")
    w, h = sheet.size
    px = sheet.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r < 34 and g < 40 and b < 54

    # Find horizontal X spans of the 3 cards
    col_fg = []
    for x in range(w):
        fg_count = 0
        for y in range(h):
            r, g, b, _ = px[x, y]
            if not is_bg(r, g, b):
                fg_count += 1
        col_fg.append(fg_count > 25)

    spans = []
    in_span = False
    start = 0
    for x, val in enumerate(col_fg):
        if val and not in_span:
            in_span = True
            start = x
        elif not val and in_span:
            in_span = False
            if x - start > 60:
                spans.append((start, x - 1))
    if in_span and w - start > 60:
        spans.append((start, w - 1))

    if len(spans) != 3:
        # Fallback to thirds
        third = w // 3
        spans = [(0, third), (third, 2 * third), (2 * third, w - 1)]

    names = ["card_cash.png", "card_id.png", "card_ufo.png"]
    for out_name, (x0, x1) in zip(names, spans):
        # Find Y span within [x0, x1]
        min_y, max_y = h, 0
        for y in range(h):
            fg = 0
            for x in range(x0, x1 + 1):
                r, g, b, _ = px[x, y]
                if not is_bg(r, g, b):
                    fg += 1
            if fg > 20:
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
        card = sheet.crop((x0, min_y, x1 + 1, max_y + 1))
        card = card.resize((240, 336), Image.Resampling.LANCZOS)

        # Clean rounded-rectangle alpha mask so card corners are crisp in UI & 3D
        mask = Image.new("L", card.size, 0)
        mdraw = ImageDraw.Draw(mask)
        mdraw.rounded_rectangle([2, 2, card.size[0] - 3, card.size[1] - 3], radius=18, fill=255)
        card.putalpha(mask)
        card.save(UI_DIR / out_name, optimize=True)


def process_new_peak_bombanana_assets() -> None:
    # 1. Alien Demon Overlord Portrait (rounded square 320x320 PNG with alpha)
    ov = Image.open(find_latest("overlord_portrait")).convert("RGBA")
    side = min(ov.size)
    left = (ov.width - side) // 2
    top = (ov.height - side) // 2
    ov = ov.crop((left, top, left + side, top + side)).resize((320, 320), Image.Resampling.LANCZOS)
    mask = Image.new("L", ov.size, 0)
    mdraw = ImageDraw.Draw(mask)
    mdraw.rounded_rectangle([4, 4, 315, 315], radius=34, fill=255)
    ov.putalpha(mask)
    ov.save(UI_DIR / "overlord_portrait.png", optimize=True)

    # 2. Sunny 16:9 Lobby Key Art Banner (960x540 PNG with subtle rounded corners)
    ka = Image.open(find_latest("lobby_key_art")).convert("RGBA")
    ka = ka.resize((960, 540), Image.Resampling.LANCZOS)
    ka_mask = Image.new("L", ka.size, 0)
    km_draw = ImageDraw.Draw(ka_mask)
    km_draw.rounded_rectangle([2, 2, 957, 537], radius=24, fill=255)
    ka.putalpha(ka_mask)
    ka.save(UI_DIR / "lobby_key_art.png", optimize=True)

    # 3. Seamless Sunlit Mart Wallpaper Texture (512x512 RGB)
    wp = Image.open(find_latest("tex_mart_wallpaper")).convert("RGB")
    wp = wp.resize((512, 512), Image.Resampling.LANCZOS)
    wp = ImageEnhance.Brightness(wp).enhance(1.04)
    wp.save(TEX_DIR / "mart_wallpaper.png", optimize=True)

    # 4. Seamless Honey-Oak Wood Shelf Plank Texture (512x512 RGB)
    wd = Image.open(find_latest("tex_wood_shelf")).convert("RGB")
    wd = wd.resize((512, 512), Image.Resampling.LANCZOS)
    wd = ImageEnhance.Color(wd).enhance(1.08)
    wd.save(TEX_DIR / "wood_shelf.png", optimize=True)


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    process_trenchcoat_fabric()
    build_mart_floor_texture()
    process_mart_posters()
    process_pocket_cards()
    process_new_peak_bombanana_assets()
    for p in sorted((ROOT / "assets").rglob("*.png")):
        im = Image.open(p)
        print(f"{p.relative_to(ROOT)}: {im.size} {im.mode} ({p.stat().st_size} bytes)")


if __name__ == "__main__":
    main()

