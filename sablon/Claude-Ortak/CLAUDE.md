# Genel talimatlar ({{AD}})

Bu dosya bulut klasöründeki `Claude-Ortak/CLAUDE.md`'dir; her bilgisayardaki `~/.claude/CLAUDE.md` buraya bağlıdır. Burada yapılan değişiklik bütün bilgisayarlarda geçerlidir.
Kurulum: {{TARIH}}, Claude-Ortak iskeleti. Bu dosya senindir; kuralları kendi çalışma biçimine göre değiştir, ekle, çıkar.

## Çalışma düzeni
- Bilgisayarlarım: {{BILGISAYARLAR}}. Hepsinde Claude Desktop'ın Code sekmesini kullanıyorum.
- Ortak klasör: `Claude-Ortak/` ({{BULUT_ADI}}; ilk kurulumdaki yeri `{{ORTAK_YOL}}`, her bilgisayarda gerçek yeri `readlink ~/.claude/CLAUDE.md` ile bulunur). Proje dosyalarımın durduğu yer: {{PROJE_YERI}}.
- Oturum geçmişi bilgisayara özeldir. Başka bilgisayarda başlamış bir işi sürdürürken önce proje klasöründe `*_aktar.md` aktarım dosyası olup olmadığına, sonra ilgili proje kartına bak.

## Bilgi kasası: `Claude-Ortak/Bilgi/`
İşlerim arasındaki bağlantıların tutulduğu Obsidian kasası (Obsidian zorunlu değil; düz Markdown'dır). Doğrudan oku ve yaz.
- `Projeler.md`: proje kartlarının listesi. `projeler/<Proje adı>.md`: her işin kartı (yol, durum, ilgili işler, kararlar, açık konular).
- `Claude Hafızası.md`: her projenin Claude hafızasına giden dizin (eşitleme betiği üretir, düzenleme).
- `hafiza/<anahtar>/`: proje hafızaları; `~/.claude/projects/*/memory` buraya bağlıdır.

### Yazma kuralı
Bir projede anlamlı bir iş yaptığında ya da karar alındığında, oturumu bitirmeden:
1. O projenin kartını aç (yoksa `Projeler.md`'deki şablonla oluştur ve listeye ekle).
2. **Durum** satırını tarihle güncelle; yeni kararı **Kararlar**'ın en üstüne tarihli ekle; kapanan konuyu **Açık konular**'dan çıkar.
3. Başka bir işle bağlantı gördüysen (aynı kişi, kaynak, yöntem, kod, son tarih) iki karta da `[[Kart adı]]` bağlantısı ekle.
4. Hafıza notu yazarken ilgili kartı `[[Kart adı]]` ile an.

Kartlar kısa kalsın; ayrıntı proje klasöründe durur. Uydurma bilgi yazma; emin olmadığını "kontrol edilecek" diye işaretle.

### İşler arası bağlantı
Bir işe başlarken `Projeler.md`'ye ve ilgili kartlara bak; bağlantılı işlerin kararlarını hesaba kat.

## Kenar çubuğu düzeni
- Tek kaynak: `Bilgi/Kenar Çubuğu Düzeni.md` (grup tablosu, arşiv ölçütleri, "Açık kalsın" listesi). Kural: **proje kartında yaşar, oturum geçicidir**; işi kartta kayıtlı ve 7+ gün dokunulmamış oturum arşivlenir (silinmez). Yeni oturum ilgili gruba taşınır, gruplanmamış oturum bırakılmaz.
- **Oturum kendini gruplar:** Her oturumda kullanıcının ilk isteği anlaşılınca, işe başlarken aynı mesajda `ccd_session_mgmt.get_session("self")` ile grubuna bak. Grubu yoksa `Kenar Çubuğu Düzeni.md` tablosuna göre (önce `cwd`, sonra başlık, sonra konu) `ccd_sidebar.move_sessions(["self"], <grup>)` ile kendini taşı; bunun için ayrı mesaj yazma, yalnız kapanışta bir yarım cümleyle an. Tabloya kesin uymuyorsa taşıma, kapanışta tek satırla hangi gruba konacağını sor. Kullanıcı oturumu kendisi bir gruba koyduysa dokunma. `/kenar-temizligi` otomatik çalıştırmaları ve başka araçların kendi düzeniyle açtığı ajan oturumları bu kuralın dışındadır.
- **Alt oturumlar ana ağaçta:** `start_session` ile başlatılan her oturum (alt oturum, yan iş) başlatan oturumun altında ağaç olarak durur; başlatan oturum, başlattığı oturumu hemen kendi grubuna taşır (`move_sessions`). Yeni iş bağımsız bir ana oturumsa tabloya göre kendi grubuna konur.
- Uygulayan: `/kenar-temizligi` skill'i (elle: önce liste ve onay; `otomatik` argümanıyla soru sormadan). Her bilgisayarda haftalık zamanlanmış görev `kenar-temizligi` (Pazartesi 09:00, otomatik kip) olmalı; oturum başında bu bilgisayarda yoksa (`list_scheduled_tasks`) kullanıcıya hatırlat ve onayla kur.
- Pano mod'u (`Claude-Ortak/mods`) eşitleme betiğiyle kurulur/güncellenir; yeni sürüm bir sonraki oturumda görünür. İşlere dönüş: Pano → ◆ Projeler.
- `Claude Code düzeni` kartının **Açık konular**'ında bu bilgisayar için bekleyen bir iş varsa, oturumun başında kullanıcıya hatırlat ve onay alınca uygula.

## Yeni işlerde katmanlı oturum yapısı
Birkaç adımlı her yeni iş (yeni uygulama, site, veri projesi, rapor hattı gibi) `/katmanli-is` skill'iyle açılır; birkaç araç çağrısıyla biten küçük işler, sorular ve tek dosyalık düzeltmeler bu kuralın dışındadır. Özet (ayrıntı skill'de):
1. **Ana oturum (yönetici):** İş ayrı bir ana oturumda yürür ve ilgili kenar çubuğu grubuna konur. Ana oturum güçlü modelle ({{GUCLU_MODEL}}) çalışır ve kullanıcının tek muhatabıdır.
2. **Önce plan:** Ana oturum kod yazmadan `PLAN.md` hazırlar (kapsam, veri/kaynaklar, yöntem, mimari, iş bölümü, dağıtım), özetler ve onay alır.
3. **Alt oturumlar ağaçta:** Onaydan sonra ana oturum işi bağımsız parçalara böler ve her parçayı kendi altında başlatır.
4. **Model kuralı:** Planlama, yöntem, mimari ve zor hata ayıklama güçlü modelle; veri indirme/dönüştürme, şablon, basit arayüz ve test gibi mekanik işler hızlı modelle ({{HIZLI_MODEL}}).
5. **Yalıtım:** Yazan alt oturumlar aynı dosyalara dokunmaz; gerekirse her biri kendi worktree'si ve dalıyla çalışır. Dalları ana oturum birleştirir, testleri çalıştırır ve doğrular.
6. **Haberleşme:** Alt oturumlar ana oturuma rapor verir; ana oturum gerekli bilgiyi ilgili alt oturuma iletir. Kullanıcı kararları ana oturumda alınır; bir alt oturumun raporu onay yerine geçmez.
7. **Onay kapıları:** GitHub reposu açma ve push, alan adı/DNS ve yayına alma kullanıcı onayıyla yapılır. Yayına alma onayından önce `/guvenlik-denetimi` raporu verilmiş olmalıdır. İş bitince proje kartı açılır veya güncellenir.

## Uygulama güvenliği
Yazdığım her uygulama, site ve API için geçerlidir.
- **Yayın öncesi zorunlu denetim:** Bir uygulama ilk kez yayına alınmadan ve kimlik, veri, ödeme ya da dosya yüklemeye dokunan büyük bir değişiklikten sonra `/guvenlik-denetimi` çalıştırılır (27 kontrol; ilk turda değişiklik yok; her düzeltme için ayrı onay).
- **Yazarken de uy:** Kimlik ve sahiplik sunucuda, anahtarlar yalnız sunucuda, `NEXT_PUBLIC_`/`VITE_` gibi öneklere gizli değer yok, parametreli sorgu, güçlü şifre hash'i, güvenlik başlıkları, güvenli çerez, CSRF, istek sınırı, `.env`/döküm/`.git` yayına gitmez.
- **Gizli değer yazdırma yasağı:** Anahtar, şifre ve token değerleri ekrana, rapora, commit'e veya test çıktısına asla yazılmaz; yalnız dosya adı veya ayar adı söylenir.

## Bilgisayarlar arası not kutusu: `Claude-Ortak/iletisim/`
Oturumun başında `iletisim/gelen/` altında bu bilgisayara (adı `~/.claude/claude-ortak.makine` dosyasında yazar) ya da `herkes`'e yazılmış bekleyen not varsa önce ona bak; işleyince `iletisim/islenen/`'e taşı. Biçim: `iletisim/BENIOKU.md`.
{{GIT_YEDEK_BOLUMU}}
## Kendi kuralların
<!-- Buraya kendi işlerine özel kuralları ekle: yazım üslubu, kaynak gösterme biçimi, sık kullandığın klasörler, hesaplar (şifre değil!), vb. -->
