#!/usr/bin/env python3
"""Every app icon file of LK Mail, from the brand files in brand/ (LK IT Solutions, 2026-12-26):

- brand/lk-mail-icon.png: the app icon, 1024 px (the logo mark on the deep green tile, with the
  mail badge). brand/lk-mail-icon-light-badge.png is its second look, kept for later use.
- hicolor/<px>x<px>/apps/<app ID>.png and hicolor/scalable/apps/<app ID>.svg: the installed app
  icon. The brand has no vector app icon, so the SVG holds the 512 px image.
- hicolor/symbolic/apps/<app ID>[-clear]-symbolic.svg: the one-colour logo mark that the desktop
  recolours, for the tray: with a dot when mail waits, without it when the inbox is clear.
- crates/ui/images/hyperbox-icon.png and @2x: the app icon in the app (first run, 48 px) and the
  notification. crates/ui/images/hyperbox-empty.png and @2x: the "Inbox clear" image, 128 px.
- crates/ui/images/tray/<app ID>-tray-{waits,clear}-<px>.png: the white mark, for a tray that
  takes pixmaps only (the app makes the black one).
- dev/: the icon of a dev profile (a debug build): the app icon with a "DEV" pill.
- windows/hyperbox.ico and hyperbox-dev.ico, macos/hyperbox.icns, hyperbox-dev.icns,
  hyperbox-volume.icns, hyperbox-volume-512.png and the menu bar marks (black, template images).

The file names keep the upstream names, so the code that reads them is the same as upstream.
Run after the brand files change: python3 crates/desktop/data/icons/build.py
Needs Pillow and shapely."""
import base64
import io
import pathlib

from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

HERE = pathlib.Path(__file__).resolve().parent
BRAND = HERE / 'brand'
IMAGES = HERE.parents[2] / 'ui' / 'images'
APP_ID = 'io.github.lk_it_solutions.LKMail'
HICOLOR = (16, 22, 24, 32, 48, 64, 96, 128, 256, 512)
TRAY = (16, 20, 22, 24, 32, 40, 44, 48, 64)
DEV = (16, 24, 32, 48, 64, 128, 256)

# The logo mark, measured on the 1024 px app icon: the corner that points up and right, and the
# shaft under it. The two parts have a 4 px gap.
CORNER = [(153, 330), (330, 153), (868, 153), (868, 690), (690, 870), (512, 870), (512, 692),
          (692, 512), (692, 332), (510, 332), (333, 511), (153, 511)]
SHAFT = [(153, 690), (328, 515), (509, 515), (509, 692), (332, 870), (153, 870)]
BOX = (153, 153, 870, 870)
# "Mail waits": a dot at the lower right corner, with a clear ring round it.
DOT = (740, 740, 150)
RING = 60


def mark(waits):
    """The mark as shapes in a 0..1 square with a 1/16 margin."""
    shapes = unary_union([Polygon(CORNER), Polygon(SHAFT)])
    if waits:
        x, y, r = DOT
        cut = shapes.difference(Point(x, y).buffer(r + RING, 48))
        # The ring leaves slivers of the mark behind the dot: they go.
        kept = [p for p in getattr(cut, 'geoms', [cut]) if p.area > 12000]
        shapes = unary_union(kept + [Point(x, y).buffer(r, 48)])
    x0, y0, x1, y1 = BOX
    scale = (14 / 16) / (x1 - x0)
    polygons = getattr(shapes, 'geoms', [shapes])
    return [[[((px - x0) * scale + 1 / 16, (py - y0) * scale + 1 / 16) for px, py in ring.coords]
             for ring in (p.exterior, *p.interiors)] for p in polygons]


def mark_svg(waits):
    path = ''.join('M' + ' '.join(f'{x * 16:.2f},{y * 16:.2f}' for x, y in ring[:-1]) + 'Z'
                   for polygon in mark(waits) for ring in polygon)
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
            f'<path fill="#2e3436" fill-rule="evenodd" d="{path}"/></svg>\n')


def mark_png(waits, px, colour):
    big = px * 8
    mask = Image.new('L', (big, big), 0)
    draw = ImageDraw.Draw(mask)
    for polygon in mark(waits):
        draw.polygon([(x * big, y * big) for x, y in polygon[0]], fill=255)
        for hole in polygon[1:]:
            draw.polygon([(x * big, y * big) for x, y in hole], fill=0)
    image = Image.new('RGBA', (px, px), colour + (0,))
    image.putalpha(mask.resize((px, px), Image.LANCZOS))
    return image


def sized(image, px):
    return image.resize((px, px), Image.LANCZOS)


def padded(image, px, part):
    """The image at `part` of a clear `px` square: macOS icons and the "Inbox clear" image."""
    out = Image.new('RGBA', (px, px), (0, 0, 0, 0))
    inner = round(px * part)
    out.alpha_composite(sized(image, inner), ((px - inner) // 2,) * 2)
    return out


def dev(icon):
    """An amber pill over the lower half of the icon, with "DEV" on it."""
    out = icon.copy()
    draw = ImageDraw.Draw(out)
    draw.rounded_rectangle((72, 600, 952, 984), radius=112, fill='#ffb020', outline='#1b120659', width=16)
    font = ImageFont.load_default(size=300)
    draw.text((512, 792), 'DEV', font=font, fill='#1b1206', anchor='mm', stroke_width=10, stroke_fill='#1b1206')
    return out


def svg_of(image):
    data = io.BytesIO()
    image.save(data, format='PNG', optimize=True)
    px = image.width
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            f'width="{px}" height="{px}" viewBox="0 0 {px} {px}"><image width="{px}" height="{px}" '
            f'xlink:href="data:image/png;base64,{base64.b64encode(data.getvalue()).decode()}"/></svg>\n')


def save(image, out):
    out.parent.mkdir(parents=True, exist_ok=True)
    image.save(out, optimize=True)


def ico(out, images):
    images = sorted(images, key=lambda i: i.width)
    images[-1].save(out, format='ICO', sizes=[i.size for i in images], append_images=images[:-1])


def main():
    icon = Image.open(BRAND / 'lk-mail-icon.png').convert('RGBA')
    apps = HERE / 'hicolor'
    for px in HICOLOR:
        save(sized(icon, px), apps / f'{px}x{px}' / 'apps' / f'{APP_ID}.png')
    (apps / 'scalable' / 'apps' / f'{APP_ID}.svg').write_text(svg_of(sized(icon, 512)))
    (apps / 'symbolic' / 'apps' / f'{APP_ID}-symbolic.svg').write_text(mark_svg(True))
    (apps / 'symbolic' / 'apps' / f'{APP_ID}-clear-symbolic.svg').write_text(mark_svg(False))
    save(sized(icon, 48), IMAGES / 'hyperbox-icon.png')
    save(sized(icon, 96), IMAGES / 'hyperbox-icon@2x.png')
    save(padded(icon, 128, 0.72), IMAGES / 'hyperbox-empty.png')
    save(padded(icon, 256, 0.72), IMAGES / 'hyperbox-empty@2x.png')
    for px in TRAY:
        save(mark_png(True, px, (255, 255, 255)), IMAGES / 'tray' / f'{APP_ID}-tray-waits-{px}.png')
        save(mark_png(False, px, (255, 255, 255)), IMAGES / 'tray' / f'{APP_ID}-tray-clear-{px}.png')
    dev_icon = dev(icon)
    (HERE / 'dev' / 'scalable.svg').write_text(svg_of(sized(dev_icon, 256)))
    for px in DEV:
        save(sized(dev_icon, px), HERE / 'dev' / f'{px}.png')
    ico(HERE / 'windows' / 'hyperbox.ico', [sized(icon, px) for px in (16, 24, 32, 48, 64, 96, 128, 256)])
    ico(HERE / 'windows' / 'hyperbox-dev.ico', [sized(dev_icon, px) for px in DEV])
    # macOS draws an app icon on a 1024 px canvas with a clear margin: the tile is 824 px.
    padded(icon, 1024, 824 / 1024).save(HERE / 'macos' / 'hyperbox.icns', format='ICNS')
    padded(dev_icon, 1024, 824 / 1024).save(HERE / 'macos' / 'hyperbox-dev.icns', format='ICNS')
    padded(icon, 1024, 824 / 1024).save(HERE / 'macos' / 'hyperbox-volume.icns', format='ICNS')
    save(padded(icon, 512, 824 / 1024), HERE / 'macos' / 'hyperbox-volume-512.png')
    for name, waits in (('waits', True), ('clear', False)):
        save(mark_png(waits, 18, (0, 0, 0)), HERE / 'macos' / f'menubar-{name}.png')
        save(mark_png(waits, 36, (0, 0, 0)), HERE / 'macos' / f'menubar-{name}@2x.png')
    print('ok')


if __name__ == '__main__':
    main()
