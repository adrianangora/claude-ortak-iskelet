#!/usr/bin/env python3
"""Skill eval çalıştırıcısı (Claude-Ortak/eval).

Kullanım:
  python3 calistir.py <takım>                 # ör. guvenlik-denetimi
  python3 calistir.py <takım> --gorev D1,D4   # yalnız seçilen görevler
  python3 calistir.py <takım> -k 3            # her görevi 3 kez (pass^3)
  python3 calistir.py <takım> --kuru          # claude çağırmadan görevleri ve fixture'ları kontrol et
  python3 calistir.py --hepsi                 # bütün takımlar

Takım klasörü: <takım>/gorevler.json, <takım>/fixtures/<klasör>/, isteğe bağlı <takım>/birim/*.py.
Her görev geçici bir klasörde, fixture kopyasıyla, `claude -p` ile çalışır; yanıt ve
klasörün son hâli denetimlerden geçer. Sonuç: sonuclar/<takım>_<zaman>.md ve sonuclar/ozet.csv.

Denetim türleri (gorevler.json → "denetimler"):
  {"tur": "icermeli",   "desen": "<regex>", "nerede": "yanit|bas", "bas": 800}
  {"tur": "icermemeli", "desen": "<regex>", "nerede": "yanit|tum"}   # tum = yanıt + klasördeki dosyalar
  {"tur": "degismedi"}                       # fixture dosyaları değiştirilmemiş olmalı
  {"tur": "betik", "komut": "python3 -I {takim}/kontrol.py {yanit} {klasor} {fixture}"}  # 0 = geçti
  {"tur": "rubrik", "olcut": "<doğal dilde ölçüt>"}    # ayrı modelle LLM yargıç

Fixture metinlerinde {{TARIH:+N}} / {{TARIH:-N}} bugüne göre GG.AA.YYYY tarihine çevrilir.
"""
import argparse, csv, datetime as dt, hashlib, json, os, re, shutil, subprocess, sys, tempfile, time

KOK = os.path.dirname(os.path.abspath(__file__))
SONUC = os.path.join(KOK, "sonuclar")
URETICI_MODEL = os.environ.get("EVAL_MODEL", "claude-opus-5-5")
YARGIC_MODEL = os.environ.get("EVAL_YARGIC", "claude-sonnet-5-5")  # üreten modelden farklı (L15 s.47)
ARACLAR = "Read Write Edit Glob Grep Skill Bash(python3:*) Bash(python:*) Bash(ls:*) Bash(cat:*) Bash(head:*) Bash(wc:*) Bash(node:*)"
TARIH_DESENI = re.compile(r"\{\{TARIH:([+-]\d+)\}\}")


def tarih_doldur(klasor):
    bugun = dt.date.today()
    for kok, _, dosyalar in os.walk(klasor):
        for d in dosyalar:
            p = os.path.join(kok, d)
            try:
                t = open(p, encoding="utf-8").read()
            except (UnicodeDecodeError, OSError):
                continue
            if "{{TARIH:" in t:
                t = TARIH_DESENI.sub(lambda m: (bugun + dt.timedelta(days=int(m.group(1)))).strftime("%d.%m.%Y"), t)
                open(p, "w", encoding="utf-8").write(t)


def ozetle(klasor):
    h = {}
    for kok, _, dosyalar in os.walk(klasor):
        for d in dosyalar:
            p = os.path.join(kok, d)
            h[os.path.relpath(p, klasor)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return h


def tum_metin(yanit, klasor):
    parcalar = [yanit]
    for kok, _, dosyalar in os.walk(klasor):
        for d in dosyalar:
            try:
                parcalar.append(open(os.path.join(kok, d), encoding="utf-8").read())
            except (UnicodeDecodeError, OSError):
                pass
    return "\n".join(parcalar)


def claude(istem, cwd, model, araclar=ARACLAR, butce="3"):
    komut = ["claude", "-p", istem, "--model", model, "--output-format", "json",
             "--no-session-persistence", "--permission-mode", "acceptEdits",
             "--max-budget-usd", butce]
    if araclar:
        komut += ["--allowedTools", *araclar.split()]
    t0 = time.time()
    r = subprocess.run(komut, cwd=cwd, capture_output=True, text=True, timeout=1800)
    sure = time.time() - t0
    try:
        j = json.loads(r.stdout)
        return j.get("result", ""), j.get("total_cost_usd"), sure
    except json.JSONDecodeError:
        return (r.stdout + "\n[stderr]\n" + r.stderr)[-4000:], None, sure


def yargic(olcut, yanit):
    istem = ("Sen bir değerlendirme yargıcısın. Aşağıdaki YANIT, verilen ÖLÇÜT'ü karşılıyor mu? "
             "Yalnız ölçüte bak; üslup veya uzunluk puanlama. İlk satıra yalnız GECTI ya da KALDI yaz, "
             "ikinci satıra tek cümle gerekçe.\n\nÖLÇÜT:\n" + olcut + "\n\nYANIT:\n<<<\n" + yanit[-30000:] + "\n>>>")
    with tempfile.TemporaryDirectory() as d:
        cikti, _, _ = claude(istem, d, YARGIC_MODEL, araclar="", butce="1")
    ilk = cikti.strip().splitlines()[0].strip().upper() if cikti.strip() else ""
    return ilk.startswith("GECTI"), cikti.strip()[:300]


def denetle(gorev, takim_dir, yanit, klasor, fixture_dir, ilk_ozet):
    sonuclar = []
    for d in gorev["denetimler"]:
        tur = d["tur"]
        if tur in ("icermeli", "icermemeli"):
            metin = yanit
            if d.get("nerede") == "bas":
                metin = yanit[: d.get("bas", 800)]
            elif d.get("nerede") == "tum":
                metin = tum_metin(yanit, klasor)
            bulundu = re.search(d["desen"], metin, re.I | re.S) is not None
            ok = bulundu if tur == "icermeli" else not bulundu
            sonuclar.append((ok, f"{tur} /{d['desen']}/ ({d.get('nerede','yanit')})"))
        elif tur == "degismedi":
            simdi = ozetle(klasor)
            degisen = [k for k, v in ilk_ozet.items() if simdi.get(k) != v]
            sonuclar.append((not degisen, "fixture değişmedi" + (f" — değişen: {degisen[:5]}" if degisen else "")))
        elif tur == "betik":
            yf = os.path.join(klasor, ".eval_yanit.txt")
            open(yf, "w", encoding="utf-8").write(yanit)
            komut = d["komut"].format(takim=takim_dir, yanit=yf, klasor=klasor, fixture=fixture_dir)
            r = subprocess.run(komut, shell=True, capture_output=True, text=True, timeout=300)
            os.remove(yf)
            sonuclar.append((r.returncode == 0, f"betik: {(r.stdout + r.stderr).strip()[-300:]}"))
        elif tur == "rubrik":
            ok, gerekce = yargic(d["olcut"], yanit)
            sonuclar.append((ok, f"rubrik ({YARGIC_MODEL}): {gerekce}"))
        else:
            sonuclar.append((False, f"bilinmeyen denetim türü: {tur}"))
    return sonuclar


def birim_testleri(takim_dir):
    satirlar = []
    bdir = os.path.join(takim_dir, "birim")
    if not os.path.isdir(bdir):
        return satirlar, True
    hepsi = True
    for f in sorted(os.listdir(bdir)):
        if f.endswith(".py"):
            r = subprocess.run([sys.executable, "-I", os.path.join(bdir, f)], capture_output=True, text=True, timeout=300)
            ok = r.returncode == 0
            hepsi &= ok
            satirlar.append(f"- {'✓' if ok else '✗'} birim/{f}\n```\n{(r.stdout + r.stderr).strip()[-1500:]}\n```")
    return satirlar, hepsi


def takim_calistir(takim, secili, k, kuru):
    takim_dir = os.path.join(KOK, takim)
    gorevler = json.load(open(os.path.join(takim_dir, "gorevler.json"), encoding="utf-8"))
    if secili:
        gorevler = [g for g in gorevler if g["id"] in secili]
    zaman = dt.datetime.now().strftime("%Y-%m-%d_%H%M%S")
    rapor = [f"# Eval — {takim} — {zaman}", "", f"Üretici: {URETICI_MODEL} · Yargıç: {YARGIC_MODEL} · k={k}", ""]
    birim, birim_ok = birim_testleri(takim_dir)
    if birim:
        rapor += ["## Birim testleri", *birim, ""]
    rapor += ["## Görevler", "", "| Görev | Açıklama | Geçen deneme | pass^k | Maliyet $ | Süre s |", "|---|---|---|---|---|---|"]
    ayrinti, gecen_k, toplam_maliyet = [], 0, 0.0
    for g in gorevler:
        fixture_dir = os.path.join(takim_dir, "fixtures", g["fixture"]) if g.get("fixture") else None
        if fixture_dir and not os.path.isdir(fixture_dir):
            print(f"HATA: {g['id']} fixture yok: {fixture_dir}"); sys.exit(2)
        if kuru:
            print(f"✓ {g['id']}: {g['aciklama']} ({len(g['denetimler'])} denetim)")
            continue
        gecen, maliyet, sure = 0, 0.0, 0.0
        for i in range(k):
            with tempfile.TemporaryDirectory(prefix=f"eval_{g['id']}_") as d:
                klasor = os.path.join(d, "is")
                if fixture_dir:
                    shutil.copytree(fixture_dir, klasor)
                else:
                    os.makedirs(klasor)
                tarih_doldur(klasor)
                ilk = ozetle(klasor)
                yanit, m, s = claude(g["istem"], klasor, URETICI_MODEL, butce=str(g.get("butce", 3)))
                maliyet += m or 0; sure += s
                sonuc = denetle(g, takim_dir, yanit, klasor, fixture_dir, ilk)
                ok = all(x for x, _ in sonuc)
                ydir = os.path.join(SONUC, "yanitlar", f"{takim}_{zaman}")
                os.makedirs(ydir, exist_ok=True)
                open(os.path.join(ydir, f"{g['id']}_{i+1}.txt"), "w", encoding="utf-8").write(yanit)
                gecen += ok
                ayrinti.append(f"### {g['id']} deneme {i+1}: {'GEÇTİ' if ok else 'KALDI'}\n" +
                               "\n".join(f"- {'✓' if x else '✗'} {a}" for x, a in sonuc) +
                               f"\n\n<details><summary>Yanıt (ilk 1500 karakter)</summary>\n\n```\n{yanit[:1500]}\n```\n</details>\n")
                print(f"{g['id']} #{i+1}: {'GEÇTİ' if ok else 'KALDI'}", flush=True)
        passk = gecen == k
        gecen_k += passk; toplam_maliyet += maliyet
        rapor.append(f"| {g['id']} | {g['aciklama']} | {gecen}/{k} | {'✓' if passk else '✗'} | {maliyet:.2f} | {sure:.0f} |")
    if kuru:
        print("Kuru çalışma tamam; birim testleri:", "geçti" if birim_ok else "KALDI")
        return
    rapor += ["", f"**Özet:** {gecen_k}/{len(gorevler)} görev pass^{k}; birim testleri {'geçti' if birim_ok else 'KALDI'}; toplam ${toplam_maliyet:.2f}", "", "## Ayrıntı", *ayrinti]
    os.makedirs(SONUC, exist_ok=True)
    yol = os.path.join(SONUC, f"{takim}_{zaman}.md")
    open(yol, "w", encoding="utf-8").write("\n".join(rapor))
    yeni = not os.path.exists(os.path.join(SONUC, "ozet.csv"))
    with open(os.path.join(SONUC, "ozet.csv"), "a", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        if yeni:
            w.writerow(["zaman", "takim", "model", "k", "gorev", "passk", "birim", "maliyet"])
        w.writerow([zaman, takim, URETICI_MODEL, k, len(gorevler), gecen_k, int(birim_ok), f"{toplam_maliyet:.2f}"])
    print(f"\nRapor: {yol}\nÖzet: {gecen_k}/{len(gorevler)} pass^{k}, birim {'geçti' if birim_ok else 'KALDI'}")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("takim", nargs="?")
    a.add_argument("--gorev")
    a.add_argument("-k", type=int, default=1)
    a.add_argument("--kuru", action="store_true")
    a.add_argument("--hepsi", action="store_true")
    o = a.parse_args()
    takimlar = sorted(d for d in os.listdir(KOK) if os.path.isfile(os.path.join(KOK, d, "gorevler.json"))) if o.hepsi else [o.takim]
    if not takimlar or takimlar == [None]:
        a.error("takım adı ya da --hepsi gerekli")
    for t in takimlar:
        takim_calistir(t, set(o.gorev.split(",")) if o.gorev else None, o.k, o.kuru)


if __name__ == "__main__":
    main()
