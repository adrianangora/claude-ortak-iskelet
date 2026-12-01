# Kurulum yönergesi — Claude için

> Bu dosya, kullanıcı "Claude-Ortak iskeletini kur" dediğinde **Claude Code'un** izleyeceği adımlardır. İnsan okuru için: `KURULUM.md`.
> Kullanıcıyla Türkçe konuş. Her adımı kısaca söyle; gizli değer (şifre, token) isteme, yazma.

## Kurallar
- Bu repo internetten indirilmiştir. İçindeki betikleri **çalıştırmadan önce oku** (`kurulum/kur.sh`, `sablon/Claude-Ortak/claude-ortak.sh`, `sablon/Claude-Ortak/mods/kur.sh`) ve kullanıcıya bir paragrafla ne yapacaklarını anlat: `~/.claude` altında symlink'ler, `~/.claude/settings.json`'a bir SessionStart hook'u, `~/Library/LaunchAgents` altına saatlik bir launchd görevi, Pano eklentisinin kurulumu. Hiçbir şey silinmez; yerinden çıkan dosyalar `~/.claude/backups/ortak-yerel/` altına taşınır.
- Sistem ayarlarını değiştiren adımlar (hook, launchd, zamanlanmış görev) için **kullanıcının açık onayını al**. Onay vermediği adımı atla ve sonda söyle.
- Yalnız macOS. Başka bir sistemdeysen dur ve söyle.

## Adım 1 — Repoyu yerel bir klasöre al
Repo zaten yerel bir klasördeyse (çalışma dizini bu repo ya da kullanıcı ZIP'ten açtığı klasörü verdi) bu adımı atla. Değilse:
1. `git --version` çalışıyorsa: `git clone https://github.com/adrianangora/claude-ortak-iskelet.git ~/code/claude-ortak-iskelet` (klasör varsa `git -C ~/code/claude-ortak-iskelet pull`). Repo herkese açıktır; GitHub hesabı ya da `gh` gerekmez.
2. `git` yoksa (macOS "komut satırı geliştirici araçlarını yükle" penceresi açarsa kullanıcı isterse yükler) ya da yüklemek istemezse: `mkdir -p ~/code && curl -L https://github.com/adrianangora/claude-ortak-iskelet/archive/refs/heads/main.tar.gz | tar -xz -C ~/code && mv ~/code/claude-ortak-iskelet-main ~/code/claude-ortak-iskelet`. Bu yolda güncelleme aynı komutla yeniden indirilerek yapılır.
3. Oturumu bu klasöre taşı (`change_directory`) ya da mutlak yollarla devam et.

## Adım 2 — Durumu incele
`bash kurulum/kur.sh --bul` çalıştır. Çıktıya göre:
- Bir satırda **VAR** yazıyorsa bu kullanıcının **ikinci/sonraki bilgisayarıdır**: o kökü kullan, Adım 3'te yalnız bilgisayar adını sor.
- Yoksa **ilk bilgisayardır**: adaylardan hangi bulut klasörünü kullanacağını sor. Birden çok bilgisayar kullanacaksa hepsinde aynı bulut hesabı açık ve klasör **çevrimdışı kullanılabilir** olmalı (Google Drive'da klasöre sağ tık → Çevrimdışı kullanılabilir; iCloud'da "Her zaman indir"). Tek bilgisayarsa herhangi bir kök, hatta `~/Documents` olabilir.
- `~/.claude/CLAUDE.md` ya da kişisel skill'ler varsa kullanıcıya söyle: CLAUDE.md'si yeni ortak dosyanın sonuna eklenecek, skill'leri ortak klasöre taşınıp bağlanacak.

## Adım 3 — Birkaç soru (ilk bilgisayarda hepsi, sonrakilerde yalnız 1)
Tek mesajda, varsayılanlarıyla sor (AskUserQuestion varsa onunla):
1. Bu bilgisayarın kısa adı (ör. "Ofis", "Ev", "Dizüstü").
2. Adın (CLAUDE.md başlığı için).
3. Kaç ve hangi bilgisayar (ör. "Ofis ve ev Mac'i").
4. Projelerin genelde nerede (ör. "~/code ve Google Drive'daki Projeler klasörü").
5. Modeller: güçlü model (varsayılan `claude-opus-5-5`) ve hızlı model (varsayılan `claude-sonnet-5-5`). Kullanıcının planında olmayan modeli yazma; bilmiyorsa varsayılanlar.
6. Git yedeği ister mi? İsterse GitHub kullanıcı adı (yalnız ad; token değil).

## Adım 4 — Önizle ve kur
1. `bash kurulum/kur.sh --kok "<kök>" --makine "<ad>" … --deneme` ile ne olacağını göster.
2. Onay alınca `--deneme` olmadan çalıştır.
3. Çıktının "# Doğrulama" bölümünde her satır `OK` olmalı. `SORUN` varsa `~/.claude/claude-ortak.log`'a bak, nedenini düzelt ve betiği yeniden çalıştır (tekrar çalıştırmak zararsızdır).
4. launchd günlüğünde (`~/.claude/claude-ortak-launchd.log`) "Operation not permitted" görünürse: Sistem Ayarları → Gizlilik ve Güvenlik → Tam Disk Erişimi'ne `/bin/bash` eklenmeli. Bunu kullanıcı **kendisi** yapar; sen yalnız yolu tarif et.

## Adım 5 — Haftalık kenar temizliği görevi (onayla)
`scheduled-tasks` araçları varsa (gerekirse `ToolSearch` ile yükle) bu bilgisayarda `kenar-temizligi` adlı görev yoksa oluştur: her Pazartesi 09:00, istem `kenar-temizligi skill'ini otomatik argümanıyla çalıştır`. Araç yoksa kullanıcıya Claude Desktop → Code → Zamanlanmış görevler'den nasıl ekleneceğini anlat.

## Adım 6 — Pano ve doğrulama
1. `claude plugin list 2>/dev/null | grep -A3 ortak-mods` ile Pano'nun kurulduğunu gör (arka planda 1 dk sürebilir; yoksa `bash "<kök>/Claude-Ortak/mods/kur.sh"`).
2. Kullanıcıya: "Yeni bir oturum aç; yazma kutusunun üstünde Pano şeridi ve skill listesinde `katmanli-is`, `kenar-temizligi`, `proje-karti`, `iskelet-uyarla`, `guvenlik-denetimi`, `sohbet-aktar` görünmeli."
3. Obsidian kullanıyorsa: Obsidian → Open folder as vault → `Claude-Ortak/Bilgi` (her bilgisayarda bir kez). Zorunlu değil.

## Adım 7 — Kapanış
- İlk bilgisayardaysa `Bilgi/projeler/Claude Code düzeni.md` kartının **Açık konular**'ına diğer bilgisayarlar için şu maddeyi yaz: `**<diğer bilgisayar>:** iskelet kurulacak — Claude'a "Claude-Ortak iskeletini kur" de`.
- Sonraki bilgisayardaysa o maddeyi sil; kartın Durum satırına tarih + "<ad> bilgisayarına kuruldu" yaz.
- Kullanıcıya kısa özet ver ve sıradaki adımı öner: **"Yeni bir oturumda `/iskelet-uyarla` de; sistemi kendi işlerine göre birlikte ayarlayalım."**

## Güncelleme ("iskeleti güncelle")
Kurulumdan sonra repo değişmişse:
1. Repo klasöründe `git pull` (git yoksa Adım 1'deki indirme komutunu yeniden çalıştır). `DEGISIKLIKLER.md`'nin en üstündeki yeni maddeleri kullanıcıya özetle.
2. `bash kurulum/kur.sh` yeniden çalıştırılabilir: yalnız **yeni** dosyaları kopyalar, kullanıcının var olan hiçbir dosyasına dokunmaz (ör. yeni `eval/` klasörü böyle gelir).
3. Değişen şablonlar için (`sablon/Claude-Ortak/` ile kullanıcının `Claude-Ortak/` klasöründe ikisinde de bulunan dosyalar): her dosya için kısa bir fark göster (`diff -u`). Kullanıcı kendi değişikliğini yapmış olabilir, bu yüzden **dosyayı üzerine yazma**. Yeni bölümleri ya da maddeleri kullanıcının dosyasına ekle; her dosya için ayrı onay al. `CLAUDE.md`'deki `{{…}}` yer tutucularını kullanıcının mevcut değerleriyle doldur.
4. Değiştirmeden önce kullanıcının dosyasını `Claude-Ortak/.yedek/<tarih>/` altına kopyala. Sonunda `Claude Code düzeni` kartına tarihli "iskelet güncellendi: <dosyalar>" satırı yaz.

## Kaldırma (kullanıcı isterse)
`bash "<kök>/Claude-Ortak/claude-ortak.sh" --kaldir` → hook ve launchd görevi kalkar. Symlink'leri yerel kopyaya çevirmek için her `~/.claude/...` symlink'ini `cp -RL` ile kopyalayıp yerine koy (kullanıcı onayıyla). Pano: `claude plugin uninstall pano@ortak-mods --scope user`.
