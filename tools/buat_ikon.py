# Membuat ikon aplikasi, banner Android TV, dan grafis Play Store ke folder grafis/.
# Jalankan: python tools/buat_ikon.py
import os
from PIL import Image, ImageDraw, ImageFont

HIJAU, HIJAU_TUA, EMAS, PUTIH = (15, 118, 110), (6, 78, 59), (212, 160, 23), (255, 255, 255)
AKAR = os.path.join(os.path.dirname(__file__), '..', 'grafis')
RES = os.path.join(AKAR, 'android-res')
SS = 4  # digambar besar lalu diperkecil agar tepi halus


def gradasi(l, t):
    g = Image.new('RGB', (1, t))
    for y in range(t):
        k = y / max(t - 1, 1)
        g.putpixel((0, y), tuple(round(a + (b - a) * k) for a, b in zip(HIJAU, HIJAU_TUA)))
    return g.resize((l, t)).convert('RGBA')


def masjid(d, cx, cy, s):
    """Siluet masjid (kubah, badan, menara) berpusat di cx,cy dengan lebar kira-kira s."""
    u = s / 10
    # badan
    d.rectangle((cx - 3.2 * u, cy, cx + 3.2 * u, cy + 3.2 * u), fill=PUTIH)
    # kubah
    d.ellipse((cx - 2.9 * u, cy - 3.0 * u, cx + 2.9 * u, cy + 2.6 * u), fill=PUTIH)
    d.polygon([(cx - 0.35 * u, cy - 2.9 * u), (cx, cy - 3.9 * u), (cx + 0.35 * u, cy - 2.9 * u)], fill=PUTIH)
    # bulan sabit di puncak
    r = 0.55 * u
    d.ellipse((cx - r, cy - 4.0 * u - 2 * r, cx + r, cy - 4.0 * u), fill=EMAS)
    # menara kiri dan kanan
    for arah in (-1, 1):
        x = cx + arah * 4.3 * u
        d.rectangle((x - 0.55 * u, cy - 2.2 * u, x + 0.55 * u, cy + 3.2 * u), fill=PUTIH)
        d.polygon([(x - 0.75 * u, cy - 2.2 * u), (x, cy - 3.6 * u), (x + 0.75 * u, cy - 2.2 * u)], fill=PUTIH)
    # pintu
    d.rounded_rectangle((cx - 0.9 * u, cy + 1.2 * u, cx + 0.9 * u, cy + 3.2 * u), 0.9 * u, fill=HIJAU_TUA)
    # koin emas (kas)
    d.ellipse((cx + 1.6 * u, cy + 1.6 * u, cx + 4.6 * u, cy + 4.6 * u), fill=EMAS, outline=PUTIH, width=int(0.25 * u))
    f = ImageFont.truetype('arialbd.ttf', int(1.7 * u)) if os.name == 'nt' else ImageFont.load_default()
    d.text((cx + 3.1 * u, cy + 3.1 * u), 'Rp', font=f, fill=PUTIH, anchor='mm')


def simpan(img, path, ukuran):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize(ukuran, Image.LANCZOS).save(path)


def ikon_penuh(n):
    b = n * SS
    img = Image.new('RGBA', (b, b), (0, 0, 0, 0))
    bg = gradasi(b, b)
    mask = Image.new('L', (b, b), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, b - 1, b - 1), b * 0.22, fill=255)
    img.paste(bg, (0, 0), mask)
    masjid(ImageDraw.Draw(img), b / 2, b * 0.5, b * 0.62)
    return img


def main():
    # ikon Play Store: persegi penuh tanpa sudut bulat (Play membulatkan sendiri)
    b = 512 * SS
    play = gradasi(b, b).convert('RGBA')
    masjid(ImageDraw.Draw(play), b / 2, b * 0.5, b * 0.62)
    simpan(play.convert('RGB'), os.path.join(AKAR, 'ikon-512.png'), (512, 512))

    besar = ikon_penuh(512)
    for folder, n in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        simpan(besar, os.path.join(RES, f'mipmap-{folder}', 'ic_launcher.png'), (n, n))

    # ikon adaptif: latar polos + gambar di zona aman 66%
    b = 432 * SS
    fg = Image.new('RGBA', (b, b), (0, 0, 0, 0))
    masjid(ImageDraw.Draw(fg), b / 2, b * 0.5, b * 0.42)
    simpan(fg, os.path.join(RES, 'drawable-nodpi', 'ic_launcher_foreground.png'), (432, 432))
    simpan(gradasi(b, b), os.path.join(RES, 'drawable-nodpi', 'ic_launcher_background.png'), (432, 432))
    os.makedirs(os.path.join(RES, 'mipmap-anydpi-v26'), exist_ok=True)
    with open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml'), 'w', encoding='utf-8') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@drawable/ic_launcher_background"/>\n'
                '    <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n'
                '</adaptive-icon>\n')

    # banner Android TV 320x180
    l, t = 320 * SS, 180 * SS
    ban = gradasi(l, t)
    d = ImageDraw.Draw(ban)
    masjid(d, t * 0.42, t * 0.5, t * 0.55)
    f = ImageFont.truetype('arialbd.ttf', int(t * 0.15)) if os.name == 'nt' else ImageFont.load_default()
    d.text((t * 0.84, t * 0.5), 'Kas Masjid', font=f, fill=PUTIH, anchor='lm')
    simpan(ban, os.path.join(RES, 'drawable-xhdpi', 'tv_banner.png'), (320, 180))

    # grafis fitur Play Store 1024x500
    l, t = 1024 * 2, 500 * 2
    fit = gradasi(l, t)
    d = ImageDraw.Draw(fit)
    masjid(d, t * 0.48, t * 0.52, t * 0.6)
    f1 = ImageFont.truetype('arialbd.ttf', int(t * 0.14)) if os.name == 'nt' else ImageFont.load_default()
    f2 = ImageFont.truetype('arial.ttf', int(t * 0.058)) if os.name == 'nt' else ImageFont.load_default()
    d.text((t * 0.92, t * 0.40), 'Kas Masjid', font=f1, fill=PUTIH, anchor='lm')
    d.text((t * 0.92, t * 0.60), 'Catat kas, zakat & qurban.', font=f2, fill=PUTIH, anchor='lm')
    d.text((t * 0.92, t * 0.72), 'Laporan langsung ke WhatsApp.', font=f2, fill=EMAS, anchor='lm')
    simpan(fit.convert('RGB'), os.path.join(AKAR, 'feature-1024x500.png'), (1024, 500))
    print('Selesai:', os.path.abspath(AKAR))


if __name__ == '__main__':
    main()
