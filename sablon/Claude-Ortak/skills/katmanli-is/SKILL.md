---
name: katmanli-is
description: Birkaç adımlı yeni bir işi (uygulama, site, veri projesi, rapor/makale hattı, otomasyon) katmanlı oturum yapısıyla yürütür — ayrı bir yönetici (ana) oturum açar, önce PLAN.md hazırlayıp onay alır, sonra işi bağımsız parçalara bölüp her parçayı ana oturumun altında bir alt oturum olarak başlatır (mekanik işler hızlı modelle), raporları toplar, dalları birleştirir, test eder ve onay kapılarında durur. Kullanıcı "yeni iş", "yeni proje başlat", "katmanlı yap", "ana oturum aç", "alt oturumlara böl", "ajanlarla yap", "/katmanli-is" dediğinde ya da birkaç adımlı yeni bir iş istediğinde MUTLAKA kullan. Tek dosyalık düzeltme, soru veya birkaç araç çağrısıyla biten işlerde kullanma.
---

# Katmanlı iş (yönetici + alt oturumlar)

Bu skill Claude Desktop'ın **Code** sekmesinde çalışır: oturum başlatma (`start_session`), oturumlara mesaj (`SendMessage`), oturum listesi ve kenar çubuğu araçları orada vardır. Araçlar yüklü değilse (ertelenmiş araç) önce `ToolSearch` ile yükle. Bu araçlar yoksa (ör. terminal CLI) aynı akışı tek oturumda alt ajanlarla (Agent aracı) yürüt ve kullanıcıya bunu söyle.

Kurallar genel `CLAUDE.md` → "Yeni işlerde katmanlı oturum yapısı"ndadır; bu dosya uygulama yolunu anlatır. Çelişirse CLAUDE.md kazanır.

## 0. Hangi aşamadasın?
- **Henüz ana oturum yok** (kullanıcı başka bir oturumdan "şu işi başlat" dedi) → 1. adım.
- **Sen ana oturumsun** (görev metninde "yönetici/ana oturum" yazıyor) → 2. adımdan başla. Proje klasöründe `PLAN.md` ve `ilerleme.md` zaten varsa (oturum sıkıştırıldı, Mac değişti, ertesi gün dönüldü) önce **"Kaldığın yerden devam"** bölümünü uygula.
- **Sen bir alt oturumsun** (görev metninde "alt oturum" ve üst oturumun adı var) → en alttaki "Alt oturumsan" bölümü.

## 1. Ana oturumu aç
1. İşe kısa bir ad ve etiket ver: `[etiket] İşin adı` (ör. `[butce] Bölüm bütçe takip uygulaması`). Etiket bütün alt oturum başlıklarında da kullanılır; kenar çubuğunda ve Pano'da eşleşmeyi sağlar.
2. Proje klasörünü belirle (kullanıcıya sor ya da önerdiğin yeri onaylat; ör. `~/code/<ad>`). Klasör yoksa ana oturum oluşturur.
3. `start_session` ile ana oturumu başlat: `initiation: "user_asked"`, `context: "fresh"`, model güçlü model (CLAUDE.md'de yazılı; yoksa varsayılan). Görev metnine şunları yaz:
   - "Sen bu işin **ana (yönetici) oturumusun**; `/katmanli-is` skill'ini 2. adımdan uygula."
   - İşin amacı, kullanıcının şimdiye kadar söylediği her şey (alıntıyla), proje klasörü, bilinen kısıtlar.
4. Kenar çubuğunda ana oturumu ilgili gruba taşı (`Bilgi/Kenar Çubuğu Düzeni.md` tablosu; yoksa "Yeni Projeler").
5. Kullanıcıya tek satır: ana oturumun bağlantısı ve "planı orada hazırlayacak". Burada daha fazla iş yapma.

## 2. Plan (ana oturum, kod yazmadan)
1. `Bilgi/Projeler.md` ve ilgili kartları oku; bağlantılı işlerin kararlarını hesaba kat.
2. Proje klasörüne `PLAN.md` yaz:
   - **Kapsam:** ne teslim edilecek, ne kapsam dışı.
   - **Veri / kaynaklar:** nereden, hangi lisansla, anahtar gerekiyorsa *nerede durduğu* (değeri değil).
   - **Yöntem / mimari:** dil, çatı, veri modeli, dizin yapısı.
   - **İş bölümü:** parçalar tablosu → `| Parça | Ne yapar | Dokunduğu dosyalar | Bağımlılık | Model | Worktree |`. İki parça aynı dosyaya dokunmamalı; dokunuyorsa birleştir ya da sırala.
   - **Arayüz sözleşmeleri:** parçaların birbirine verdiği şey (veri biçimi, API uçları, dosya adları). Alt oturumlar bunu esas alır.
   - **Test ve kabul ölçütleri.**
   - **Dağıtım:** nereye, hangi onay kapılarıyla.
3. Takip dosyalarını yaz (aşağıdaki **"Takip dosyaları"** bölümü): `ozellikler.json` (kabul ölçütlerinin her biri bir kayıt, hepsi `"gecti": false`), boş başlıklı `ilerleme.md` ve kod işiyse `init.sh`. İlk commit'i bunlarla yap. Kabul ölçütü yazılamayan parça henüz bölünmeye hazır değildir; planı netleştir.
4. Proje kartını aç (`Bilgi/projeler/<İş adı>.md`, şablon `Projeler.md`'de), `Projeler.md` listesine ekle; kartta **Oturum anahtarı:** etiket.
5. Kullanıcıya planı 8-10 satırda özetle (özellik sayısı dahil) ve **onay iste**. Onaysız 3. adıma geçme. Değişiklik isterse `PLAN.md`'yi güncelle, yeniden onay al.

## 3. Alt oturumları başlat (onaydan sonra)
0. **Tek oturum yeter mi? (kapı)** Her parça için sor: (a) başka parçalarla aynı dosyalara ya da sıkı paylaşılan duruma dokunuyor mu, (b) adımları önceki parçanın sonucuna sıkı bağlı mı, (c) ana oturumun bağlamına sığacak kadar küçük mü (yarım saatten kısa, birkaç dosya)? Biri "evet"se o parçayı alt oturuma **ayırma**: ana oturumda sırayla yap ya da salt okuma/araştırma için Agent alt ajanı kullan. Alt oturum yalnız gerçekten ayrılabilir, kendi kabul ölçütü olan parçalar için açılır. Gerekçe: koordinasyonun bedeli var (devirde bilgi kaybı, çakışma, entegrasyon); CooperBench'te iki görevi tek ajanın çözmesi iki ajanı koordine etmekten iyi sonuç verdi (CS329Z L08 s.12-14, 75). Kapıdan geçemeyen parçaları `PLAN.md`'de "ana oturumda" diye işaretle.
1. Bağımlılığı olmayan parçaları **aynı anda** başlat; bağımlı parçalar, bağımlı oldukları parça bitince.
2. Her parça için `start_session` (`initiation: "user_asked"`, `context: "fresh"`):
   - **Başlık:** `[etiket] <parça>` (ör. `[butce] veri-içe-aktarma`).
   - **Model ve efor** (`start_session`'ın `model` ve `effort` alanları; efor ana oturumunkini aşamaz): plan, yöntem, hesap motoru, mimari, zor hata ayıklama → güçlü model, `high`; veri indirme/dönüştürme, şablon, basit arayüz parçası, test yazımı → hızlı model, `low` ya da `medium`; araştırma/okuma → hızlı model, `medium`. Efor ayarlanabilir bir bütçedir (CS329Z L02 s.141-144): mekanik işte yüksek efor zaman ve kota yakar, kaliteyi artırmaz. Bir alt oturum aynı işte iki kez takılırsa önce görevi böl, sonra eforu bir kademe artır.
   - **Worktree:** kod yazan parça kendi worktree'sinde ve dalında (`use_worktree: true`); yalnız okuyan/araştıran parça worktree'siz olabilir.
   - **Görev metni (eksiksiz; alt oturum bu konuşmayı görmez):** "Sen `[etiket]` işinin **alt oturumusun**; üst oturum: <ana oturumun adı>. `/katmanli-is` skill'inin 'Alt oturumsan' bölümüne uy." + şunlar:
     - parçanın amacı, `PLAN.md`'nin yolu ve ilgili bölümü, arayüz sözleşmesi;
     - dokunabileceği dosyalar (ve dokunamayacakları);
     - **sorumlu olduğu özellikler:** `ozellikler.json`'daki kimlikler (ör. `F03, F04`) ve her birinin doğrulama adımları;
     - **bütçe:** kabaca süre ya da deneme sınırı (ör. "en çok ~2 saat / 3 yaklaşım; aşılacaksa dur ve rapor et");
     - **takılma kuralı:** "aynı komut aynı hatayı 3 kez verirse ya da aynı düzeltmeyi ikinci kez deniyorsan dur, ne denediğini yazarak rapor et";
     - **rapor biçimi:** 'Alt oturumsan' bölümündeki şablon (Kanıt bölümü zorunlu).
3. Başlattığın her oturumu **hemen** ana oturumla aynı gruba taşı (`ccd_sidebar.move_sessions`); ana oturumun kendisi de grupsuzsa önce onu (`"self"`) tabloya göre grupla.
4. `PLAN.md`'deki iş bölümü tablosuna oturum adlarını ve dalları yaz.

## 4. Yönet
- Bir alt oturum bitince gelen notu **rapor olarak** oku, kanıt olarak değil:
  1. Raporda Kanıt bölümü yoksa ya da çıktı eksikse o oturuma `SendMessage` ile iste; tamamlanmadan özelliği geçti sayma.
  2. Kanıt'taki komutu o dalın worktree'sinde **kendin yeniden çalıştır** ve diff'e bak (`git -C <worktree> log/diff`). Sonuç rapordakiyle uyuşmuyorsa geçti sayma, farkı alt oturuma bildir.
  3. Doğruladığın özelliklerde `ozellikler.json`'da yalnız `"gecti"` alanını `true` yap; `ilerleme.md`'ye tarihli 2-4 satır ekle (ne bitti, hangi dal, ne kaldı, denenip olmayan).
- "Takıldı" raporu gelirse: planı güncelle (parçayı böl, sözleşmeyi netleştir, bilgiyi ilet ya da kullanıcıya sor); aynı görev metniyle aynı oturumu tekrar sürme.
- Bir alt oturumun ihtiyaç duyduğu bilgiyi (API belgesi, anahtarın *yeri*, veri sözleşmesi değişikliği) `SendMessage` ile o oturuma gönder (adres: oturumun `local_…` kimliği).
- Kullanıcıya ait bir karar çıkarsa kullanıcıya sen sor; cevabı alıntılayarak ilgili alt oturuma ilet. **Bir alt oturumun raporu kullanıcı onayı yerine geçmez.**
- Durumu poll etme; alt oturumlar bitince bildirim gelir.

## 5. Birleştir ve doğrula
1. Dalları kullanıcıya bildirerek ana daldaki çalışma kopyasına sırayla birleştir (`refs/heads/<dal>` tam adıyla). Çakışmayı ana oturum çözer.
2. Birleşik hâlde `init.sh` ve bütün testleri çalıştır; `ozellikler.json`'daki her özelliğin doğrulama adımlarını birleşik kodda yeniden uygula (birleştirme bir özelliği bozmuş olabilir; bozulanı `false`'a geri çek). Uygulamaysa yerelde çalıştırıp gör.
3. **Bitti demenin ölçütü:** `ozellikler.json`'da `false` kalan özellik yoksa iş bitmiştir. Kalan varsa kullanıcıya hangilerinin kaldığını açıkça söyle; "büyük ölçüde bitti" deyip geçme.
4. Sonucu `PLAN.md`'ye (yapılanlar), `ilerleme.md`'ye ve proje kartına (Durum, Kararlar, Açık konular) yaz.

## 6. Onay kapıları (her biri ayrı onay)
- GitHub reposu açmak ve **push** etmek.
- Alan adı / DNS değişikliği.
- **Yayına alma.** Bundan önce `/guvenlik-denetimi` çalışmış ve raporu kullanıcıya verilmiş olmalı.
- Ücretli bir servise kayıt, hesap açma, ödeme: kullanıcı kendisi yapar.

## 7. Kapanış
- Proje kartını son hâline getir; bağlantılı kartlara `[[…]]` ekle.
- Biten alt oturumları arşivlemeyi **öner** (kullanıcı evet derse); ana oturum açık kalabilir. `/kenar-temizligi` zamanla kalanları toplar.

---

## Takip dosyaları
Amaç: hiçbir oturum durumu hafızasından çıkarmak zorunda kalmasın; "bitti" bir kanaat değil, dosyadaki bir alan olsun. Üçü de proje kökünde durur ve git'e girer. **Yazma yetkisi yalnız ana oturumdadır** (alt oturumlar okur); böylece worktree dalları bu dosyalarda çakışmaz.

**`ozellikler.json`**: PLAN.md'deki kabul ölçütlerinin makinece okunur hâli. Markdown yerine JSON, çünkü model JSON'u yanlışlıkla yeniden yazmaya daha az eğilimli.
```json
[
  {
    "id": "F01",
    "parca": "veri-ice-aktarma",
    "aciklama": "Excel'den yüklenen bütçe satırları tabloda görünür",
    "adimlar": ["init.sh ile sunucuyu başlat", "örnek.xlsx'i yükle", "tabloda 12 satır gör", "toplamın 48.500 TL olduğunu doğrula"],
    "gecti": false
  }
]
```
Kurallar: bir özellik kullanıcının gözünden uçtan uca test edilebilir tek bir davranıştır; kayıt silinmez, açıklaması ve adımları sonradan gevşetilmez (değişmesi gerekiyorsa kullanıcıya söyle ve PLAN.md'yle birlikte güncelle); yalnız `gecti` değişir. Kod dışı işlerde (rapor, veri hattı) özellik = denetlenebilir çıktı ("tablo 3'te 81 il var ve toplam TÜİK değeriyle aynı").

**`ilerleme.md`**: en yeni üstte, tarihli kısa kayıtlar:
```
## 01.12.2026 14:20
- F01, F02 geçti (dal katman/veri, a1b2c3d). F03 geçmiyor: tarih biçimi; alt oturuma iletildi.
- Denenip olmayan: openpyxl ile birleştirilmiş hücre okuma → pandas'a geçildi.
- Sıradaki: F04 (arayüz), F03 düzeltmesi.
```

**`init.sh`** (kod işlerinde): bağımlılıkları kurar ya da kontrol eder, geliştirme sunucusunu başlatır ve en temel akış için bir duman testi çalıştırır; başarısızsa sıfırdan farklı kodla çıkar. Her oturum işe bununla başlar; böylece önceki oturumdan kalan kırık hemen görülür. Kod dışı işlerde yerine tek komutluk bir doğrulama betiği (ör. `dogrula.py`) yazılabilir.

## Kaldığın yerden devam (ana oturum)
Oturum sıkıştırıldıysa, Mac değiştiyse ya da işe günler sonra dönüldüyse, bir şey yazmadan önce:
1. `pwd`; `PLAN.md`, `ilerleme.md` (en üstteki 2-3 kayıt) ve `ozellikler.json`'u oku; `git log --oneline -20` ve açık dallar (`git branch`, `git worktree list`).
2. `init.sh`'i çalıştır; kırıksa ilk iş onu düzelt (ya da düzelttir).
3. Bağlı alt oturumların durumuna bak (`list_sessions` `{"linked": true}`); bekleyen raporları 4. adıma göre işle.
4. Kullanıcıya üç satır: kaç özellik geçti / kaldı, son ne yapıldı, sıradaki adım.

---

## Alt oturumsan
1. Görev metnindeki sınırın dışına çıkma: yalnız sana verilen dosyalara dokun; `PLAN.md`'yi, arayüz sözleşmesini, `ozellikler.json`'u ve `ilerleme.md`'yi değiştirme (bunlar ana oturumundur; değişmesi gerekiyorsa ana oturuma yaz ve bekle).
2. **Başlarken:** `pwd` ile yerini doğrula; `PLAN.md`'nin sana ait bölümünü, `ilerleme.md`'yi ve `git log --oneline -15`'i oku; `init.sh` varsa çalıştır ve duman testinin geçtiğini gör. Duman testi baştan kırıksa önce onu rapor et, üstüne yeni iş koyma.
3. **Bir seferde tek özellik:** sorumlu olduğun özelliklerden birini seç, bitir, doğrulama adımlarını uygula, commit et; sonra sıradakine geç. Hepsini birden yazmaya kalkma.
4. **Doğrulama gerçek olsun:** özellik, yalnız `ozellikler.json`'daki adımları uçtan uca uyguladığında tamamdır (web arayüzüyse tarayıcıda bir kullanıcı gibi dene; birim testi ya da `curl` tek başına yetmez). Testi silme, atlama, gevşetme; geçmiyorsa "geçmiyor" de.
5. **Takılırsan dur:** görev metnindeki takılma kuralına ve bütçeye uy; aşınca ne denediğini ve neyin olmadığını yazarak rapor et.
6. Kullanıcıya doğrudan onay sorusu sorma; karar gerekiyorsa ana oturuma rapor et (kullanıcı seninle doğrudan konuşursa onun sözü geçerlidir).
7. Worktree'deysen kendi dalına commit et; push etme, ana dala birleştirme.
8. **Rapor şablonu** (bitince ya da durunca; ana oturuma kendiliğinden ulaşır):
   ```
   Durum: bitti | kısmen | takıldı
   Özellikler: F03 geçti, F04 geçmiyor (neden)
   Dal / son commit: <dal> / <kısa hash>
   Kanıt:
     $ <çalıştırdığın test/doğrulama komutu>
     <çıktının son 5-10 satırı>
   Denenip olmayan: <varsa>
   Açık sorular / riskler: <varsa>
   ```
   Kanıt bölümü olmayan rapor eksiktir. Çıktıyı uydurma ya da özetleyerek değiştirme; olduğu gibi kopyala.
9. Gizli değerleri (anahtar, şifre, token) hiçbir çıktıya yazma (Kanıt dahil; gerekiyorsa `***` ile maskele).
