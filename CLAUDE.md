# claude-ortak-iskelet (repo)

Bu repo bir Claude Code çalışma düzeninin **iskeletidir**: bilgisayarlar arası eşitleme, Bilgi kasası, katmanlı (yönetici + alt oturum) iş yapısı, kenar çubuğu düzeni, Pano mod'u ve yardımcı skill'ler.

- Kullanıcı "kur", "iskeleti kur", "Claude-Ortak'ı kur", "bu bilgisayara da kur" derse: **`kurulum/KURULUM-CLAUDE.md`** yönergesini baştan sona uygula.
- Kullanıcı "güncelle" derse: `git pull`, ardından aynı yönergeyle `kurulum/kur.sh`'yi aynı `--kok` ve `--makine` ile yeniden çalıştır (yalnız yeni dosyaları ekler, kullanıcının değiştirdiklerine dokunmaz). Değişen şablon dosyalarını (`git diff HEAD@{1} -- sablon/`) kullanıcıya göster; kendi kopyasına almak isterse tek tek, onayla birleştir.
- Repodaki `sablon/` kurulumdan sonra kullanılmaz; kullanıcının asıl düzeni bulut klasöründeki `Claude-Ortak/` kopyasıdır ve orada değişir.
