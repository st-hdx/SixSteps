#!/usr/bin/env python3
"""ストア用スクリーンショットに見出し帯を載せる。

素の画面だけだと、製品ページで何のアプリか伝わらない。
**製品ページの一覧では横221pxまで縮むので、端末の中の本文は原理的に読めない。**
伝えたいことは全部この帯に書く。

    /usr/local/bin/python3.12 tools/caption_screenshots.py

入力: Screenshots/raw/<番号>-<画面>-<言語>.png (1179x2556)
出力: Screenshots/<言語>/<番号>-<画面>.png (同じ寸法)
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "Screenshots", "raw")

# ファイル名の番号で対応づける。1行が長いと縮小時に読めないので2行に割る。
CAPTIONS = {
    "ja": {
        "01": ["いま何段目かが、", "ひと目でわかる"],
        "02": ["やさしい形から、", "10段で上がっていく"],
        "03": ["セットを記録すると、", "昇段できるか教えてくれる"],
        "04": ["続けた日が、", "そのまま残る"],
    },
    "en": {
        "01": ["See which step", "you are on"],
        "02": ["Ten steps, from the", "easiest version up"],
        "03": ["Log your sets. It tells", "you when to move up"],
        "04": ["The days you trained,", "kept as they are"],
    },
}

# 和文書体で英語を組むと字間が間延びして素人くさく見えるので分ける。
FONTS = {
    "ja": "/System/Library/Fonts/Hiragino Sans GB.ttc",
    "en": "/System/Library/Fonts/HelveticaNeue.ttc",
}
FONT_INDEX = {"ja": 2, "en": 1}

# アイコンと同じ紫のグラデーション
BAND_TOP = (124, 108, 214)
BAND_BOTTOM = (82, 70, 165)
PAGE_BG = (244, 242, 250)

BAND_RATIO = 0.27          # 帯の高さ(全体比)
STATUS_BAR_RATIO = 0.058   # 撮影時の時刻とDynamic Islandを残さないため画面上端を切る
SHOT_WIDTH_RATIO = 0.84    # 帯の下に置く画面の幅(全体比)
FONT_RATIO = 0.072
LINE_GAP_RATIO = 0.018


def gradient(size, c1, c2):
    w, h = size
    img = Image.new("RGB", (1, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img.resize((w, h), Image.BILINEAR)


def rounded_shadow(shot, radius, blur, offset, alpha):
    """画面の下に柔らかい影を敷く。帯と地の境目で画面が浮いて見える。"""
    w, h = shot.size
    pad = blur * 3
    layer = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([pad, pad + offset, pad + w, pad + h + offset],
                        radius=radius, fill=(0, 0, 0, alpha))
    return layer.filter(ImageFilter.GaussianBlur(blur)), pad


def round_corners(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0], img.size[1]],
                                           radius=radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def compose(src_path, lines, lang):
    src = Image.open(src_path).convert("RGB")
    W, H = src.size

    band_h = int(H * BAND_RATIO)
    canvas = Image.new("RGB", (W, H), PAGE_BG)
    canvas.paste(gradient((W, band_h), BAND_TOP, BAND_BOTTOM), (0, 0))

    # ---- 見出し
    font_size = int(W * FONT_RATIO)
    font = ImageFont.truetype(FONTS[lang], font_size, index=FONT_INDEX[lang])
    d = ImageDraw.Draw(canvas)
    gap = int(W * LINE_GAP_RATIO)
    heights = [d.textbbox((0, 0), t, font=font)[3] for t in lines]
    total = sum(heights) + gap * (len(lines) - 1)
    y = (band_h - total) // 2
    for text, th in zip(lines, heights):
        tw = d.textbbox((0, 0), text, font=font)[2]
        d.text(((W - tw) // 2, y), text, font=font, fill=(255, 255, 255))
        y += th + gap

    # ---- 画面(ステータスバーを落としてから縮める)
    cropped = src.crop((0, int(H * STATUS_BAR_RATIO), W, H))
    shot_w = int(W * SHOT_WIDTH_RATIO)
    shot_h = int(cropped.size[1] * shot_w / cropped.size[0])
    shot = cropped.resize((shot_w, shot_h), Image.LANCZOS)

    radius = int(shot_w * 0.055)
    x = (W - shot_w) // 2
    y = band_h - int(band_h * 0.10)

    shadow, pad = rounded_shadow(shot, radius, int(W * 0.018), int(W * 0.012), 70)
    canvas.paste(shadow, (x - pad, y - pad), shadow)
    rounded = round_corners(shot, radius)
    canvas.paste(rounded, (x, y), rounded)
    return canvas


def main():
    if not os.path.isdir(RAW):
        sys.exit(f"{RAW} が無い。先に撮影して tools/extract_shots.sh で取り出すこと")

    made = 0
    for name in sorted(os.listdir(RAW)):
        m = re.match(r"(\d+)-([a-z-]+)-(ja|en)\.png$", name)
        if not m:
            continue
        number, screen, lang = m.groups()
        lines = CAPTIONS.get(lang, {}).get(number)
        if not lines:
            print(f"見出しが未定義: {name}")
            continue
        out_dir = os.path.join(ROOT, "Screenshots", lang)
        os.makedirs(out_dir, exist_ok=True)
        out = os.path.join(out_dir, f"{number}-{screen}.png")
        compose(os.path.join(RAW, name), lines, lang).save(out)
        made += 1
        print(f"{name} -> {os.path.relpath(out, ROOT)}")
    print(f"{made}枚")


if __name__ == "__main__":
    main()
