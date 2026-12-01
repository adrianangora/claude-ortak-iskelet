---
name: proje-karti
description: Bilgi kasasındaki (Claude-Ortak/Bilgi) proje kartlarını açar, günceller ve birbirine bağlar — yeni kart oluşturma, Durum satırını tarihle güncelleme, karar ekleme, açık konu kapatma, işler arası [[bağlantı]] kurma, "nerede kalmıştık" özeti. Kullanıcı "proje kartı aç", "kartı güncelle", "bunu karta yaz", "nerede kalmıştık", "hangi işler açık", "işlerimin durumu", "/proje-karti" dediğinde ya da bir işte anlamlı bir iş bitip karar alındığında kullan.
---

# Proje kartı

Kasa: `Claude-Ortak/Bilgi/` (yeri: `readlink ~/.claude/CLAUDE.md` → aynı klasördeki `Bilgi/`). Şablon ve liste: `Bilgi/Projeler.md`. Yazma kuralı genel `CLAUDE.md`'dedir; bu skill onu uygular.

## Yeni kart
1. Ad: kullanıcının işe verdiği ad (dosya adı = başlık; `/` ve `:` kullanma).
2. `Projeler.md`'deki şablonla `Bilgi/projeler/<Ad>.md` oluştur: Yol (proje klasörü; `~/…` ya da `Bulut/…`), isteğe bağlı Oturum anahtarı / Oturum grubu, Durum (bugünün tarihi GG.AA.YYYY), İlgili işler.
3. `Projeler.md`'de uygun bölüme `- [[Ad]] — <tek satır>` ekle (bölüm yoksa aç).
4. Bağlantılı kartlar varsa (aynı kişi, kaynak, yöntem, kod, son tarih) iki tarafa da `[[…]]` ekle.

## Güncelleme
- **Durum:** tek satır, tarihli, **yalnız son durum**. Eski Durum silinmez, kartın sonundaki `## Günlük` bölümünün en üstüne tarihiyle taşınır (bölüm yoksa aç). "Önceki: …" zinciri kurma; kart her oturumda okunduğu için kısa kalmalı (bağlam şişmesi, CS329Z L02/L07).
- **Kararlar:** en üste `- GG.AA.YYYY: karar — gerekçe; reddedilen alternatif`.
- **Açık konular:** kapanınca sil; bir bilgisayara özel iş varsa başına bilgisayar adını yaz (`**Ev:** …`).
- Kısa tut; ayrıntı proje klasöründe kalır. Emin olmadığını "kontrol edilecek" diye işaretle; uydurma.

## "Nerede kalmıştık?" / "Açık işler"
`Projeler.md` + kartların Durum tarihlerini oku; en yeni 5-10 işi tarih, tek satır durum ve ilk açık konuyla listele. Belirli iş sorulduysa kartı, proje klasöründeki `PLAN.md`/`*_aktar.md` dosyalarını ve hafızayı birlikte özetle.

## Yapma
- Kartlara şifre, anahtar, token, kişisel veri (TC no, sağlık verisi vb.) yazma.
- Kullanıcının elle yazdığı kuralları silme; çelişki görürsen sor.
