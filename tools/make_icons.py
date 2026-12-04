"""Делает все значки приложения и сайта из assets/brand/icon.png (1024x1024).

  python tools/make_icons.py
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = Image.open(ROOT / "assets/brand/icon.png").convert("RGB")
S = SOURCE.width


def gradient(size):
    """Фон значка: билинейный переход по цветам его углов."""
    corners = Image.new("RGB", (2, 2))
    for x, y in ((0, 0), (1, 0), (0, 1), (1, 1)):
        corners.putpixel((x, y), SOURCE.getpixel((2 + x * (S - 5), 2 + y * (S - 5))))
    big = corners.resize((size * 2, size * 2), Image.BILINEAR)
    return big.crop((size // 2, size // 2, size // 2 + size, size // 2 + size))


def save(image, path, size):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.LANCZOS).save(target, optimize=True)


def rounded(radius=0.23):
    mask = Image.new("L", (S * 4, S * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, S * 4 - 1, S * 4 - 1), int(S * 4 * radius), fill=255)
    result = SOURCE.convert("RGBA")
    result.putalpha(mask.resize((S, S), Image.LANCZOS))
    return result


def drawing():
    """Маска самого рисунка с тенями: всё, что отличается от фона."""
    diff = ImageChops.difference(SOURCE, gradient(S)).split()
    strongest = ImageChops.lighter(ImageChops.lighter(diff[0], diff[1]), diff[2])
    mask = strongest.point(lambda v: 255 if v > 4 else 0).filter(ImageFilter.MedianFilter(5))
    return mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))


def inset(scale, transparent=False):
    """Рисунок меньшего размера на том же фоне: переносится только он, шва не видно."""
    size = int(S * scale)
    small = SOURCE.resize((size, size), Image.LANCZOS)
    mask = drawing().resize((size, size), Image.LANCZOS)
    at = ((S - size) // 2,) * 2
    if transparent:
        result = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        piece = small.convert("RGBA")
        piece.putalpha(mask)
        result.paste(piece, at)
        return result
    result = gradient(S)
    result.paste(small, at, mask)
    return result


def silhouette():
    """Белый силуэт для значка уведомлений: всё, что не фон и не тень."""
    diff = ImageChops.difference(SOURCE, gradient(S)).split()
    strongest = ImageChops.lighter(ImageChops.lighter(diff[0], diff[1]), diff[2])
    mask = strongest.point(lambda v: 255 if v > 55 else 0).filter(ImageFilter.MedianFilter(5))
    mask = mask.crop(mask.getbbox())
    side = int(max(mask.size) * 1.08)
    square = Image.new("L", (side, side), 0)
    square.paste(mask, ((side - mask.width) // 2, (side - mask.height) // 2))
    result = Image.new("RGBA", (side, side), (255, 255, 255, 0))
    result.putalpha(square)
    return result


logo = rounded()
save(logo, "assets/brand/logo.png", 512)
save(logo, "site/public/logo.png", 512)
save(logo, "site/public/favicon.png", 96)
save(SOURCE, "site/public/touch-icon.png", 180)
save(logo, "web/favicon.png", 64)
for n in (192, 512):
    save(logo, f"web/icons/Icon-{n}.png", n)
    save(inset(0.78), f"web/icons/Icon-maskable-{n}.png", n)

RES = "android/app/src/main/res"
white = silhouette()
front = inset(0.66, transparent=True)
for name, k in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
    save(logo, f"{RES}/mipmap-{name}/ic_launcher.png", int(48 * k))
    save(front, f"{RES}/drawable-{name}/ic_launcher_foreground.png", int(108 * k))
    save(white, f"{RES}/drawable-{name}/ic_notification.png", int(24 * k))
    save(logo, f"{RES}/drawable-{name}/splash_logo.png", int(120 * k))

top, bottom = ("#%02X%02X%02X" % SOURCE.getpixel(p) for p in ((2, 2), (S - 3, S - 3)))
files = {
    f"{RES}/drawable/ic_launcher_background.xml": f"""<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <gradient android:angle="315" android:startColor="{top}" android:endColor="{bottom}" />
</shape>
""",
    f"{RES}/mipmap-anydpi-v26/ic_launcher.xml": """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
""",
}
for path, text in files.items():
    (ROOT / path).parent.mkdir(parents=True, exist_ok=True)
    (ROOT / path).write_text(text, encoding="utf-8", newline="\n")
save(silhouette(), "build/preview-notification.png", 192)
save(inset(0.66), "build/preview-adaptive.png", 432)
print("готово", top, bottom)
