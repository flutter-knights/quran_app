import argparse
import io
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

UNIT_HEIGHT = 101
PANEL = 207
NAME_ROOM = 330
PAGES = 'assets/mushaf/pages'
BOUNDS = 'assets/mushaf/bounds'


def git_bytes(ref, path):
    return subprocess.run(
        ['git', 'show', f'{ref}:{path}'], check=True, capture_output=True
    ).stdout


def rgba(data):
    return Image.open(io.BytesIO(data)).convert('RGBA')


def pixel_rect(rect, size):
    w, h = size
    return (rect['x'] * w, rect['y'] * h, (rect['x'] + rect['w']) * w, (rect['y'] + rect['h']) * h)


def box(x0, y0, x1, y1, size):
    w, h = size
    return (max(0, int(x0)), max(0, int(y0)), min(w, int(x1) + 1), min(h, int(y1) + 1))


def name_area(rect_px):
    left, top, right, bottom = rect_px
    k = (bottom - top) / UNIT_HEIGHT
    middle = (left + right) / 2
    return (middle - k * NAME_ROOM / 2, top + k * 4, middle + k * NAME_ROOM / 2, top + k * 97)


def plate(rect_px):
    left, top, right, bottom = rect_px
    k = (bottom - top) / UNIT_HEIGHT
    return (left + k * (PANEL + 31), top + k * 12.2, right - k * (PANEL + 31), top + k * 88.8)


def name_bounds(ink, rect_px):
    region = ink.crop(box(*rect_px, ink.size))
    found = region.getchannel('A').point(lambda a: 255 if a > 0 else 0).getbbox()
    if found is None:
        return None
    x0, y0, x1, y1 = found
    ox, oy = box(*rect_px, ink.size)[:2]
    return (ox + x0, oy + y0, ox + x1, oy + y1)


def encode(image, out):
    with tempfile.TemporaryDirectory() as tmp:
        pam = os.path.join(tmp, 'page.pam')
        w, h = image.size
        with open(pam, 'wb') as f:
            f.write(
                f'P7\nWIDTH {w}\nHEIGHT {h}\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n'.encode()
            )
            f.write(image.tobytes())
        subprocess.run(
            ['cwebp', '-quiet', '-lossless', '-q', '100', '-m', '6', pam, '-o', out],
            check=True,
        )


def header_pages(base):
    pages = []
    for n in range(1, 605):
        bounds = json.loads(git_bytes(base, f'{BOUNDS}/page_{n:03d}.json'))
        if bounds.get('headers'):
            pages.append(n)
    return pages


def splice_page(base, render, n):
    problems = []
    pad = f'{n:03d}'
    bounds = json.loads(git_bytes(base, f'{BOUNDS}/page_{pad}.json'))
    with open(f'{render}/bounds/page_{pad}.json') as f:
        rendered = json.load(f)
    if len(rendered['headers']) != len(bounds['headers']):
        return [f'page {n}: header count differs']
    ink = rgba(git_bytes(base, f'{PAGES}/page_{pad}.webp'))
    accent = rgba(git_bytes(base, f'{PAGES}/page_{pad}_accent.webp'))
    new_ink = Image.open(f'{render}/pages/page_{pad}.webp').convert('RGBA')
    new_accent = Image.open(f'{render}/pages/page_{pad}_accent.webp').convert('RGBA')
    for old, new in zip(bounds['headers'], rendered['headers']):
        old_px = pixel_rect(old, ink.size)
        new_px = pixel_rect(new, ink.size)
        frame = box(old_px[0] - 2, old_px[1] - 2, old_px[2] + 2, old_px[3] + 2, ink.size)
        accent.paste(new_accent.crop(frame), frame[:2])
        name = box(*name_area(old_px), ink.size)
        ink.paste(new_ink.crop(name), name[:2])
        inner = plate(new_px)
        ink_box = name_bounds(new_ink, new_px)
        if ink_box is None:
            problems.append(f'page {n} surah {new["surah"]}: no name ink')
            continue
        if ink_box[0] < inner[0] or ink_box[2] > inner[2]:
            problems.append(f'page {n} surah {new["surah"]}: name too wide for the plate')
        if ink_box[1] < inner[1] or ink_box[3] > inner[3]:
            problems.append(f'page {n} surah {new["surah"]}: name too tall for the plate')
    encode(ink, f'{PAGES}/page_{pad}.webp')
    encode(accent, f'{PAGES}/page_{pad}_accent.webp')
    bounds['headers'] = rendered['headers']
    with open(f'{BOUNDS}/page_{pad}.json', 'w') as f:
        f.write(json.dumps(bounds, ensure_ascii=False, separators=(',', ':')))
    return problems


def splice(base, render, pages):
    with ThreadPoolExecutor(4) as pool:
        found = pool.map(lambda n: splice_page(base, render, n), pages)
        return [problem for page in found for problem in page]


def gate(base, pages):
    problems = []
    for n in range(1, 605):
        pad = f'{n:03d}'
        old_bounds = json.loads(git_bytes(base, f'{BOUNDS}/page_{pad}.json'))
        with open(f'{BOUNDS}/page_{pad}.json') as f:
            new_bounds = json.load(f)
        if new_bounds['ayahs'] != old_bounds['ayahs']:
            problems.append(f'page {n}: ayah rects changed')
        for layer in (f'page_{pad}.webp', f'page_{pad}_accent.webp'):
            path = f'{PAGES}/{layer}'
            old = rgba(git_bytes(base, path))
            new = Image.open(path).convert('RGBA')
            mask = Image.new('L', old.size, 0)
            for rect in old_bounds.get('headers') or []:
                px = pixel_rect(rect, old.size)
                mask.paste(255, box(px[0] - 2, px[1] - 2, px[2] + 2, px[3] + 2, old.size))
            a_old = Image.composite(Image.new('RGBA', old.size), old, mask)
            a_new = Image.composite(Image.new('RGBA', new.size), new, mask)
            if a_old.tobytes() != a_new.tobytes():
                problems.append(f'{layer}: changed outside its header bands')
            if any(a % 17 for a in set(new.getchannel('A').getdata())):
                problems.append(f'{layer}: alpha is not 16-level')
    return problems


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('step', choices=['splice', 'gate'])
    parser.add_argument('--render', help='folder the generator wrote with MUSHAF_OUTPUT_DIR')
    parser.add_argument('--base', default='origin/main')
    args = parser.parse_args()
    pages = header_pages(args.base)
    if args.step == 'splice':
        if not args.render:
            parser.error('splice needs --render')
        problems = splice(args.base, args.render, pages)
    else:
        problems = gate(args.base, pages)
    for p in problems:
        print(p)
    print(f'{args.step}: {len(pages)} header pages, {len(problems)} problems')
    sys.exit(1 if problems else 0)


if __name__ == '__main__':
    main()
