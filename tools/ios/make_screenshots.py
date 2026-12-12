#!/usr/bin/env python3
"""Build store/ios/screenshots/<locale>/APP_IPHONE_67/*.png from real in-repo
screenshots. Framed Apple shots exist for ar/en (store/frames/apple), letterboxed onto
the 6.9-inch canvas without altering the UI pixels' aspect. The app UI is
English/Arabic only, so no other locale is generated.
No fake UI is drawn. Run by ios_publish.yml before publishing; output is not
committed, the sources are.
"""
import os
from PIL import Image

W, H = 1290, 2796  # 6.7-inch iPhone (APP_IPHONE_67); ASC rejects APP_IPHONE_69
LOCALES = {  # ASC locale -> source dir candidates, in order
    "ar-SA": ["store/frames/apple/ar", "store/screenshots/ar"],
    "en-US": ["store/frames/apple/en", "store/screenshots"],
}

def canvas(src):
    im = Image.open(src).convert("RGB")
    if im.size == (W, H):
        return im
    scale = min(W / im.width, H / im.height)
    resized = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    # Background from the screenshot's own top-left pixel, no invented art.
    out = Image.new("RGB", (W, H), im.getpixel((0, 0)))
    out.paste(resized, ((W - resized.width) // 2, (H - resized.height) // 2))
    return out

def main():
    for locale, candidates in LOCALES.items():
        src_dir = next((c for c in candidates if os.path.isdir(c)), None)
        if not src_dir:
            print(locale, "no source screenshots, skipped")
            continue
        files = sorted(f for f in os.listdir(src_dir) if f.lower().endswith(".png"))[:10]
        dst = os.path.join("store/ios/screenshots", locale, "APP_IPHONE_67")
        os.makedirs(dst, exist_ok=True)
        for i, name in enumerate(files, 1):
            canvas(os.path.join(src_dir, name)).save(os.path.join(dst, f"{i:02d}.png"))
        print(locale, len(files), "screenshots from", src_dir)

if __name__ == "__main__":
    main()
