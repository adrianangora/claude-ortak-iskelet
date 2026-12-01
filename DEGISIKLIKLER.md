# Değişiklikler

Kurulumu yapmış olanlar: bir oturumda **"iskeleti güncelle"** de (`kurulum/KURULUM-CLAUDE.md` → Güncelleme). Senin değiştirdiğin dosyaların üzerine yazılmaz; farklar gösterilir, onayınla eklenir.

## 2026-12-01: CS329Z çıkarımları
Stanford CS329Z "Engineering AI Agents" (Güz 2026) dersinden ve Anthropic'in ajan mühendisliği yazılarından çıkan dersler.

- **`/katmanli-is`:**
  - Uzun işler için üç takip dosyası: `ozellikler.json` (yalnız `gecti` alanı değişir), `ilerleme.md` ve `init.sh`. Bunlara yalnız yönetici yazar.
  - Alt oturum bir seferde tek özellik üzerinde çalışır, aynı hata 3 kez tekrarlanırsa durur ve raporunda zorunlu **Kanıt** bölümü verir. Yönetici kanıtı kendisi yeniden çalıştırır; `false` kalan özellik varsa iş bitmiş sayılmaz.
  - Yeni "Kaldığın yerden devam" bölümü.
  - Yeni "Tek oturum yeter mi?" kapısı: sıkı bağlı ya da küçük parçalar alt oturuma ayrılmaz.
  - Model seçimine efor da eklendi: mekanik işler düşük ya da orta efor.
- **Proje kartları (`/proje-karti`, `Projeler.md` şablonu):** Durum satırında yalnız son durum kalır; eskileri kartın sonundaki `## Günlük` bölümüne iner ("Önceki: …" zinciri kurulmaz).
- **`/kenar-temizligi`:** Ayın ilk çalıştırmasında kart ve hafıza bakımı yapılır. Kartlarda Durum, Günlük'e taşınır (bilgi kaybı yok). Hafıza için yalnız öneri raporu üretilir; otomatik kipte hiçbir hafıza dosyası değiştirilmez.
- **`/guvenlik-denetimi`:** LLM özelliği olan uygulamalar için ek kontroller Y1–Y3 (dolaylı prompt injection, modelin araç ve yetki kapsamı, model çıktısının işlenmesi). 27 maddelik şablon değişmedi.
- **Genel `CLAUDE.md`:**
  - Yeni "Hata günlüğü" ve "Dış içerik ve gönderme" bölümleri.
  - Kenar çubuğu ayrıntısı `Bilgi/Kenar Çubuğu Düzeni.md`'ye taşındı; kural aynı, dosya kısaldı.
- **Yeni `eval/`:** Skill testleri. Çalıştırıcı (`calistir.py`), hata günlüğü (`hatalar.md`), hazır `guvenlik-denetimi` takımı (G1 açık bulma, G2 yanlış alarm) ve kendi skill'ine takım ekleme rehberi.
- **Kurulum:** `KURULUM-CLAUDE.md`'ye "Güncelleme" bölümü eklendi.
