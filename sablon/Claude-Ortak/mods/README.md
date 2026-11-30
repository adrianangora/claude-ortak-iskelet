# mods (eklenti deposu: ortak-mods)

Claude Code mod'larının ortak deposu. Bütün bilgisayarlar buradan kurar. `claude-ortak.sh` her çalışmada mod kurulu değilse ya da `plugin.json` sürümü kurulu sürümden yeniyse `kur.sh`'yi arka planda çalıştırır; yeni sürüm bir sonraki oturumda görünür.

## Mod'lar
- **pano**: Yazma kutusunun üstünde renkli şerit (çalışıyor / yeni bitti / grupsuz sayıları ve son oturumlar) ve `/pano` ile açılan panel. Oturum adına tıklayınca o oturum açılır. **◆ Projeler** sekmesi `Bilgi/Projeler.md` kartlarını listeler: son oturuma (arşivdeki dahil) ya da karta tek tıkla dönülür. Eşleme için kartta isteğe bağlı `**Oturum anahtarı:**` ve `**Oturum grubu:**` satırları.
  Pano, yolları `Claude-Ortak/mods/pano` konumundan türetir; ortak klasörün adı **Claude-Ortak** kalmalıdır.

## Kendi mod'unu eklemek
Claude'a "bir mod yap: …" de (plugin-authoring skill'i). Mod'u bu klasöre `<ad>/` olarak koy, `.claude-plugin/marketplace.json`'a satır ekle. Değiştirdikten sonra: `claude plugin validate <klasör>`, `claude plugin test <klasör>`, `plugin.json`'da sürümü artır.

## Notlar
- Masaüstü uygulaması düğmenin içindeki yazı rengini siler; renk kutuya (`backgroundColor` / `borderColor`, hex) verilir.
- Pano bir oturumda görünmezse orada `/reload-plugins` yeter. Hiçbir yeni oturumda görünmüyorsa: `claude plugin uninstall pano@ortak-mods --scope user` ve ardından `bash kur.sh`.
