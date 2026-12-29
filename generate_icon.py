#!/usr/bin/env python3
"""SixSteps のアプリアイコンを作る。

図柄は「10段を上がっていく階段」。手前の段ほど濃く、先の段は薄くして
「まだ上がある」ことを出す。6種目ぶんの列にはしない(ホーム画面サイズで潰れる)。

    /usr/local/bin/python3.12 generate_icon.py
"""

import json
import os
from PIL import Image, ImageDraw

# 現行のiPhoneに実在するスロットだけ。iPad用や@1xを混ぜると
# 「unassigned children」警告になる。
SIZES = [
    (20, 2), (20, 3),
    (29, 2), (29, 3),
    (40, 2), (40, 3),
    (60, 2), (60, 3),
    (1024, 1),
]

BG_TOP_LEFT     = (124, 108, 214)   # 明るい紫(アプリのアクセント寄り)
BG_BOTTOM_RIGHT = (62, 52, 128)     # 暗い紫

STEPS = 5           # 描く段の数。10段そのままだと小さいサイズで潰れる
BAR = (255, 255, 255)


def diagonal_gradient(size, c1, c2):
    small = 48
    grad = Image.new("RGB", (small, small))
    px = grad.load()
    for y in range(small):
        for x in range(small):
            t = (x + y) / (2 * (small - 1))
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return grad.resize((size, size), Image.BILINEAR)


def generate_icon(size: int) -> Image.Image:
    SCALE = 2
    W = size * SCALE

    # 角丸にせず、アルファも持たせない:
    # 1024pxに透明部分があるとASCが弾き、角丸はiOSが自動で付ける
    img = diagonal_gradient(W, BG_TOP_LEFT, BG_BOTTOM_RIGHT)
    overlay = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    margin = W * 0.18
    inner = W - margin * 2
    gap = inner * 0.055
    bar_w = (inner - gap * (STEPS - 1)) / STEPS
    base = W - margin                      # 段の足元(共通)
    radius = max(1, int(bar_w * 0.22))

    for i in range(STEPS):
        # 左から右へ 1/5, 2/5, ... と高くなる
        height = inner * (0.22 + 0.78 * (i + 1) / STEPS)
        x0 = margin + i * (bar_w + gap)
        y0 = base - height
        # 先の段ほど薄い = これから上がるところ
        alpha = 255 if i <= 2 else (150 if i == 3 else 85)
        d.rounded_rectangle([x0, y0, x0 + bar_w, base],
                            radius=radius, fill=BAR + (alpha,))

    img = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    return img.resize((size, size), Image.LANCZOS)


def main():
    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                           "SixSteps", "Assets.xcassets", "AppIcon.appiconset")
    os.makedirs(out_dir, exist_ok=True)

    # 前のアイコンが残ったままだと、差し替えたつもりで古い絵が出る
    for name in os.listdir(out_dir):
        if name.endswith(".png"):
            os.remove(os.path.join(out_dir, name))

    generated = {}
    images = []
    for base, scale in SIZES:
        pixel_size = base * scale
        filename = f"icon_{pixel_size}x{pixel_size}.png"
        if pixel_size not in generated:
            generate_icon(pixel_size).save(os.path.join(out_dir, filename))
            generated[pixel_size] = filename
        images.append({
            "filename": generated[pixel_size],
            "idiom": "iphone" if base != 1024 else "ios-marketing",
            "scale": f"{scale}x",
            "size": f"{base}x{base}",
        })

    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(out_dir, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
    print(f"{len(generated)}枚 -> {out_dir}")


if __name__ == "__main__":
    main()
