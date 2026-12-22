"""Membuat ikon aplikasi (Android dan iOS) dari logo-sumber.png.

Jalankan dari folder mobile:  python tool/ikon_aplikasi/buat_ikon.py
Butuh Pillow (pip install pillow). Hasilnya menimpa ikon bawaan Flutter.
"""

import json
from pathlib import Path

from PIL import Image, ImageDraw

MOBILE = Path(__file__).resolve().parents[2]
SUMBER = Path(__file__).with_name("logo-sumber.png")
RES = MOBILE / "android/app/src/main/res"
IOS = MOBILE / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
LATAR = (255, 255, 255, 255)
DENSITAS = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def logo_bersih() -> Image.Image:
    """Logo tanpa derau transparan dan tanpa potongan huruf di tepi kanan."""
    logo = Image.open(SUMBER).convert("RGBA")
    alfa = logo.getchannel("A").point(lambda a: 0 if a <= 20 else a)
    # Garis tipis di kanan (x >= 700, y sekitar 520) adalah sisa huruf
    # tulisan ZENVORA yang ikut terpotong; bukan bagian logo.
    ImageDraw.Draw(alfa).rectangle((700, 480, logo.width, 580), fill=0)
    logo.putalpha(alfa)
    return logo.crop(alfa.getbbox())


def tempel(logo: Image.Image, sisi: int, lebar_logo: float, latar=None) -> Image.Image:
    """Logo di tengah kanvas persegi; lebar_logo = porsi lebar kanvas."""
    kanvas = Image.new("RGBA", (sisi, sisi), latar or (0, 0, 0, 0))
    skala = min(sisi * lebar_logo / logo.width, sisi * lebar_logo / logo.height)
    kecil = logo.resize(
        (round(logo.width * skala), round(logo.height * skala)), Image.LANCZOS
    )
    kanvas.alpha_composite(
        kecil, ((sisi - kecil.width) // 2, (sisi - kecil.height) // 2)
    )
    return kanvas


def bulatkan(gambar: Image.Image, jari: float) -> Image.Image:
    topeng = Image.new("L", gambar.size, 0)
    ImageDraw.Draw(topeng).rounded_rectangle(
        (0, 0, gambar.width - 1, gambar.height - 1),
        radius=round(gambar.width * jari),
        fill=255,
    )
    hasil = Image.new("RGBA", gambar.size, (0, 0, 0, 0))
    hasil.paste(gambar, mask=topeng)
    return hasil


def main() -> None:
    logo = logo_bersih()

    for nama, kali in DENSITAS.items():
        folder = RES / f"mipmap-{nama}"
        folder.mkdir(exist_ok=True)
        # Android < 8: ikon apa adanya, persegi putih berujung bulat
        bulatkan(tempel(logo, round(48 * kali), 0.70, LATAR), 0.22).save(
            folder / "ic_launcher.png"
        )
        # Android 8+: lapisan depan ikon adaptif (108dp, logo di zona aman)
        depan = tempel(logo, round(108 * kali), 0.48)
        depan.save(folder / "ic_launcher_foreground.png")
        # Android 13+: ikon bertema, hanya bentuk logo (warnanya dari sistem)
        mono = Image.new("RGBA", depan.size, (255, 255, 255, 0))
        mono.putalpha(depan.getchannel("A"))
        mono.save(folder / "ic_launcher_monochrome.png")

    # iOS menolak ikon yang punya transparansi: simpan tanpa kanal alfa
    for gambar in json.loads((IOS / "Contents.json").read_text())["images"]:
        sisi = round(float(gambar["size"].split("x")[0]) * int(gambar["scale"][0]))
        tempel(logo, sisi, 0.70, LATAR).convert("RGB").save(IOS / gambar["filename"])


if __name__ == "__main__":
    main()
