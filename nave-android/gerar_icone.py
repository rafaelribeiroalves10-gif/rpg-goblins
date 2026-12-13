# Gera o ícone do ARCA-7 em todas as densidades (res/mipmap-*/ic_launcher.png)
from PIL import Image, ImageDraw, ImageFilter
import os, random
S = 512
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
# fundo: quadrado arredondado com gradiente espacial
fundo = Image.new('RGBA', (S, S))
for y in range(S):
    t = y / S
    ImageDraw.Draw(fundo).line([(0, y), (S, y)], fill=(int(8 + 20 * t), int(14 + 26 * t), int(38 + 40 * t), 255))
random.seed(7)
fd = ImageDraw.Draw(fundo)
for _ in range(90):
    x, y, r = random.randint(0, S), random.randint(0, S), random.choice([1, 1, 2, 3])
    fd.ellipse([x - r, y - r, x + r, y + r], fill=(220, 235, 255, random.randint(120, 255)))
# planeta
fd.ellipse([-140, 300, 380, 820], fill=(29, 79, 115, 255))
fd.ellipse([-150, 290, 390, 830], outline=(88, 184, 255, 255), width=10)
mask = Image.new('L', (S, S), 0); ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=110, fill=255)
img.paste(fundo, (0, 0), mask)
# nave vista de cima (casco + salas + motores)
nave = Image.new('RGBA', (S, S), (0, 0, 0, 0)); n = ImageDraw.Draw(nave)
brilho = Image.new('RGBA', (S, S), (0, 0, 0, 0)); b = ImageDraw.Draw(brilho)
for z in (190, 322):
    b.polygon([(60, z - 26), (60, z + 26), (-10, z)], fill=(110, 200, 255, 200))
    n.rounded_rectangle([60, z - 30, 150, z + 30], radius=14, fill=(70, 76, 90, 255), outline=(30, 34, 42, 255), width=4)
brilho = brilho.filter(ImageFilter.GaussianBlur(14))
casco = [(120, 150), (340, 140), (400, 190), (460, 256), (400, 322), (340, 372), (120, 362)]
n.polygon(casco, fill=(82, 90, 106, 255), outline=(40, 46, 56, 255))
n.line(casco + [casco[0]], fill=(92, 225, 255, 255), width=5)
cores = [(212, 107, 255), (92, 225, 255), (255, 179, 71), (77, 255, 184), (143, 123, 255), (255, 122, 47)]
k = 0
for (x0, y0) in [(150, 170), (215, 170), (280, 170), (150, 270), (215, 270), (280, 270)]:
    c = cores[k]; k += 1
    n.rectangle([x0, y0, x0 + 55, y0 + 70], fill=(int(c[0] * .35 + 120), int(c[1] * .35 + 120), int(c[2] * .35 + 130), 255), outline=c, width=5)
n.rectangle([140, 247, 360, 265], fill=(127, 141, 163, 255))
for x in range(150, 355, 16): n.rectangle([x, 254, x + 7, 258], fill=(150, 235, 255, 255))
n.polygon([(350, 200), (400, 205), (430, 256), (400, 307), (350, 312)], fill=(150, 200, 230, 255), outline=(58, 168, 255, 255))
img = Image.alpha_composite(img, brilho); img = Image.alpha_composite(img, nave)
for pasta, tam in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    os.makedirs(f'res/mipmap-{pasta}', exist_ok=True)
    img.resize((tam, tam), Image.LANCZOS).save(f'res/mipmap-{pasta}/ic_launcher.png')
img.save('icone-512.png')
print('ícones gerados')
