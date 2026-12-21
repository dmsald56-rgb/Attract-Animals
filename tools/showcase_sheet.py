# Combine showcase_render.py output into one sheet: big 3/4 hero on the left, front/side/rear on the
# right, with labels. Usage: py tools/showcase_sheet.py <outdir> "<Display Name>"
import os, sys
from PIL import Image, ImageDraw, ImageFont

out, title = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else '')
hero = Image.open(os.path.join(out, 'showcase_hero.png')).convert('RGB')
small = [(n, Image.open(os.path.join(out, f'showcase_{n}.png')).convert('RGB').resize((500, 500), Image.LANCZOS))
         for n in ('front', 'side', 'back')]
H = 1000
sheet = Image.new('RGB', (1000 + 500 * 1 + 20, H + 520), (20, 21, 24))
sheet.paste(hero, (0, 0))
for i, (n, im) in enumerate(small[:2]):
    sheet.paste(im, (1020, i * 500))
sheet.paste(small[2][1], (0, H + 20))
draw = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype('arialbd.ttf', 34)
except OSError:
    font = ImageFont.load_default()
draw.text((24, 20), f'{title}  ·  3/4 hero', fill=(235, 235, 240), font=font)
for i, (n, _) in enumerate(small[:2]):
    draw.text((1040, i * 500 + 16), n, fill=(235, 235, 240), font=font)
draw.text((24, H + 36), small[2][0], fill=(235, 235, 240), font=font)
sheet.save(os.path.join(out, 'showcase.png'))
print('SHOWCASE_OK', os.path.join(out, 'showcase.png'))
