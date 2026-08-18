"""Rasterize the card-stack logo onto a blue launcher icon."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Assets"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_ICONS = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"

BG = (0, 102, 255, 255)
WHITE = (255, 255, 255, 255)
FRONT = (43, 121, 243, 255)
MID = (200, 220, 255, 255)
BACK = (228, 239, 255, 255)
YELLOW = (248, 211, 13, 255)
GREEN = (100, 198, 38, 255)


def render(size: int = 1024) -> Image.Image:
    scale = size / 1024
    img = Image.new("RGBA", (size, size), BG)
    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    def s(value: float) -> float:
        return value * scale

    def draw_card(
        ox: float,
        oy: float,
        angle: float,
        fill: tuple[int, int, int, int],
        details: bool = False,
    ) -> None:
        cx, cy = s(512 + ox), s(530 + oy)
        w, h, r = s(430), s(268), s(62)
        pad = int(s(90))
        layer = Image.new("RGBA", (int(w) + pad * 2, int(h) + pad * 2), (0, 0, 0, 0))
        draw = ImageDraw.Draw(layer)
        box = (pad, pad, pad + w, pad + h)
        draw.rounded_rectangle(box, radius=r, fill=fill)
        if details:
            draw.rounded_rectangle(
                (pad + s(38), pad + s(100), pad + s(38 + 154), pad + s(100 + 20)),
                radius=s(10),
                fill=WHITE,
            )
            draw.rounded_rectangle(
                (pad + s(38), pad + s(140), pad + s(38 + 96), pad + s(140 + 20)),
                radius=s(10),
                fill=WHITE,
            )
            dy = pad + s(204)
            for dx, color in (
                (pad + s(318), WHITE),
                (pad + s(358), YELLOW),
                (pad + s(398), GREEN),
            ):
                draw.ellipse(
                    (dx - s(14), dy - s(14), dx + s(14), dy + s(14)),
                    fill=color,
                )
        rotated = layer.rotate(-angle, resample=Image.Resampling.BICUBIC, expand=True)
        overlay.alpha_composite(
            rotated,
            (int(cx - rotated.width / 2), int(cy - rotated.height / 2)),
        )

    draw_card(-44, -46, -8, BACK)
    draw_card(-20, -22, -4, MID)
    draw_card(12, 14, 0, FRONT, details=True)
    return Image.alpha_composite(img, overlay)


def save_resized(source: Image.Image, path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    source.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA").save(
        path, "PNG"
    )


def main() -> None:
    master = render(1024)
    save_resized(master, ASSETS / "app-logo.png", 1024)

    android = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in android.items():
        save_resized(master, ANDROID_RES / folder / "ic_launcher.png", size)

    ios = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for name, size in ios.items():
        save_resized(master, IOS_ICONS / name, size)

    print("Wrote card-stack launcher icons")


if __name__ == "__main__":
    main()
