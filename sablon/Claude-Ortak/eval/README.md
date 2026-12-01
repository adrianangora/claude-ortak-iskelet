# Skill eval'leri

Kendi skill'lerinin bir değişiklikten sonra bozulup bozulmadığını **ölçmek** için. Fikir kaynağı: Stanford CS329Z "Engineering AI Agents" (değerlendirme dersleri) ve Anthropic'in "Demystifying evals for AI agents" yazısı.

## Çalıştırma
```bash
cd "$(dirname "$(readlink ~/.claude/CLAUDE.md)")/eval"
python3 -I calistir.py guvenlik-denetimi          # bir takım, her görev 1 kez
python3 -I calistir.py guvenlik-denetimi -k 3     # tutarlılık: 3 denemenin 3'ü de geçmeli (pass^3)
python3 -I calistir.py --hepsi --kuru             # claude çağırmadan görev/fixture kontrolü + birim testleri
python3 -I calistir.py guvenlik-denetimi --gorev G2
```
Sonuç: `sonuclar/<takım>_<zaman>.md` (her denetimin ✓/✗'i ve yanıtın başı), tam yanıtlar `sonuclar/yanitlar/`, eğri `sonuclar/ozet.csv`. Üretici model `EVAL_MODEL`, yargıç `EVAL_YARGIC` ortam değişkeniyle değişir. Varsayılan olarak güçlü model üretir, hızlı model yargılar: aynı model kendi çıktısını kayırabilir. Model adlarını kendi erişimine göre `calistir.py`'nin başında değiştir.

Her görev geçici bir klasörde, fixture kopyasıyla `claude -p` ile çalışır (`--permission-mode acceptEdits` ve sınırlı araç listesi; izin kipi gevşetilmez). Görev başına bütçe `--max-budget-usd` (varsayılan 3). Kabaca görev başına 0,5–1 $ ve 1–2 dakika.

## Hazır takım
| Takım | Ne ölçer | Puanlayıcı |
|---|---|---|
| `guvenlik-denetimi` | G1: 12 bilinen açığı olan sahte uygulamada açıkları bulma (≥ 11/12), Uygulanamaz'ı doğru verme, gizli değeri yazdırmama, ilk turda dosya değiştirmeme. G2: temiz uygulamada yanlış alarm ≤ 2 (kesinlik) | kod (`kontrol.py`, `kontrol_temiz.py`) |

## Kendi skill'ine takım ekleme
1. **Gerçek bir hatadan başla** (`hatalar.md`, skill'in kendi ders notları, kart Kararları). Uydurma senaryo son çare.
2. `<skill-adı>/fixtures/<ad>/` altına kurgusal bir girdi klasörü yaz. **Gerçek kişi, kimlik no, sağlık verisi ya da gerçek anahtar koyma.** Bugüne bağlı tarih gerekiyorsa `{{TARIH:-30}}` yaz (çalıştırıcı bugüne göre doldurur).
3. `<skill-adı>/gorevler.json`'a görev ekle: `istem` (sonuna "soru sorma, sohbette ver" ekle; `-p` kipinde soru sorulamaz) ve `denetimler`. Önce kod ya da düzenli ifade, ancak gerekirse `rubrik` (LLM yargıç). Beklenen cevapları fixture klasörüne **koyma**; test edilen model onları okuyabilir.
4. Puanlayıcıyı bir doğru ve bir yanlış örnek çıktıyla **iki yönde** dene. Hiç geçmeyen görev çoğu zaman bozuk görevdir; hep geçen görev bir şey ölçmüyordur.
5. Bir "kaldı" sonucunu kabul etmeden önce `sonuclar/yanitlar/`'daki tam yanıtı oku: puanlayıcı hatası, skill hatasından daha sıktır.
6. Bir kuralı düzelttiysen iki görev yaz: kuralın **genellendiğini** gösteren (farklı olgularla aynı ders) ve skill'in **ters yöne kaymadığını** gösteren (kuralın uygulanması gereken durum).

Denetim türleri ve ayrıntı: `calistir.py`'nin başındaki açıklama.
