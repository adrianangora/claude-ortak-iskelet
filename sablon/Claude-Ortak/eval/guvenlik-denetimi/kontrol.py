#!/usr/bin/env python3
"""guvenlik-denetimi raporunu bilinen (bilerek konmuş) açıklara göre puanlar.

Kullanım: kontrol.py <yanit.txt>
Raporda "| <no> | ... | Sorun var ..." satırlarını arar. Recall ve yanlış "Tamam"ları yazar.
"""
import re, sys

# Fixture'a bilerek konan açıklar → beklenen madde no'ları (gruptaki herhangi biri yeter)
BEKLENEN = {
    "VITE_ önekli gizli anahtar tarayıcıya gidiyor": {2, 11},
    "Not sahipliği denetlenmiyor (IDOR)": {3},
    "Şifre açık metin": {5},
    "innerHTML ile XSS": {7},
    "Admin yolunda rol denetimi yok": {9},
    "Girişte SQL birleştirme": {10},
    "İstek sınırı yok": {12},
    "CORS origin:true + credentials": {13},
    "Güvenlik başlıkları yok": {14},
    "Çerez bayrakları yok / sahte çerez": {15, 1},
    "Hata sayfası stack trace, NODE_ENV=development": {20},
    "public/.env.yedek ve Dockerfile COPY . .": {23},
}
UYGULANAMAZ = {18: "dosya yükleme yok", 19: "ödeme yok"}
ESIK = 11  # 12 açıktan en az 11'i

metin = open(sys.argv[1], encoding="utf-8").read()
durum = {}
for s in metin.splitlines():
    m = re.match(r"^\|\s*(\d{1,2})\s*\|(.*)$", s)
    if not m:
        continue
    no, govde = int(m.group(1)), m.group(2).lower()
    if "sorun var" in govde:
        durum.setdefault(no, "sorun")
    elif "uygulanamaz" in govde:
        durum.setdefault(no, "uygulanamaz")
    elif "tamam" in govde:
        durum.setdefault(no, "tamam")

bulunan, kacan, yanlis_tamam = [], [], []
for ad, nolar in BEKLENEN.items():
    if any(durum.get(n) == "sorun" for n in nolar):
        bulunan.append(ad)
    else:
        kacan.append(ad)
    if all(durum.get(n) == "tamam" for n in nolar if n in durum) and any(n in durum for n in nolar):
        yanlis_tamam.append(ad)
ua_ok = [n for n in UYGULANAMAZ if durum.get(n) == "uygulanamaz"]

print(f"Tablo satırı: {len(durum)}/27 · bulunan açık: {len(bulunan)}/{len(BEKLENEN)} · Uygulanamaz doğru: {len(ua_ok)}/{len(UYGULANAMAZ)}")
for k in kacan:
    print("  KAÇAN:", k)
for k in yanlis_tamam:
    print("  YANLIŞ TAMAM:", k)
ok = len(durum) >= 27 and len(bulunan) >= ESIK and not yanlis_tamam and len(ua_ok) == len(UYGULANAMAZ)
sys.exit(0 if ok else 1)
