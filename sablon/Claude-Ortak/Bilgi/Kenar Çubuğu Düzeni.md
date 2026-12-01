# Kenar Çubuğu Düzeni

> Claude Desktop → Code sekmesindeki kenar çubuğunun **tek kaynağı** bu sayfadır; bütün bilgisayarlar buna göre düzenlenir.
> Uygulayan: `/kenar-temizligi` skill'i. Her bilgisayarda haftalık zamanlanmış görev (Pazartesi 09:00) otomatik kipte çalıştırır; elle de çağrılabilir.
> Bu sayfayı değiştirirsen bir sonraki çalıştırma yeni hâli uygular. Geçmiş ve kararlar: [[Claude Code düzeni]]. İşlere dönüş: Pano → ◆ Projeler ([[Projeler]]).

## Temel kural
**Proje kartında yaşar, oturum geçicidir.** Bir işin durumu `Bilgi/projeler/<kart>.md`'de yazılıdır; oturum o işi yapmak için açılır ve iş kayda geçince arşivlenir. Arşiv silmez: Code → Arşiv'den ya da Pano → ◆ Projeler → "arşivden aç" ile geri gelir.

## Arşivleme ölçütleri
Bir oturum **otomatik arşivlenir**, hepsi doğruysa:
1. Çalışmıyor, sabitlenmemiş (pinned değil), şu an ekranda açık değil.
2. 7 günden uzun süredir dokunulmamış.
3. İşi kayıtlı: eşleşen proje kartının **Durum** tarihi oturumun son etkinliğiyle aynı gün ya da daha yeni **veya** oturum aşağıdaki "Tek seferlik" tanımına uyuyor.
4. Worktree'si varsa dalındaki her commit main'de (`git log main..<dal>` boş) ve kaydedilmemiş değişiklik yok.
5. "Açık kalsın" listesinde değil.
6. Bir üst oturum ise: bitmiş alt oturumları da kapanır; altında açık kalması gereken oturum varsa üst oturum arşivlenmez.

**Tek seferlik:** kartı olmayan, başlığı soru/hata/kurulum niteliğinde (ör. "… kontrol et", "… kuralım", hata metni, "… mümkün mü") ve 14 günden uzun süredir dokunulmamış oturum.

Ölçütlere uymayan ama eski görünen oturum **arşivlenmez**, rapora "karar bekleyen" diye yazılır; kullanıcı karar verince ya "Açık kalsın"a eklenir ya da elle arşivlenir.

## Açık kalsın (otomatik arşivlenmez)
Başlığın başı ya da oturum kimliği, yanında kısa neden. Açık iş bitince satırı sil.
- `Örnek: [proje] Yönetici oturumu` — alt oturumları sürüyor

## Gruplar
Her oturum bir gruba konur; **gruplanmamış oturum bırakılmaz**. Eşleme sırası: oturum klasörü (`cwd`) → başlıktaki sözcük → konu. Uymayan oturum gruplanmaz, rapora yazılır. Grup yoksa aynı adla açılır.

**Yeni oturumlar:** Oturum, ilk isteği anlaşılınca kendini bu tabloya göre gruba taşır (genel `CLAUDE.md` → "Kenar çubuğu"); başlattığı alt oturumları da kendi grubuna alır. `/kenar-temizligi` yalnız bu adımı kaçıranları toplar.

**Kendini gruplama ayrıntısı:**
- İşe başlarken, ilk iş mesajıyla aynı mesajda `ccd_session_mgmt.get_session("self")` ile grubuna bak. Grubu yoksa bu tabloya göre (önce `cwd`, sonra başlık, sonra konu) `ccd_sidebar.move_sessions(["self"], <grup>)` ile kendini taşı. Kullanıcıya bunun için ayrı mesaj yazma; yalnız kapanışta yarım cümleyle an.
- Tabloya kesin uymuyorsa taşıma; kapanışta tek satırla hangi gruba konacağını sor. Kullanıcı oturumu kendisi bir gruba koyduysa dokunma.
- `start_session` ile başlatılan her oturum (alt oturum, yan iş) başlatanın altında ağaç olarak durur; başlatan oturum onu hemen kendi grubuna taşır. Yeni iş bağımsız bir ana oturumsa tabloya göre kendi grubuna konur.
- Kapsam dışı: `/kenar-temizligi` otomatik çalıştırmaları ve başka araçların kendi düzeniyle açtığı ajan oturumları.
- Oturum başında: bu bilgisayarda haftalık `kenar-temizligi` zamanlanmış görevi (Pazartesi 09:00, otomatik kip) yoksa (`list_scheduled_tasks`) kullanıcıya hatırlat, onayla kur.
- Pano mod'u (`Claude-Ortak/mods`) eşitleme betiğiyle kurulur/güncellenir; yeni sürüm bir sonraki oturumda görünür. İşlere dönüş: Pano → ◆ Projeler.
Tabloyu kendi işlerine göre değiştir; aşağıdakiler başlangıç önerisidir.

| Grup | Klasör (cwd içerir) | Başlıkta / konu |
|---|---|---|
| Yeni Projeler | `code/` (yeni iş ana oturumları) | katmanlı yeni iş, yönetici |
| Akademik | `Makaleler`, `Tez` | makale, tez, hakem, bildiri |
| Web ve Uygulamalar | `code/` | site, uygulama, API |
| Video ve Sosyal Medya | — | reels, video, sunum |
| İdari | — | yazı, rapor, form |
| Claude_Code İyileştirme | `Claude-Ortak`, klasörsüz (scratch) oturumlar | plugin, skill, mod, MCP, Claude ayarları |

## Her çalıştırmada
1. Bu sayfayı ve `Projeler.md` + kartları oku.
2. Eksik grupları aç, gruplanmamış oturumları tabloya göre taşı.
3. Ölçütlere uyan oturumları arşivle (önce kartta iz, sonra arşiv).
4. [[Claude Code düzeni]] kartına tarihli kısa satır: kaç oturum taşındı/arşivlendi, karar bekleyenler.
5. Sonucu kısa raporla (taşınan, arşivlenen, karar bekleyen).
