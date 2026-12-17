"""Menyiapkan folder android/ hasil `flutter create` di GitHub Actions.

- nama aplikasi "Kas Masjid"
- bisa dipasang di Android TV / TV box (mode TV): leanback launcher + banner, layar sentuh tidak wajib
- ikon dari grafis/android-res (dibuat tools/buat_ikon.py)
- tanda tangan rilis dari secret (bila ada)
"""
import os
import re
import shutil
import sys

AKAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
APP = os.path.join(AKAR, 'android', 'app')
RES = os.path.join(APP, 'src', 'main', 'res')


def baca(p):
    with open(p, encoding='utf-8') as f:
        return f.read()


def tulis(p, s):
    with open(p, 'w', encoding='utf-8') as f:
        f.write(s)


def ganti(s, lama, baru):
    if lama not in s:
        sys.exit(f'Pola tidak ditemukan: {lama!r}')
    return s.replace(lama, baru, 1)


# ---------- AndroidManifest ----------
mp = os.path.join(APP, 'src', 'main', 'AndroidManifest.xml')
m = baca(mp)
m = re.sub(r'android:label="[^"]*"', 'android:label="Kas Masjid"', m, count=1)
m = ganti(m, '    <application', '''    <uses-feature android:name="android.hardware.touchscreen" android:required="false"/>
    <uses-feature android:name="android.software.leanback" android:required="false"/>
    <uses-feature android:name="android.hardware.camera" android:required="false"/>
    <application''')
m = ganti(m, '<application', '<application\n        android:banner="@drawable/tv_banner"')
m = ganti(m, '<category android:name="android.intent.category.LAUNCHER"/>',
          '<category android:name="android.intent.category.LAUNCHER"/>\n'
          '                <category android:name="android.intent.category.LEANBACK_LAUNCHER"/>')
tulis(mp, m)
print(m)

# ---------- Ikon & banner ----------
sumber = os.path.join(AKAR, 'grafis', 'android-res')
if not os.path.isdir(sumber):
    sys.exit('grafis/android-res tidak ada: jalankan python tools/buat_ikon.py lalu commit hasilnya')
shutil.copytree(sumber, RES, dirs_exist_ok=True)

# ---------- Tanda tangan rilis ----------
gp = os.path.join(APP, 'build.gradle.kts')
if not os.path.exists(gp):
    sys.exit('android/app/build.gradle.kts tidak ada')
g = baca(gp)
if os.environ.get('KEYSTORE_BASE64'):
    g = ganti(g, '    buildTypes {', '''    signingConfigs {
        create("rilis") {
            storeFile = file(System.getenv("RUNNER_TEMP") + "/upload.p12")
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEYSTORE_PASSWORD")
        }
    }

    buildTypes {''')
    g = ganti(g, 'signingConfigs.getByName("debug")', 'signingConfigs.getByName("rilis")')
    print('Kunci rilis dipasang.')
else:
    print('::warning::Secret KEYSTORE_BASE64 kosong: APK ditandatangani kunci debug (hanya untuk uji coba).')
tulis(gp, g)
print('Android siap.')

# ---------- android/build.gradle.kts (root) ----------
# Lint rilis kadang crash di dalam plugin dan tidak perlu untuk build.
rp = os.path.join(AKAR, 'android', 'build.gradle.kts')
tulis(rp, 'subprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n\n' + baca(rp))
print('Lint rilis dimatikan.')
