---
name: iskelet-uyarla
description: Claude-Ortak iskeletini kullanıcının kendi işlerine ve alışkanlıklarına göre uyarlar — genel CLAUDE.md'deki kuralları kişiselleştirme, kenar çubuğu grup tablosunu kendi işlerinden çıkarma, mevcut projelerden ilk proje kartlarını oluşturma, istemediği parçaları (Pano, haftalık temizlik, güvenlik kuralı vb.) kapatma, yeni skill/kural ekleme. Kullanıcı "iskeleti uyarla", "sistemi bana göre ayarla", "kendi işlerimi ekle", "grupları düzenle", "kurallarımı değiştir", "/iskelet-uyarla" dediğinde ya da kurulumdan hemen sonra kullan.
---

# İskeleti uyarla

Kök: `readlink ~/.claude/CLAUDE.md` komutunun gösterdiği `Claude-Ortak/` klasörü. Her şey düz Markdown'dır; kullanıcının onayıyla değiştir. Değişiklikten önce dosyanın kopyasını `Claude-Ortak/.yedek/<tarih>/` altına al.

Kullanıcıya her seferinde **tek konu** sor, cevaba göre uygula, sonra bir sonrakine geç. Kullanıcı "şimdilik bu kadar" derse dur ve yapılanları `Bilgi/projeler/Claude Code düzeni.md` kartının Kararlar'ına yaz.

## 1. Kim, nasıl çalışıyor?
Sor: meslek/alan, en sık yaptığı 3-5 iş türü, yazı dili ve üslup tercihleri, kaç bilgisayar. Cevaba göre `CLAUDE.md` → "Kendi kuralların" bölümünü doldur (ör. "Akademik metinlerde APA 7", "Kod yorumları Türkçe", "E-posta taslaklarını gönderme, yalnız taslak kaydet"). Kuralları kısa, uygulanabilir cümlelerle yaz.

## 2. İlk proje kartları
Kullanıcının izniyle mevcut işlerini bul: `~/code`, `~/Documents`, bulut klasöründeki proje klasörleri, son Claude oturumları (`ccd_session_mgmt.list_sessions`). Bulduğun her aday iş için tek satırlık liste göster, kullanıcı seçsin. Seçilenlere `/proje-karti` akışıyla kart aç (Durum: "kart açıldı, içerik kontrol edilecek"). `Örnek Proje` kartını kullanıcı isterse sil ve `Projeler.md`'den çıkar.

## 3. Kenar çubuğu grupları
Mevcut grupları (`ccd_sidebar.list_groups`) ve oturum başlıklarını incele; kartlardaki işlerden bir grup tablosu öner (`Bilgi/Kenar Çubuğu Düzeni.md` → Gruplar). Onaylanınca tabloyu yaz; kartlara `Oturum grubu:` satırı ekle. Ardından `/kenar-temizligi` elle kipte bir kez çalıştırmayı öner.

## 4. Parçaları aç/kapat
Kullanıcıya hangi parçaları istediğini sor ve uygula:
- **Katmanlı iş kuralı** (CLAUDE.md bölümü + `/katmanli-is`): model adlarını kullanıcının erişimine göre yaz; istemiyorsa bölümü "isteyince kullan" diye yumuşat.
- **Güvenlik kuralı**: uygulama yazmıyorsa CLAUDE.md'deki bölümü kısalt (skill kalsın).
- **Haftalık temizlik görevi**: `scheduled-tasks` ile `kenar-temizligi` (Pazartesi 09:00, istem: "kenar-temizligi skill'ini otomatik argümanıyla çalıştır"); kur ya da kaldır.
- **Pano**: istemiyorsa `claude plugin uninstall pano@ortak-mods --scope user` ve `mods/pano/.claude-plugin/plugin.json`'u `plugin.json.kapali` yap (betik yeniden kurmasın).
- **Not kutusu / eklenti değerlendirme**: tek bilgisayarsa not kutusu bölümünü CLAUDE.md'den çıkar.

## 5. Yeni skill ya da kural
Kullanıcı tekrar eden bir işini anlatırsa ("her ay şu raporu hazırlıyorum") bunu bir skill'e dönüştürmeyi öner: `skill-creator` varsa onunla, yoksa `Claude-Ortak/skills/<ad>/SKILL.md` (önünde `name` ve `description` başlığı; description'da tetikleyici sözcükler). Eşitleme betiği yeni skill'i bütün bilgisayarlara kendisi bağlar.

## Yapma
- Kullanıcının onaylamadığı dosyayı değiştirme; `claude-ortak.sh` ve `mods/pano` koduna yalnız açık istekle dokun.
- Şifre/anahtar isteme ve yazma; gereken yerde "Keychain'e kendin gir" de.
