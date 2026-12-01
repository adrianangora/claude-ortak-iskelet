---
name: kenar-temizligi
description: Claude Desktop Code sekmesindeki kenar çubuğunu ortak düzen belgesine (Claude-Ortak/Bilgi/Kenar Çubuğu Düzeni.md) göre düzenler — gruplanmamış oturumları gruplara taşır, işi proje kartında kayıtlı eski oturumları arşivler (silmez), kartta iz bırakır ve rapor verir. Kullanıcı "kenar çubuğunu temizle", "sidebar temizliği", "oturumları düzenle/arşivle", "/kenar-temizligi" dediğinde ya da haftalık zamanlanmış görev çağırdığında kullan. "otomatik" argümanıyla soru sormadan yalnız kesin ölçütlere uyanları uygular.
---

# Kenar temizliği

Tek kaynak: `Claude-Ortak/Bilgi/Kenar Çubuğu Düzeni.md` (yeri: `~/.claude/CLAUDE.md` symlink'inin gösterdiği klasör; `readlink ~/.claude/CLAUDE.md`). Kurallar, grup tablosu ve "Açık kalsın" listesi oradadır; bu skill yalnız uygulama yolunu anlatır. Belge ile bu dosya çelişirse **belge kazanır**.

## Kip
- **otomatik** (argüman `otomatik`, zamanlanmış görev): kullanıcıya soru sorma. Yalnız ölçütlerin hepsine kesin uyan oturumları arşivle, yalnız tabloya kesin uyanları taşı. Şüpheli her şey "karar bekleyen" olarak rapora.
- **elle** (argümansız): önce taşınacak/arşivlenecek/karar bekleyen listesini göster, onay al, sonra uygula. Kullanıcının karar bekleyenler için verdiği cevabı uygula; "açık kalsın" dediklerini belgedeki listeye ekle.

## Adımlar
1. **Oku:** düzen belgesi, `Bilgi/Projeler.md` ve kartlar (`Bilgi/projeler/*.md`: Yol, Durum tarihi, isteğe bağlı `Oturum anahtarı` / `Oturum grubu`).
2. **Listele:** `ccd_sidebar.list_groups`, `ccd_session_mgmt.list_sessions` (`limit: 200`). Bu oturumu (kendini) hiçbir zaman arşivleme.
3. **Gruplar:** tablodaki grup yoksa `ccd_sidebar.create_group`. Gruplanmamış oturumları tabloya göre `ccd_sidebar.move_sessions` ile taşı (önce klasör, sonra başlık, sonra konu). Kesin değilse taşıma, raporla.
4. **Arşiv adayları:** belgedeki altı ölçütü tek tek uygula.
   - Oturum → kart eşlemesi Pano ile aynı: başlıkta `Oturum anahtarı` > en uzun `Yol` klasörü eşleşmesi > `Oturum grubu`.
   - "İşi kayıtlı" = kartın Durum tarihi ≥ oturumun son etkinlik günü, ya da "Tek seferlik" tanımı.
   - Worktree'li oturumda: `git -C <ana depo> log --oneline main..<dal>` boş ve `git -C <worktree> status --porcelain` boş olmalı (worktree yoksa yalnız dal kontrolü).
   - Üst oturum (başka oturumların `startedBy`'ı) arşivlenirse bitmiş alt oturumları da kapanır: altında "Açık kalsın"daki ya da ölçüte uymayan bir oturum varsa üstü arşivleme.
5. **Önce iz:** `Bilgi/projeler/Claude Code düzeni.md` kartındaki "## Arşivdeki oturumlar" bölümüne bugünün tarihiyle `başlık → [[Kart]]` satırlarını ekle (kartı yoksa `→ tek seferlik`).
6. **Arşivle:** `ccd_session_mgmt.archive_session` (kısa `reason`). Çağrı "hook changed this call's input" ile dönerse aynı çağrıyı hatada verilen `session` alanıyla bire bir tekrarla; ikinci kez reddedilirse bırak ve raporla. Sabitli, açık ya da çalışan oturum reddedilirse raporla, zorlama.
7. **Kayıt:** "Claude Code düzeni" kartının **Kararlar**'ına değil, **Durum** satırına tarih + "kenar temizliği: X taşındı, Y arşivlendi, Z karar bekliyor" yaz (eski Durum, kartın `## Günlük` bölümünün en üstüne iner). Karar bekleyenleri kartın **Açık konular**'ına tek madde olarak (önceki temizlik maddesinin yerine) yaz.
8. **Ayın ilk çalıştırması: kart ve hafıza bakımı** ("uyku zamanı" birleştirmesi; kaynak: Stanford CS329Z L07 bellek bakımı, Mem0'nun EKLE/GÜNCELLE/SİL/DOKUNMA ayrımı). Bu ay "Claude Code düzeni" kartında "bakım:" satırı yoksa:
   - **Kartlar (bilgi kaybı yok, otomatikte de yapılır):** Durum satırında "Önceki: …" zinciri biriken kartlarda yalnız son durumu bırak; eskileri tarihleriyle kartın sonundaki `## Günlük` bölümüne (yoksa aç, en yeni üstte) taşı. Metni değiştirme, yalnız yerini değiştir.
   - **Hafıza (yalnız rapor):** `Bilgi/hafiza/*/` altında, aynı projede birbirini tekrarlayan, birbiriyle çelişen, dosya/fonksiyon/yol adı artık var olmayan ya da 90+ gündür güncellenmemiş ve kartta karşılığı olan notları bul. Her biri için öneri: GÜNCELLE / BİRLEŞTİR / SİL / DOKUNMA. Otomatik kipte hiçbir hafıza dosyasını değiştirme; öneriler kartın Açık konular'ına tek madde ("hafıza bakımı: N öneri, ayrıntı <rapor yolu>") olarak yazılır ve rapor `Bilgi/hafiza-bakimi/<YYYY-MM>.md`'ye konur. Elle kipte listeyi göster, onaylananları uygula, `MEMORY.md` dizinlerini güncelle.
   - Kartın Durum satırına "bakım: K kart sadeleşti, N hafıza önerisi" ekle.
9. **Rapor:** üç kısa liste — taşınan, arşivlenen, karar bekleyen (neden); ayın ilk çalıştırmasıysa bakım özeti. Otomatik kipte bu raporun ilk satırı tek cümlelik özet olsun.

## Yapma
- Silme (`delete_session`) yok; yalnız arşiv.
- Kart ya da düzen belgesindeki kuralları kendi başına değiştirme; yalnız "Açık kalsın" listesine kullanıcının dediğini ekle.
- Başka araçların otomatik açtığı ajan oturumlarına (ör. kendi düzeni olan ajan sistemleri) dokunma; bunları belgedeki "Açık kalsın"a ya da kapsam dışı notuna yaz.
