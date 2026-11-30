---
name: sohbet-aktar
description: Kota dolduğunda veya oturum başka bir Claude hesabında sürdürülecekken mevcut sohbetin TAMAMINI (amaç, bağlam, kararlar, plan, kritik metin/kod ve tüm dosyalar) tek bir aktarım paketine dönüştürür; sohbet-adi_aktar.md ve dosyalar varsa sohbet-adi_aktar.zip üretir. Kullanıcı "aktar", "aktar [isim]", "sohbeti aktar", "aktarım dosyası oluştur", "devir dosyası hazırla", "diğer hesaba taşı", "kota doluyor/doldu" dediğinde bu skill'i MUTLAKA kullan. Ayrıca kullanıcı bir *_aktar.md veya *_aktar.zip dosyası yükleyip "devam et", "aktarımdan devam", "kaldığımız yerden devam" dediğinde de bu skill'i MUTLAKA kullan (devam protokolü uygulanır). Aktarım dosyası EKSİKSİZ olmalıdır; yeni oturum, eski sohbete erişim olmadan tek başına bu dosyayla devam edebilmelidir ve kritik içerik verbatim taşınır, özetlenerek kaybedilmez.
---

# SOHBET-AKTAR — Oturumlar Arası Devir Skill'i

## Amaç

Kota dolduğunda mevcut sohbeti başka bir Claude hesabında (veya yeni bir sohbette)
**hiçbir bilgi kaybı olmadan** sürdürmek. Skill iki yönlü çalışır:

- **AKTAR modu** (bu sohbette): tam devir paketi üret.
- **DEVAM modu** (yeni sohbette): yüklenen `*_aktar` paketini okuyup kaldığı yerden sür.

Temel ilke: **Aktarım dosyası, eski sohbetin yerine geçer.** Yeni Claude'un
"acaba orada ne konuşulmuştu?" diye soracağı hiçbir şey dışarıda kalmamalıdır.

---

## MOD SEÇİMİ

| Durum | Mod |
|---|---|
| Kullanıcı "aktar" / "aktar <isim>" / "devir dosyası" dedi | **AKTAR** |
| Kullanıcı `*_aktar.md` / `*_aktar.zip` yükledi + "devam et" dedi | **DEVAM** |

---

# AKTAR MODU

## A0 — Ad çözümü

1. Kullanıcı isim verdiyse (`aktar makale-x`) → o ismi kullan.
2. Vermediyse sohbetin ana konusundan kısa bir slug türet.
3. Slug kuralları: küçük harf, Türkçe karakterler ASCII'ye çevrilir
   (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u), boşluk → `-`, en fazla ~40 karakter.
   Örnek: "Mekânsal SFA Makalesi" → `mekansal-sfa-makalesi_aktar.md`

> **Claude Code'da:** `/mnt/user-data` ve `/home/claude` yolları yoktur. Aktarım dosyasını proje klasörüne (`<proje>/<ad>_aktar.md`) yaz; dosya envanterini proje klasöründen ve oturumda düzenlenen dosyalardan çıkar; zip'i de proje klasörüne koy. Proje klasörü buluttaysa diğer bilgisayar dosyayı kendiliğinden görür. Ayrıca ilgili proje kartının **Durum** satırına "aktarım: <dosya>" yaz.

## A1 — Dosya envanteri (bash ile, tahmin etme)

```bash
ls -la /mnt/user-data/uploads/ 2>/dev/null
ls -la /mnt/user-data/outputs/ 2>/dev/null
find /home/claude -maxdepth 2 -type f ! -path "*/aktar_paketi/*" 2>/dev/null
```

- Sohbette adı geçen **her dosyayı** listeyle karşılaştır.
- Diskte bulunamayan ama içeriği sohbette/bağlamda olan dosyalar → **A3'te yeniden üret**.
- Ne diskte ne bağlamda olanlar → aktarım dosyasında "erişilemedi, kullanıcıdan
  yeniden istenecek" notuyla işaretle.

## A2 — İçerik çıkarımı (sohbetin tamamını tara)

Sohbeti baştan sona tarayıp şunları çıkar:

1. **Amaç ve kapsam** — bu sohbet neden açıldı, nihai teslimat ne?
2. **Kronolojik yapılanlar** — tamamlanan her adım, tek satır + sonuç.
3. **Kararlar ve gerekçeleri** — seçilen yöntem/format/dergi/araç + neden;
   reddedilen alternatifler de kısaca (yeni oturum aynı tartışmayı tekrarlamasın).
4. **Kritik içerik (VERBATIM)** — aşağıdaki türlerin **son sürümleri aynen** kopyalanır:
   - üretilen taslak metinler, bölümler, öz/abstract
   - kod blokları, komutlar, API çağrıları
   - tablolar, kaynakça/atıf listeleri, DOI'ler
   - önemli prompt'lar ve kullanıcının verdiği özel talimatlar
   - Ara sürümler yalnızca "vX'te şu değişti" özetiyle geçer.
5. **Kalan işler** — öncelik sıralı, eyleme dönük plan.
6. **Açık sorular** — kullanıcıdan beklenen kararlar/dosyalar.
7. **Aktif ayarlar** — kullanılan skill'ler, üslup tercihleri, kısıtlar
   (örn. "APA 7", "Türkçe akademik dil", "hızlı mod").

### Verbatim kuralı (kesin)

- `...`, `(devamı yukarıda)`, `[kısaltıldı]` gibi kırpmalar **YASAK**.
- Uzun içerik sorun değil; **eksiksizlik > kısalık.** Kullanıcının açık talebi budur.
- Bir içerik hem dosya olarak pakette hem md'de olacaksa: md'de dosya adına
  referans ver, verbatim tekrarı zorunlu değil (dosya zaten pakette).

## A3 — Aktarım dosyasını üret: `<ad>_aktar.md`

Şablon (bölüm başlıkları sabittir, boş bölüm varsa "Yok" yaz, atlamaz):

```markdown
# [SOHBET ADI] — Oturum Aktarım Dosyası
> Bu dosya bir Claude oturumunun tam devridir. Eski sohbete erişim yoktur;
> bu dosya onun yerine geçer.

## 0. Yeni Claude'a Talimat (önce bunu uygula)
1. Bu dosyanın TAMAMINI oku, sonra yanıt ver.
2. Zip ekliyse içindeki dosyaları 6. bölümdeki envanterle doğrula.
3. Tamamlanmış adımları (bölüm 3) YENİDEN YAPMA.
4. Kararları (bölüm 4) sorgulamadan devral; değişiklik ancak kullanıcı isterse.
5. Kullanıcıya yalnızca 8. bölümdeki açık soruları sor, başka şey sorma.
6. İlk işin: bölüm 7'deki 1 numaralı kalan iş.

## 1. Künye
- Aktarım tarihi: …
- Konu: …
- Kullanılan skill'ler / modlar: …
- Aktif ayarlar ve kısıtlar: …

## 2. Amaç ve Kapsam
…

## 3. Şu Ana Kadar Yapılanlar (kronolojik)
- [x] …

## 4. Alınan Kararlar ve Gerekçeleri
| Karar | Gerekçe | Reddedilen alternatif |
|---|---|---|

## 5. Kritik İçerik (verbatim, son sürümler)
### 5.1 …
…

## 6. Dosya Envanteri
| Dosya | Kaynak | Durum | İçerik özeti |
|---|---|---|---|
| x.docx | kullanıcı yükledi | zip'te | … |
| y.py | bu oturumda üretildi | zip'te | … |
| z.pdf | adı geçti | ERİŞİLEMEDİ — kullanıcıdan iste | … |

## 7. Kalan İşler / Plan (öncelik sıralı)
1. …

## 8. Açık Sorular / Kullanıcıdan Beklenenler
- …

## 9. Devam Mesajı (kullanıcı için kopyala-yapıştır)
> Ekteki paket önceki Claude oturumumun aktarımıdır. İçindeki
> `<ad>_aktar.md` dosyasını tamamen oku, 0. bölümdeki talimatı uygula
> ve kaldığımız yerden devam et.
```

## A4 — Paketleme

```bash
mkdir -p /home/claude/aktar_paketi
# aktar.md + envanterdeki tüm erişilebilir dosyaları kopyala
# diskte olmayan ama bağlamda olan dosyaları burada yeniden üret
cd /home/claude/aktar_paketi && zip -r "/mnt/user-data/outputs/<ad>_aktar.zip" .
cp <ad>_aktar.md /mnt/user-data/outputs/
```

- **Tek dosya varsa** (yalnızca md): zip'e gerek yok, sadece md ver.
- **Birden çok dosya varsa**: hem zip'i hem md'yi ayrıca ver (md'yi zip'siz de
  açabilsin).

## A5 — Doğrulama döngüsü (teslimden önce, kod ve okumayla)

| Kapı | Kontrol | FAIL ise |
|---|---|---|
| D1 Envanter | Sohbette adı geçen her dosya ya zip'te ya "erişilemedi" satırında | Ekle/işaretle |
| D2 Verbatim | md içinde `...`, `[kısaltıldı]`, kırpılmış kod bloğu yok; son sürümler tam | Tamamla |
| D3 Bağımsızlık | Yalnızca md'yi okuyan biri, ilk 3 kalan işi ve tüm kararları çıkarabilir mi? | Eksik bağlamı ekle |
| D4 Ad/format | Dosya adları `<slug>_aktar.md/.zip` kalıbında; şablonun 9 bölümü de var | Düzelt |
| D5 Zip bütünlüğü | `unzip -l` çıktısı envanterle birebir | Yeniden paketle |

Tüm kapılar PASS olana kadar düzelt → tekrar kontrol et. Sonra `present_files`
ile teslim et ve kullanıcıya tek cümle söyle: *"Yeni sohbete zip'i yükleyip
md'nin 9. bölümündeki mesajı yapıştırman yeterli."*

---

# DEVAM MODU (yeni oturumda)

1. Yüklenen `*_aktar.md`'yi (zip'se önce aç) **tamamen** oku.
2. Bölüm 0 talimatını uygula; bölüm 6 envanterini gelen dosyalarla doğrula,
   eksik varsa yalnızca eksikleri kullanıcıdan iste.
3. Kullanıcıya 2-3 satırlık durum özeti ver: "Devraldım: [amaç]. Tamamlanan:
   [n adım]. Sıradaki iş: [bölüm 7, madde 1]. Başlıyor muyum?"
4. Onay gelince bölüm 7'den itibaren çalış. Bölüm 3'teki işleri tekrarlama,
   bölüm 4'teki kararları yeniden tartışmaya açma.

---

## Kenar Durumlar

- **Çok uzun sohbet:** Eksiksizlik önceliklidir; md büyürse büyür. Yalnızca
  gerçekten yinelenen ara sürümler özetlenir.
- **Sohbet ortasında birden çok proje:** Kullanıcıya sor: "Hepsini tek pakete mi,
  yoksa yalnızca X'i mi aktarayım?"
- **Kota her an bitebilir:** Kullanıcı "hızlı aktar" derse D-kapılarını tek geçişte
  uygula, ama D1 ve D2'den asla vazgeçme.
- **Hassas veri:** API anahtarı, şifre, kişisel veri md'ye YAZILMAZ; yerine
  "[vault: ANAHTAR_ADI]" referansı konur.
