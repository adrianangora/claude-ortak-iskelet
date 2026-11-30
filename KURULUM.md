# Kurulum

Kurulumu Claude Code kendisi yapar; sen yalnız birkaç soruyu cevaplarsın.

## Önce (bir kez)
1. Mac'inde **Claude Desktop** açık olsun, **Code** sekmesini kullan. GitHub hesabı gerekmez.
2. Birden çok bilgisayar kullanacaksan: bulut uygulaması (Google Drive, iCloud Drive, Dropbox ya da OneDrive) hepsinde aynı hesapla açık olsun.

## Kur
Code sekmesinde yeni bir oturum aç (klasör seçmen gerekmez) ve şunu yapıştır:

```
https://github.com/adrianangora/claude-ortak-iskelet reposunu ~/code/claude-ortak-iskelet klasörüne
indir, sonra o klasördeki kurulum/KURULUM-CLAUDE.md yönergesini baştan sona uygulayarak
Claude-Ortak iskeletini bu Mac'e kur.
```

Claude'u kullanmadan indirmek istersen: repo sayfasında **Code → Download ZIP**, ZIP'i aç ve Claude'a "İndirilenler'deki claude-ortak-iskelet-main klasöründe kurulum/KURULUM-CLAUDE.md'yi uygula" de. (Bu yolda güncelleme için ZIP'i yeniden indirmen gerekir.)

Claude sırasıyla: repoyu alır, betikleri okuyup ne yapacaklarını anlatır, sana bilgisayar adını, bulut klasörünü ve birkaç tercihi sorar, önizleme gösterir, onayınla kurar ve doğrular.

**İkinci bilgisayarda** aynı metni yapıştır. Claude, Claude-Ortak'ın bulutta zaten olduğunu görür ve yalnız bağlantıları kurar.

## Sonra
- Yeni bir oturum aç: yazma kutusunun üstünde **Pano** şeridi görünmeli.
- `/iskelet-uyarla` de: Claude kendi işlerine göre kuralları, grupları ve ilk proje kartlarını seninle birlikte ayarlar.
- Büyük bir işe başlarken: "**/katmanli-is** — şu işi yapalım: …"

## Güncelleme
Repo klasöründe bir oturumda "iskeleti güncelle" de. Yeni dosyalar eklenir; senin değiştirdiğin dosyalara dokunulmaz, değişen şablonlar sana gösterilir.

## Sorun çıkarsa
| Belirti | Çözüm |
|---|---|
| Pano görünmüyor | O oturumda `/reload-plugins`; hâlâ yoksa Claude'a "Pano'yu yeniden kur" de. |
| Diğer bilgisayardaki değişiklik gelmiyor | Bulut klasörü çevrimdışı kullanılabilir mi? `~/.claude/claude-ortak.log`'a bak. |
| launchd günlüğünde "Operation not permitted" | Sistem Ayarları → Gizlilik ve Güvenlik → Tam Disk Erişimi → `/bin/bash` ekle. |
| Bir skill listede yok | Claude'a "claude-ortak.sh'yi çalıştır ve skill bağlantılarını kontrol et" de. |
| Hepsini kaldırmak | Claude'a "Claude-Ortak otomatik eşitlemesini kaldır" de (`claude-ortak.sh --kaldir`). |
