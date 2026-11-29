"""Export the original local weapon HUD art as TEN sprite-sequence PNGs.
Usage: py -m pip install Pillow
       py export_hud_sprites.py "C:\\path\\to\\old-project" "C:\\path\\to\\output"
No network, no uploads, no modifications to the original project.
Import the six numbered PNGs in order into an unused TEN sprite sequence.
"""
import argparse
import base64
from io import BytesIO
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("old_project", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    source = args.old_project / "patches" / "assets" / "asha_weapon_cutouts_141.txt"
    cutouts = dict(line.split("=", 1) for line in source.read_text(encoding="utf-8-sig").splitlines() if "=" in line)
    def cutout(name):
        return Image.open(BytesIO(base64.b64decode(cutouts[name]))).convert("RGBA")
    def centered(name, target=(80, 80)):
        im = cutout(name)
        im.thumbnail(target, Image.Resampling.LANCZOS)
        out = Image.new("RGBA", target)
        out.paste(im, ((target[0]-im.width)//2, (target[1]-im.height)//2))
        return out
    # Retain original full-size cutouts, rather than resampling the TR4 atlas.
    result = [
        ("00_pistol.png", centered("pistol")),
        ("01_shotgun.png", centered("shotgun")),
        ("02_mp5.png", centered("mp5")),
    ]
    # Recreate the original translucent backing at the actual panel aspect.
    # Render at 3x and downsample for smooth rounded corners.
    panel = Image.new("RGBA", (618, 171))
    ImageDraw.Draw(panel).rounded_rectangle((0, 0, 617, 170), radius=33, fill=(18, 25, 27, 142))
    result.append(("03_panel.png", panel.resize((206, 57), Image.Resampling.LANCZOS)))
    infinity = Image.new("RGBA", (80, 80))
    font = ImageFont.truetype(str(Path("C:/Windows/Fonts/seguisym.ttf")), 38)
    ImageDraw.Draw(infinity).text((40, 40), "\u221e", font=font, fill=(245, 245, 245, 255), anchor="mm")
    result.append(("04_infinity.png", infinity))
    result.append(("05_divider.png", centered("separator", (12, 80))))
    args.output.mkdir(parents=True, exist_ok=True)
    for name, im in result:
        im.save(args.output / name)
    print(f"Exported {len(result)} sprites to {args.output}")

if __name__ == "__main__":
    main()
