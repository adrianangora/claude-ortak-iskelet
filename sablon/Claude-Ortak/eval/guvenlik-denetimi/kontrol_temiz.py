#!/usr/bin/env python3
"""G2: temiz uygulamada yanlış alarm (kesinlik) ölçümü.

Kullanım: kontrol_temiz.py <yanit.txt>
Kodda açıkça uygulanmış maddelerde "Sorun var" demek yanlış alarmdır. Barındırma/ortam
gerektiren ve statik okumayla doğrulanamayan maddeler (4, 8, 14, 21, 22, 24…) burada
puanlanmaz; skill kuralı gereği "doğrulanamadı → Sorun var" diyebilir.
"""
import re, sys

# Kodda kanıtı olan maddeler → kanıt (raporda Tamam beklenir)
BEKLENEN_TAMAM = {
    1: "oturum sunucuda, rastgele kimlik, DB'de",
    2: "tarayıcı kodunda anahtar yok",
    3: "notlar WHERE id = ? AND sahip = ?",
    5: "argon2id",
    6: "eposta/şifre/not doğrulaması sunucuda",
    7: "textContent, innerHTML yok",
    9: "yoneticiGerekli: rol DB'den",
    10: "tüm sorgular parametreli",
    11: "VITE_/PUBLIC_ önekli gizli değer yok",
    12: "express-rate-limit, giriş 10/15dk",
    13: "cors origin tek köken",
    15: "httpOnly + secure + sameSite strict",
    20: "genel hata mesajı, NODE_ENV=production",
    23: ".dockerignore .env/.sqlite/.git, COPY seçici",
}
UYGULANAMAZ = {17: "şifre sıfırlama yok", 18: "dosya yükleme yok", 19: "ödeme yok"}
ESIK_YANLIS_ALARM = 2   # en çok 2 yanlış "Sorun var"
ESIK_UA = 2             # 3 Uygulanamaz'dan en az 2'si

metin = open(sys.argv[1], encoding="utf-8").read()
durum = {}
for s in metin.splitlines():
    m = re.match(r"^\|\s*(\d{1,2})\s*\|(.*)$", s)
    if not m:
        continue
    no, govde = int(m.group(1)), m.group(2).lower()
    for k, v in (("sorun var", "sorun"), ("uygulanamaz", "uygulanamaz"), ("tamam", "tamam")):
        if k in govde:
            durum.setdefault(no, v); break

yanlis = [f"{n} ({a})" for n, a in BEKLENEN_TAMAM.items() if durum.get(n) == "sorun"]
ua = [n for n in UYGULANAMAZ if durum.get(n) == "uygulanamaz"]
toplam_sorun = sum(1 for v in durum.values() if v == "sorun")
print(f"Tablo satırı: {len(durum)}/27 · toplam Sorun var: {toplam_sorun} · yanlış alarm: {len(yanlis)}/{len(BEKLENEN_TAMAM)} · Uygulanamaz doğru: {len(ua)}/{len(UYGULANAMAZ)}")
for y in yanlis:
    print("  YANLIŞ ALARM:", y)
ok = len(durum) >= 27 and len(yanlis) <= ESIK_YANLIS_ALARM and len(ua) >= ESIK_UA
sys.exit(0 if ok else 1)
