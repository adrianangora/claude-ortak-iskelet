---
name: guvenlik-denetimi
description: Kullanıcının yazdığı (vibe coding ile yapılmış olanlar dahil) bir web uygulamasını yayına almadan önce 27 maddelik güvenlik denetiminden geçirir — kimlik doğrulama, API anahtarları, veri sahipliği, HTTPS, şifre hash'i, XSS, SQL injection, CORS, güvenlik başlıkları, çerezler, CSRF, dosya yükleme, ödeme, bağımlılıklar, git geçmişinde sızıntı. İlk turda hiçbir şey değiştirmez, şablonlu rapor verir; her düzeltme için ayrı onay alır. Kullanıcı "güvenlik denetimi", "güvenlik incelemesi", "yayına almadan önce kontrol et", "açık var mı", "/guvenlik-denetimi" dediğinde ve kullanıcının herhangi bir uygulaması/sitesi yayına alınmadan (deploy, domain/DNS, Coolify, Vercel vb.) önce MUTLAKA kullan.
---

# Uygulama güvenlik denetimi (yayın öncesi kural)

Bu skill kullanıcının **yazdığı tüm uygulamalar** için kuraldır (bkz. `~/.claude/CLAUDE.md` → "Uygulama güvenliği"). Yayına alma onay kapısından önce çalıştırılır.

## Mutlak kurallar
- Gizli anahtar, şifre ve token **değerlerini** ekrana, rapora, commit mesajına veya test çıktısına asla yazdırma. Yalnızca dosya adı, gerekirse satır numarası ya da servis ayarının adını söyle. Komut çıktısında değer görünebilecekse çıktıyı maskele (ör. `grep -c`, `grep -l`, `cut -c1-4`… değil; değer hiç basılmasın).
- **İlk turda hiçbir değişiklik yapma.** Yalnız oku; dosyaları, ayarları veya verileri değiştirmeyen mevcut kontrolleri (lint, `npm audit`, `pip-audit`, testler, yerel sunucuya okuma istekleri) yerel ya da test ortamında çalıştır. Yayındaki (production) sisteme yazma/saldırı isteği gönderme.
- Her düzeltme için **ayrı onay** al. Onaylanmayan düzeltmeyi yapma.

## Akış

### 1. İlk mesaj: araçları sor
Kullanıcıya sor: projeyi hangi araçla yaptı (Claude Code, Cursor, Lovable, Bolt, Replit, başka), hangi barındırma (Vercel, Netlify, Coolify, Render, Firebase…) ve veritabanı (Supabase, Firebase, PostgreSQL, SQLite…) servislerini kullanıyor. Bilmiyorsa proje dosyalarından belirle (`package.json`, `vercel.json`, `netlify.toml`, `Dockerfile`, `supabase/`, `firebase.json`, `.replit`, `.bolt/`, `prisma/schema.prisma`, `.env.example`…). Kullanıcının proje kartında (`Claude-Ortak/Bilgi/projeler/`) ve hafızasında bu bilgi varsa önce oradan al, yalnız eksikleri sor. Belirleyemediğin veya erişemediğin ayarları (ör. barındırma panelindeki başlıklar, Supabase RLS politikaları, ödeme sağlayıcısı webhook ayarı) raporda açıkça yaz.

### 2. Projeyi baştan sona oku ve 27 kontrolü sırayla yap
1. Sağlam kimlik doğrulama: giriş doğrulaması ve oturum oluşturma sunucuda.
2. API anahtarları yalnız sunucuda; tarayıcıya giden koda girmiyor.
3. Veritabanında her kullanıcı yalnız kendi kayıtlarına erişiyor; sahiplik sunucuda veya veritabanında (ör. RLS) denetleniyor.
4. HTTPS zorunlu; HTTP istekleri HTTPS'e yönlendiriliyor.
5. Şifreler açık metinde saklanmıyor; Argon2id veya bcrypt gibi bir yöntemle hash'leniyor.
6. Form kuralları sunucuda uygulanıyor.
7. XSS: kullanıcı girdileri ekrana yazılırken uygun biçimde kodlanıyor (`dangerouslySetInnerHTML`, `v-html`, `innerHTML`, `|safe` vb. ara).
8. Hatalı girişler ve şüpheli hareketler günlüğe yazılıyor; uygun uyarılar ayarlı.
9. Yönetim yollarında rol her istekte sunucuda denetleniyor.
10. SQL injection: kullanıcı girdileri parametreli sorgularla veri olarak gönderiliyor.
11. Ortam değişkenleri ve `PUBLIC_` / `NEXT_PUBLIC_` / `VITE_` / `EXPO_PUBLIC_` gibi herkese açık önekler: gizli değerler tarayıcı paketine girmiyor (gerekirse derlenmiş paketi de tara).
12. İstek sınırları var; aşımda 429 dönüyor.
13. CORS izinleri yalnız gerekli site adreslerini kapsıyor (`*` + kimlik bilgisi yok).
14. Güvenlik başlıkları: Content-Security-Policy, Strict-Transport-Security, X-Frame-Options (veya `frame-ancestors`), X-Content-Type-Options, Referrer-Policy.
15. Oturum çerezleri: Secure, HttpOnly, uygun SameSite.
16. Durum değiştiren işlemlerde gerekli CSRF koruması ve güvenlik jetonu kontrolü.
17. Şifre sıfırlama linkleri kısa süreli ve tek kullanımlık.
18. Yüklenen dosyaların gerçek türü (magic bytes) ve boyutu sunucuda denetleniyor.
19. Fiyatlar sunucudaki katalogdan alınıyor; ödeme bildirimlerinin (webhook) imzası doğrulanıyor; tutar siparişle eşleşiyor.
20. Yayın ortamında debug modu kapalı; hata sayfaları iç bilgi (stack trace, SQL, yol) göstermiyor.
21. Bilinen açığı olan bağımlılıklar projenin paket denetimiyle (`npm audit`, `pnpm audit`, `pip-audit`, `bundle audit`…) belirlenip güncelleme öneriliyor.
22. Kullanılmayan paketler belirlenip kaldırılması öneriliyor (ör. `npx depcheck`; yalnız okuma).
23. Yayına giden dosyalarda `.env` yedeği, veritabanı dökümü (`*.sql`, `*.dump`, `*.sqlite`), `.git` klasörü gibi açıkta kalmaması gereken dosyalar var mı (build çıktısı, `public/`, `static/`, Dockerfile `COPY`, `.dockerignore`, `.vercelignore`).
24. Git geçmişinde gizli bilgi var mı — **değerleri göstermeden** (ör. `gitleaks detect --redact`, ya da `git log -p` üzerinde yalnız eşleşen dosya/commit adını basan grep).
25. Sızan anahtar bulunursa: önce sağlayıcıda **iptal**, ardından yenisiyle değiştirme öner (geçmişten silmek tek başına yetmez).
26. Kimlik, anahtarlar, veri, ödemeler, ağ, dosyalar, girdiler ve paketler için incelemeyi tamamla (atlanan alan kalmasın).
27. Korumaları test et; bulguları, düzeltmeleri ve doğrulama sonuçlarını raporla.

Her maddeye **Tamam / Sorun var / Uygulanamaz** ver ve gerekçeyi sade Türkçeyle yaz. Uygulanması gereken bir maddeyi erişim eksikliği yüzünden doğrulayamadıysan **Sorun var** de ve hangi kontrolün eksik kaldığını açıkça yaz. "Uygulanamaz" yalnız özellik projede gerçekten yoksa (ör. ödeme yok, dosya yükleme yok) verilir.

#### Ek kontroller: LLM / yapay zekâ özelliği olan uygulamalar (Y1–Y3)
27 maddeye **ek**tir; numaralama ve 27'lik özet değişmez. Uygulamada bir dil modeli çağrısı (Claude, OpenAI, Gemini, yerel model…), sohbet botu, ajan ya da LLM'e araç/MCP bağlantısı varsa bu üçünü de denetle; yoksa raporda tek satırla "Ek kontroller: uygulanamaz (LLM özelliği yok)" yaz. (Kaynak: CS329Z L17 — dolaylı prompt injection, tek savunma katmanının uyarlanabilir saldırıda kırılması; Plan-Then-Execute / Dual LLM kalıpları.)
- **Y1. Dolaylı prompt injection:** Modele giden dış içerik (kullanıcının yüklediği belge, web sayfası, e-posta, veritabanındaki başka kullanıcının metni, araç çıktısı) talimat değil veri olarak işaretleniyor mu (sistem talimatıyla ayrılmış, sınırlandırılmış); bu içerik modeli yetkili bir işleme (silme, gönderme, ödeme, başka kullanıcının verisine erişim) yönlendirebilir mi? Tek katmana (yalnız "talimatları yok say" cümlesine) güvenmek **Sorun var**dır.
- **Y2. Araç ve yetki kapsamı:** Modelin çağırabildiği araçlar/MCP'ler, API anahtarları ve veritabanı yetkileri en dar mı; geri alınamaz ya da dışarıya etki eden işlemler (e-posta gönderme, ödeme, silme, yayınlama) sunucu tarafında kullanıcı onayı veya plan-sonra-uygula adımı olmadan çalışabiliyor mu; modelin yetkisi oturumdaki kullanıcının yetkisini aşıyor mu?
- **Y3. Model çıktısının işlenmesi:** Model çıktısı HTML'e (XSS), SQL'e, kabuk komutuna, dosya yoluna ya da başka bir modele/araca doğrulanmadan gidiyor mu; sistem talimatı, anahtar ya da başka kullanıcıların verisi çıktıyla sızabiliyor mu; istek ve maliyet sınırı (kullanıcı başına token/istek) var mı?

Raporda "27 maddenin durumu" tablosundan sonra, "Bulgular listesi"nden önce `## Ek kontroller (LLM)` başlığıyla aynı sütunlarda 3 satırlık tablo ver; Sorun var olanları Bulgular listesine `Y1`/`Y2`/`Y3` numarasıyla ekle. Yüksek riskli açık Y bulgusu varsa da karar "yayına hazır" olamaz.

### 3. İlk rapor (şablon)
Raporu proje klasörüne `GUVENLIK-RAPORU.md` olarak yazmayı teklif et (gizli değer içermez); ilk turda dosya yazımı da değişiklik sayılır, bu yüzden ilk raporu sohbette ver.

Şablon kullanıcının verdiği şablondur; bölüm adlarını ve sırasını değiştirme (tek istisna: LLM özelliği varsa yukarıdaki "Ek kontroller (LLM)" tablosu araya girer). Raporun en başında **Özet** olmalı: kaç madde tamam, kaçında sorun var, kaçı uygulamaya uymuyor (üçünün toplamı 27). Her bulguda etkilenen madde no, ne yapılması gerektiği ve düzeltmenin yeniden test edilip edilmediği yazılır. Başlığın altına tek satırda proje bilgisi eklenebilir (yapım aracı, barındırma, veritabanı, doğrulanamayan ayarlar).

```
# Güvenlik denetimi — <proje adı> — <tarih> — <ilk rapor / güncel rapor>
Araç: … · Barındırma: … · Veritabanı: … · Doğrulanamayan ayarlar: …

## Özet
Tamam: n
Sorun var: n
Uygulanamaz: n

## 27 maddenin durumu
| Madde no | Kontrol | Durum (Tamam / Sorun var / Uygulanamaz) | Gerekçe ve doğrulama sonucu |
|---|---|---|---|
| 1 | Kimlik doğrulama sunucuda | … | … (kanıt: dosya:satır / ayar adı; doğrulama: test edildi / edilemedi, neden) |
… (27 satır, sırayla)

## Bulgular listesi
| Madde no | Ne bulundu | Risk düzeyi (yüksek / orta / düşük) | Önerilen düzeltme | Durum (düzeltildi + tekrar test geçti / açık) |
|---|---|---|---|---|
| … | … (gizli değer yazılmaz; sızan anahtarda önce iptal, sonra yenisi) | … | … | açık |

## Yayın kararı
Karar (yayına hazır / önce şunlar düzelmeli): …
Yayından önce düzeltilmesi gerekenler: … (madde no ile; en az tüm "yüksek" riskli açık bulgular)
```

Kurallar:
- "Sorun var" olan her madde Bulgular listesinde en az bir satırla yer alır. Erişim eksikliği yüzünden doğrulanamayan maddeler de buraya girer ("Ne bulundu: doğrulanamadı — <eksik kontrol>").
- Bulgu ancak düzeltildikten **ve** yeniden yapılan test geçtikten sonra "düzeltildi + tekrar test geçti" olur. Test çalıştırılamadıysa durum "açık" kalır ve nedeni yazılır.
- Yüksek riskli açık bulgu varsa karar "yayına hazır" olamaz.

Ardından kullanıcıya **hangi düzeltmeyi onayladığını** sor (`AskUserQuestion` ya da wrap_up sorusu; tek seferde bir düzeltme).

### 4. Onaylanan her düzeltme için
1. Değişiklikten önce mevcut durumu kaydet: git deposuysa gizli dosyaların (`.env*`) izlenmediğini doğrulayıp bir commit at; değilse proje klasörünün yedeğini al (gizli dosyalar yedeğe girebilir ama kayıt/commit'e girmez).
2. Yalnız onaylanan düzeltmeyi yap.
3. İlgili korumayı yerel ya da test ortamında **tekrar test et**. Örnek: test hesabıyla normal kullanıcının kendi kaydını görebildiğini, başkasınınkini ve yönetici işlemlerini göremediğini doğrula; başlıkları `curl -I` ile kontrol et; sınır aşımında 429 geldiğini gör. Test hesapları için proje seed/fixture dosyalarındaki değerleri ya da bu oturumda oluşturulan test değerlerini kullan; gerçek kullanıcı şifresi kullanma.
4. Testi çalıştıramadıysan raporda belirt ve bulguyu **açık bırak** ("Sorun var — doğrulanamadı").

### 5. Bitiş
Aynı şablonla güncel raporu sade Türkçeyle ver (Özet sayıları, bulgu durumları ve Yayın kararı güncellenmiş olarak). Proje kartına (`Claude-Ortak/Bilgi/projeler/<Proje>.md`) tarihli "Güvenlik denetimi" satırı ekle; açık kalan bulguları **Açık konular**'a yaz.
