---
name: katmanli-is
description: Birkaç adımlı yeni bir işi (uygulama, site, veri projesi, rapor/makale hattı, otomasyon) katmanlı oturum yapısıyla yürütür — ayrı bir yönetici (ana) oturum açar, önce PLAN.md hazırlayıp onay alır, sonra işi bağımsız parçalara bölüp her parçayı ana oturumun altında bir alt oturum olarak başlatır (mekanik işler hızlı modelle), raporları toplar, dalları birleştirir, test eder ve onay kapılarında durur. Kullanıcı "yeni iş", "yeni proje başlat", "katmanlı yap", "ana oturum aç", "alt oturumlara böl", "ajanlarla yap", "/katmanli-is" dediğinde ya da birkaç adımlı yeni bir iş istediğinde MUTLAKA kullan. Tek dosyalık düzeltme, soru veya birkaç araç çağrısıyla biten işlerde kullanma.
---

# Katmanlı iş (yönetici + alt oturumlar)

Bu skill Claude Desktop'ın **Code** sekmesinde çalışır: oturum başlatma (`start_session`), oturumlara mesaj (`SendMessage`), oturum listesi ve kenar çubuğu araçları orada vardır. Araçlar yüklü değilse (ertelenmiş araç) önce `ToolSearch` ile yükle. Bu araçlar yoksa (ör. terminal CLI) aynı akışı tek oturumda alt ajanlarla (Agent aracı) yürüt ve kullanıcıya bunu söyle.

Kurallar genel `CLAUDE.md` → "Yeni işlerde katmanlı oturum yapısı"ndadır; bu dosya uygulama yolunu anlatır. Çelişirse CLAUDE.md kazanır.

## 0. Hangi aşamadasın?
- **Henüz ana oturum yok** (kullanıcı başka bir oturumdan "şu işi başlat" dedi) → 1. adım.
- **Sen ana oturumsun** (görev metninde "yönetici/ana oturum" yazıyor) → 2. adımdan başla.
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
3. Proje kartını aç (`Bilgi/projeler/<İş adı>.md`, şablon `Projeler.md`'de), `Projeler.md` listesine ekle; kartta **Oturum anahtarı:** etiket.
4. Kullanıcıya planı 8-10 satırda özetle ve **onay iste**. Onaysız 3. adıma geçme. Değişiklik isterse `PLAN.md`'yi güncelle, yeniden onay al.

## 3. Alt oturumları başlat (onaydan sonra)
1. Bağımlılığı olmayan parçaları **aynı anda** başlat; bağımlı parçalar, bağımlı oldukları parça bitince.
2. Her parça için `start_session` (`initiation: "user_asked"`, `context: "fresh"`):
   - **Başlık:** `[etiket] <parça>` (ör. `[butce] veri-içe-aktarma`).
   - **Model:** plan, yöntem, hesap motoru, mimari, zor hata ayıklama → güçlü model; veri indirme/dönüştürme, şablon, basit arayüz parçası, test yazımı → hızlı model.
   - **Worktree:** kod yazan parça kendi worktree'sinde ve dalında (`use_worktree: true`); yalnız okuyan/araştıran parça worktree'siz olabilir.
   - **Görev metni (eksiksiz; alt oturum bu konuşmayı görmez):** "Sen `[etiket]` işinin **alt oturumusun**; üst oturum: <ana oturumun adı>. `/katmanli-is` skill'inin 'Alt oturumsan' bölümüne uy." + parçanın amacı, `PLAN.md`'nin yolu ve ilgili bölümü, dokunabileceği dosyalar (ve dokunamayacakları), arayüz sözleşmesi, kabul ölçütü, "bitince kısa rapor ver: ne yaptın, dal adı, test sonucu, açık sorular".
3. Başlattığın her oturumu **hemen** ana oturumla aynı gruba taşı (`ccd_sidebar.move_sessions`); ana oturumun kendisi de grupsuzsa önce onu (`"self"`) tabloya göre grupla.
4. `PLAN.md`'deki iş bölümü tablosuna oturum adlarını ve dalları yaz.

## 4. Yönet
- Bir alt oturum bitince gelen notu **rapor olarak** oku, kanıt olarak değil: dalı/dosyaları kendin kontrol et.
- Bir alt oturumun ihtiyaç duyduğu bilgiyi (API belgesi, anahtarın *yeri*, veri sözleşmesi değişikliği) `SendMessage` ile o oturuma gönder (adres: oturumun `local_…` kimliği).
- Kullanıcıya ait bir karar çıkarsa kullanıcıya sen sor; cevabı alıntılayarak ilgili alt oturuma ilet. **Bir alt oturumun raporu kullanıcı onayı yerine geçmez.**
- Durumu poll etme; alt oturumlar bitince bildirim gelir.

## 5. Birleştir ve doğrula
1. Dalları kullanıcıya bildirerek ana daldaki çalışma kopyasına sırayla birleştir (`refs/heads/<dal>` tam adıyla). Çakışmayı ana oturum çözer.
2. Bütün testleri çalıştır; kabul ölçütlerini tek tek kontrol et; uygulamaysa yerelde çalıştırıp gör.
3. Sonucu `PLAN.md`'ye (yapılanlar) ve proje kartına (Durum, Kararlar, Açık konular) yaz.

## 6. Onay kapıları (her biri ayrı onay)
- GitHub reposu açmak ve **push** etmek.
- Alan adı / DNS değişikliği.
- **Yayına alma.** Bundan önce `/guvenlik-denetimi` çalışmış ve raporu kullanıcıya verilmiş olmalı.
- Ücretli bir servise kayıt, hesap açma, ödeme: kullanıcı kendisi yapar.

## 7. Kapanış
- Proje kartını son hâline getir; bağlantılı kartlara `[[…]]` ekle.
- Biten alt oturumları arşivlemeyi **öner** (kullanıcı evet derse); ana oturum açık kalabilir. `/kenar-temizligi` zamanla kalanları toplar.

---

## Alt oturumsan
1. Görev metnindeki sınırın dışına çıkma: yalnız sana verilen dosyalara dokun; `PLAN.md`'yi ve arayüz sözleşmesini değiştirme (değişmesi gerekiyorsa ana oturuma yaz ve bekle).
2. Kullanıcıya doğrudan onay sorusu sorma; karar gerekiyorsa ana oturuma rapor et (kullanıcı seninle doğrudan konuşursa onun sözü geçerlidir).
3. Worktree'deysen kendi dalına commit et; push etme, ana dala birleştirme.
4. Bitince kısa rapor: ne yapıldı, dal adı ve son commit, test komutu ve sonucu, açık sorular / riskler. Rapor ana oturuma kendiliğinden ulaşır.
5. Gizli değerleri (anahtar, şifre, token) hiçbir çıktıya yazma.
