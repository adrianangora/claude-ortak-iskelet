# Claude-Ortak iskeleti

Claude Code'u (Claude Desktop → **Code** sekmesi) birkaç bilgisayarda tek bir düzenle kullanmak ve büyük işleri **yönetici + alt oturumlar** yapısıyla yürütmek için hazır bir iskelet. İçinde kimsenin işi yok; kurunca kendi işlerine göre uyarlarsın.

> Kurmak için: [KURULUM.md](KURULUM.md) (2 dakika; kurulumu Claude yapar). GitHub hesabı gerekmez.

## Ne kazandırır?

| Parça | Ne yapar |
|---|---|
| **Ortak beyin** — `CLAUDE.md` | Claude'un her oturumda okuduğu genel kurallar. Bulutta tek dosya, bütün bilgisayarlara bağlı. |
| **Eşitleme** — `claude-ortak.sh` | `~/.claude` içindeki CLAUDE.md, skill'ler, MCP kodu ve **proje hafızalarını** bulut klasörüne bağlar. Oturum açılışında, bilgisayar açılışında ve saatte bir kendiliğinden çalışır. Ofiste öğrettiğin şeyi evdeki Claude da bilir. Oturum geçmişi ve şifreler bilerek eşitlenmez. |
| **Bilgi kasası** — `Bilgi/` | Her işin bir **proje kartı** (yol, durum, kararlar, açık konular, `[[bağlantılar]]`). Claude iş bitince kartı günceller; "nerede kalmıştık" sorusunun cevabı burada. Obsidian'la açılabilir. |
| **Katmanlı iş** — `/katmanli-is` | Büyük bir iş için ayrı bir **yönetici oturum** açılır → önce `PLAN.md`, `ozellikler.json` (kabul ölçütleri, her biri "geçti: hayır" ile başlar) ve onay → iş parçalara bölünür, her parça yöneticinin altında bir **alt oturum** olur (mekanik işler hızlı/ucuz modelle ve düşük eforla, kendi git dalında) → alt oturum raporunu **kanıtla** (komut, çıktı, commit) verir, yönetici kanıtı kendisi yeniden çalıştırır, birleştirir, test eder. Push, DNS ve yayın her zaman senin onayınla. |
| **Kenar çubuğu düzeni** — `/kenar-temizligi` | "Proje kartında yaşar, oturum geçicidir": oturumları gruplara taşır, işi karta yazılmış eski oturumları arşivler (silmez). Haftalık otomatik görev. |
| **Pano** mod'u | Yazma kutusunun üstünde canlı şerit: çalışan / yeni biten / grupsuz oturumlar; **◆ Projeler** sekmesinden tek tıkla bir işin son oturumuna dön. |
| **Güvenlik** — `/guvenlik-denetimi` | Yazdığın bir uygulamayı yayına almadan önce 27 maddelik denetim; ilk turda hiçbir şeyi değiştirmez. |
| **Skill testleri** — `eval/` | Skill'lerin bir değişiklikten sonra bozulup bozulmadığını ölçer: geçici klasörde `claude -p` ile görevler çalışır, kod ya da ikinci bir model puanlar. Hazır takım: güvenlik denetimi (açıklı ve temiz örnek uygulama). Claude'un düzelttiğin hataları `eval/hatalar.md`'ye yazar, onlardan yeni test yazılır. |
| **Devir** — `/sohbet-aktar` | Kota bitince ya da başka bilgisayara geçerken oturumu eksiksiz bir `*_aktar.md` dosyasına döker; yeni oturum oradan devam eder. |
| **Kart ve uyarlama** — `/proje-karti`, `/iskelet-uyarla` | Kart açma/güncelleme; iskeleti kendi işlerine göre ayarlama (gruplar, kurallar, ilk kartlar). |
| **Not kutusu** — `iletisim/` | Bilgisayarlar ve oturumlar arası dosya tabanlı not: "Ev bilgisayarı yarın şunu yapsın." |
| **Git yedeği** (isteğe bağlı) | GitHub hesabındaki bütün repoları tam geçmişle buluta yedekler, `NEREDE-KALDIK.md` özetini yazar. |

## Nasıl çalışır?

```
Bulut klasörü (Google Drive / iCloud / Dropbox / OneDrive)
└── Claude-Ortak/                 ← senin düzenin; burada değiştirirsin
    ├── CLAUDE.md                 ─┐
    ├── skills/<ad>/SKILL.md       ├─ symlink → her bilgisayarda ~/.claude/...
    ├── mcp/                       │
    ├── Bilgi/hafiza/<proje>/     ─┘  (Claude'un proje hafızaları)
    ├── Bilgi/Projeler.md + projeler/*.md   (proje kartları)
    ├── Bilgi/Kenar Çubuğu Düzeni.md
    ├── mods/pano                 (Pano eklentisi)
    ├── iletisim/  Eklenti-Degerlendirme/  araclar/git-yedek/
    └── claude-ortak.sh           (eşitleme; hook + launchd çağırır)
```

Repo yalnız **kurulum kaynağıdır**: `kurulum/kur.sh` şablonu (`sablon/Claude-Ortak`) bulut klasörüne kopyalar, yer tutucuları senin bilgilerinle doldurur ve eşitlemeyi kurar. İkinci bilgisayarda Claude-Ortak zaten bulutta olduğundan yalnız bağlantılar kurulur.

## Gereksinimler
- macOS, Claude Desktop (Code sekmesi). Pano için Claude Code CLI (`claude` komutu).
- Birden çok bilgisayar için: hepsinde aynı bulut hesabı, `Claude-Ortak` klasörü **çevrimdışı kullanılabilir**.
- Git yedeği için `gh` (GitHub CLI) ve `gh auth login`.

## Uyarlama
Kurduktan sonra yeni bir oturumda **`/iskelet-uyarla`** de. Her şey düz Markdown; kuralları, grupları, skill'leri değiştirmek için Claude'a söylemen ya da dosyayı açıp düzenlemen yeterli. Yeni bir skill eklemek: `Claude-Ortak/skills/<ad>/SKILL.md` — eşitleme onu bütün bilgisayarlara kendisi bağlar.

## Gizlilik
- Kartlara ve CLAUDE.md'ye şifre, anahtar, token yazma; Claude da yazmaz (kural CLAUDE.md'de).
- Bulut klasörünü başkasıyla paylaşma: proje hafızaları ve kartlar senin işlerini içerir.

## Lisans
MIT: kullan, değiştir, paylaş; yalnız `LICENSE` dosyasındaki telif satırını koru. Bkz. [LICENSE](LICENSE).
