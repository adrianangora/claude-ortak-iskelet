#!/bin/bash
# Bir GitHub hesabındaki tüm repoları bulut klasörüne tam geçmişli .bundle olarak yedekler
# ve her repo için "nerede kaldık" özetini NEREDE-KALDIK.md'ye yazar.
# Kullanım: bash git-yedekle.sh        (değişmeyen repoyu atlar)
#           bash git-yedekle.sh --zorla (hepsini yeniden paketler)
# Hesap adı aynı klasördeki hesap.txt dosyasından (ya da GIT_YEDEK_HESAP'tan) okunur.
# Yedekler <bulut kökü>/Git-Yedek/ altına yazılır (GIT_YEDEK_HEDEF ile değişir).
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

# launchd kopyası ~/.local/bin'den çalışır; yerleri GIT_YEDEK_ORTAK ile alır
BETIK_DIR="$(cd "$(dirname "$0")" && pwd)"
ORTAK="${GIT_YEDEK_ORTAK:-$(cd "$BETIK_DIR/../.." && pwd)}"   # .../Claude-Ortak
HESAP="${GIT_YEDEK_HESAP:-$(tr -d ' \n' < "$ORTAK/araclar/git-yedek/hesap.txt" 2>/dev/null)}"
[ -n "$HESAP" ] || { echo "HATA: GitHub hesap adı yok ($ORTAK/araclar/git-yedek/hesap.txt)"; exit 1; }
HEDEF="${GIT_YEDEK_HEDEF:-$(dirname "$ORTAK")/Git-Yedek}"     # <bulut kökü>/Git-Yedek
KARTLAR="$ORTAK/Bilgi/projeler"
ONBELLEK="$HOME/.cache/git-yedek"                     # aynalar Drive dışında tutulur
ZORLA=0; [ "${1:-}" = "--zorla" ] && ZORLA=1
MAC="$(scutil --get ComputerName 2>/dev/null || hostname)"
SIMDI="$(date '+%d.%m.%Y %H:%M')"
mkdir -p "$ONBELLEK" "$HEDEF/repolar"
LOG="$HEDEF/son-calisma.log"
exec > >(tee "$LOG") 2>&1

if ! gh auth status >/dev/null 2>&1; then
  echo "HATA: gh oturumu yok ($MAC). 'gh auth login' gerekli."; exit 1
fi

REPOLAR=$(gh repo list "$HESAP" --limit 500 --json name,pushedAt,description,isPrivate \
  --jq '.[] | [.name, .pushedAt, (.description // ""), (if .isPrivate then "özel" else "açık" end)] | @tsv')
[ -z "$REPOLAR" ] && { echo "HATA: repo listesi boş"; exit 1; }

OZET="$(mktemp)"; TABLO="$(mktemp)"
YENI=0; AYNI=0; HATA=0

while IFS=$'\t' read -r AD PUSH ACIKLAMA GORUNUR; do
  AYNA="$ONBELLEK/$AD.git"
  if [ -d "$AYNA" ]; then
    git -C "$AYNA" remote update --prune >/dev/null 2>&1 || { echo "✗ $AD: fetch başarısız"; HATA=$((HATA+1)); continue; }
  else
    git clone --mirror -q "https://github.com/$HESAP/$AD.git" "$AYNA" 2>/dev/null \
      || gh repo clone "$HESAP/$AD" "$AYNA" -- --mirror -q \
      || { echo "✗ $AD: klonlanamadı"; HATA=$((HATA+1)); continue; }
  fi

  REFLER="$(git -C "$AYNA" for-each-ref --format='%(objectname) %(refname)' refs/heads refs/tags | shasum | cut -c1-16)"
  BUNDLE="$HEDEF/repolar/$AD.bundle"; IMZA="$HEDEF/repolar/.$AD.refs"
  if [ $ZORLA -eq 0 ] && [ -f "$BUNDLE" ] && [ "$(cat "$IMZA" 2>/dev/null)" = "$REFLER" ]; then
    AYNI=$((AYNI+1)); DURUM="değişmedi"
  else
    TMPB="$ONBELLEK/$AD.bundle.tmp"
    if git -C "$AYNA" bundle create "$TMPB" --branches --tags >/dev/null 2>&1 \
       && git -C "$AYNA" bundle verify "$TMPB" >/dev/null 2>&1; then
      # buluta yazılamazsa (ör. macOS izni yok) başarı sayılmaz.
      if cp "$TMPB" "$BUNDLE" && echo "$REFLER" > "$IMZA"; then
        rm -f "$TMPB"
        YENI=$((YENI+1)); DURUM="güncellendi"
      else
        rm -f "$TMPB"
        echo "✗ $AD: yedek buluta yazılamadı ($BUNDLE)"; HATA=$((HATA+1)); continue
      fi
    else
      echo "✗ $AD: bundle oluşturulamadı"; HATA=$((HATA+1)); continue
    fi
  fi
  echo "✓ $AD ($DURUM)"

  DAL="$(git -C "$AYNA" symbolic-ref --short HEAD 2>/dev/null || echo main)"
  SON="$(git -C "$AYNA" log -1 --format='%cd · %s' --date=format:'%d.%m.%Y %H:%M' "$DAL" 2>/dev/null)"
  BOYUT="$(du -h "$BUNDLE" | cut -f1 | tr -d ' ')"

  # İlgili Bilgi kartı (kartta repo adı geçiyorsa)
  KART=""
  if [ -d "$KARTLAR" ]; then
    # Önce kartın "Yol:" satırında, yoksa "<hesap>/<repo>" geçen kartta ara
    K="$(grep -l -E "^\- \*\*Yol:\*\*.*[/\`]$AD([\`/ ]|$)" "$KARTLAR"/*.md 2>/dev/null | head -1)"
    [ -z "$K" ] && K="$(grep -l "$HESAP/$AD\b" "$KARTLAR"/*.md 2>/dev/null | head -1)"
    [ -n "$K" ] && KART="[[$(basename "$K" .md)]]"
  fi
  printf '| %s | %s | %s | %s | %s |\n' "$AD" "${SON%% · *}" "$DAL" "$BOYUT" "${KART:-—}" >> "$TABLO"

  {
    echo "## $AD"
    echo "- **Açıklama:** ${ACIKLAMA:-—} ($GORUNUR repo)"
    echo "- **Son commit ($DAL):** $SON"
    echo "- **Yedek:** \`repolar/$AD.bundle\` ($BOYUT)  ·  **Proje kartı:** ${KART:-yok}"
    echo
    echo "**Son 5 commit:**"
    echo '```'
    git -C "$AYNA" log -5 --format='%cd  %s' --date=format:'%d.%m.%Y' "$DAL" 2>/dev/null
    echo '```'
    DOSYA=""
    for f in PROJE-DURUMU.md DURUM.md NEREDE-KALDIK.md STATUS.md PLAN.md ROADMAP.md README.md; do
      if git -C "$AYNA" cat-file -e "$DAL:$f" 2>/dev/null; then DOSYA="$f"; break; fi
    done
    if [ -n "$DOSYA" ]; then
      echo "**Repodaki \`$DOSYA\` (ilk 30 satır):**"
      echo
      git -C "$AYNA" show "$DAL:$DOSYA" 2>/dev/null | head -30 | sed 's/^#/###/' | sed 's/^/> /'
      echo
    else
      echo "_Repoda durum dosyası yok (PROJE-DURUMU.md eklenmesi önerilir)._"
    fi
    echo
  } >> "$OZET"
done <<< "$REPOLAR"

{
  echo "# Nerede kaldık — GitHub projeleri"
  echo
  echo "Son yedek: **$SIMDI** · çalıştıran: $MAC · $YENI güncellendi, $AYNI değişmedi, $HATA hata."
  echo "Bu dosya \`Claude-Ortak/araclar/git-yedek/git-yedekle.sh\` tarafından üretilir; elle düzenlemeyin (her çalışmada yeniden yazılır)."
  echo
  echo "| Repo | Son commit | Dal | Yedek | Kart |"
  echo "|---|---|---|---|---|"
  cat "$TABLO"   # gh listesi zaten son push'a göre sıralı
  echo
  echo "### Yedekten geri açma"
  echo '```bash'
  echo 'git clone "repolar/<repo>.bundle" <klasör>     # tam geçmişle açılır'
  echo "cd <klasör> && git remote set-url origin git@github.com:$HESAP/<repo>.git"
  echo '```'
  echo
  cat "$OZET"
} > "$HEDEF/NEREDE-KALDIK.md" || { echo "✗ NEREDE-KALDIK.md buluta yazılamadı"; HATA=$((HATA+1)); }

rm -f "$OZET" "$TABLO"
echo "Bitti: $YENI güncellendi, $AYNI değişmedi, $HATA hata → $HEDEF/NEREDE-KALDIK.md"
[ $HATA -eq 0 ]
