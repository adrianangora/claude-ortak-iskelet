#!/bin/bash
# Claude-Ortak iskeletinin kurulum betiği (macOS). Genelde Claude Code, kurulum/KURULUM-CLAUDE.md
# yönergesiyle bunu kendisi çalıştırır; elle de çalıştırılabilir. Tekrar çalıştırmak zararsızdır:
# var olan dosyaların üzerine yazmaz, yalnız eksikleri ekler.
#
#   bash kurulum/kur.sh --bul
#       Bulut köklerini ve var olan Claude-Ortak klasörünü listeler (hiçbir şey değiştirmez).
#   bash kurulum/kur.sh --kok "<bulut kökü>" --makine "Ofis" [seçenekler]
#       İlk bilgisayarda: şablonu <kök>/Claude-Ortak'a kopyalar, kişiselleştirir, eşitlemeyi kurar.
#       Sonraki bilgisayarlarda: Claude-Ortak zaten bulutta olduğundan yalnız eşitlemeyi kurar.
# Seçenekler (yalnız ilk kurulumda kullanılır):
#   --ad "Ad Soyad"  --bilgisayarlar "Ofis ve ev Mac'i"  --proje-yeri "~/code ve bulut klasörü"
#   --guclu-model "claude-opus-5-5"  --hizli-model "claude-sonnet-5-5"  --github-hesap "<kullanıcı adı>"
#   --deneme   (yalnız yazılacakları gösterir)
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
SABLON="$REPO/sablon/Claude-Ortak"

bul() {
  echo "# Bulut kökü adayları"
  for d in "$HOME/Library/CloudStorage"/GoogleDrive-*/* "$HOME/Library/Mobile Documents/com~apple~CloudDocs" \
           "$HOME/Library/CloudStorage"/Dropbox* "$HOME/Dropbox" "$HOME/Library/CloudStorage"/OneDrive-*; do
    [ -d "$d" ] || continue
    case "$d" in */.shortcut-targets-by-id|*/.Encrypted|*/Shared\ drives|*/Paylaşılan\ drive*|*/Other\ computers|*/Diğer\ bilgisayarlar) continue;; esac
    if [ -d "$d/Claude-Ortak" ]; then echo "VAR   $d   (Claude-Ortak zaten burada: bu ikinci/sonraki bilgisayar)"
    else echo "ADAY  $d"; fi
  done
  echo "# Mevcut durum"
  [ -L "$HOME/.claude/CLAUDE.md" ] && echo "~/.claude/CLAUDE.md -> $(readlink "$HOME/.claude/CLAUDE.md")"
  [ -f "$HOME/.claude/CLAUDE.md" ] && [ ! -L "$HOME/.claude/CLAUDE.md" ] && echo "~/.claude/CLAUDE.md var ($(wc -l < "$HOME/.claude/CLAUDE.md" | tr -d ' ') satır; kurulumda yeni dosyaya eklenecek)"
  n=$(find "$HOME/.claude/skills" -mindepth 1 -maxdepth 1 ! -name synced ! -name '.*' 2>/dev/null | wc -l | tr -d ' ')
  echo "~/.claude/skills içinde $n kişisel skill (kurulumda ortak klasöre taşınır)"
  command -v claude >/dev/null && echo "claude CLI: var" || echo "claude CLI: YOK (Pano kurulamaz; diğerleri çalışır)"
  command -v gh >/dev/null && echo "gh CLI: var" || echo "gh CLI: yok (yalnız Git yedeği için gerekir)"
}

[ "$(uname)" = "Darwin" ] || { echo "HATA: bu iskelet yalnız macOS içindir."; exit 1; }
[ "${1:-}" = "--bul" ] && { bul; exit 0; }

KOK=""; MAKINE=""; AD=""; BILGISAYARLAR=""; PROJE_YERI=""; GUCLU="claude-opus-5-5"; HIZLI="claude-sonnet-5-5"; GH=""; DENEME=0
while [ $# -gt 0 ]; do
  case "$1" in
    --kok) KOK="$2"; shift 2;;   --makine) MAKINE="$2"; shift 2;;   --ad) AD="$2"; shift 2;;
    --bilgisayarlar) BILGISAYARLAR="$2"; shift 2;;   --proje-yeri) PROJE_YERI="$2"; shift 2;;
    --guclu-model) GUCLU="$2"; shift 2;;   --hizli-model) HIZLI="$2"; shift 2;;
    --github-hesap) GH="$2"; shift 2;;   --deneme) DENEME=1; shift;;
    *) echo "Bilinmeyen seçenek: $1"; exit 1;;
  esac
done
KOK="${KOK%/}"
[ -d "$KOK" ] || { echo "HATA: --kok bir klasör olmalı (adaylar için: bash kurulum/kur.sh --bul)"; exit 1; }
[ -n "$MAKINE" ] || { echo "HATA: --makine gerekli (ör. \"Ofis\", \"Ev\")"; exit 1; }
ORTAK="$KOK/Claude-Ortak"
ILK=1; [ -f "$ORTAK/claude-ortak.sh" ] && ILK=0

case "$KOK" in
  *GoogleDrive*) BULUT_ADI="Google Drive";; *CloudDocs*) BULUT_ADI="iCloud Drive";;
  *Dropbox*) BULUT_ADI="Dropbox";; *OneDrive*) BULUT_ADI="OneDrive";; *) BULUT_ADI="bulut klasörü";;
esac
ORTAK_YOL="$ORTAK"; case "$ORTAK" in "$HOME"/*) ORTAK_YOL="~${ORTAK#"$HOME"}";; esac

echo "Kurulum: $( [ $ILK = 1 ] && echo 'İLK bilgisayar (şablon kopyalanacak)' || echo 'sonraki bilgisayar (Claude-Ortak bulutta var)' )"
echo "Ortak klasör: $ORTAK  ·  Bu bilgisayar: $MAKINE  ·  Bulut: $BULUT_ADI"
[ $DENEME = 1 ] && { echo "(deneme: değişiklik yapılmadı)"; exit 0; }

# 1) Şablonu kopyala (var olan dosyaya dokunmadan) ve yer tutucuları yalnız yeni kopyalanan dosyalarda doldur.
GIT_BOLUM=""
if [ -n "$GH" ]; then
  GIT_BOLUM="
## Git yedeği: \`Claude-Ortak/araclar/git-yedek/\`
- \`$GH\` hesabına \`git push\` yaptıktan sonra sormadan yedeği güncelle: \`bash \"\$(dirname \"\$(readlink ~/.claude/CLAUDE.md)\")/araclar/git-yedek/git-yedekle.sh\"\` (değişmeyen repoyu atlar). Otomatik günlük yedek için aynı klasördeki \`kur-otomatik.sh\` tek bir bilgisayarda bir kez çalıştırılır.
- \"Nerede kalmıştık\" sorusunda önce bulut kökündeki \`Git-Yedek/NEREDE-KALDIK.md\`'ye bak.
"
fi
K_AD="${AD:-$(id -F 2>/dev/null || whoami)}" K_BILGISAYARLAR="${BILGISAYARLAR:-$MAKINE}" K_ORTAK_YOL="$ORTAK_YOL" \
K_BULUT_ADI="$BULUT_ADI" K_PROJE_YERI="${PROJE_YERI:-~/code ve $BULUT_ADI}" K_GUCLU_MODEL="$GUCLU" K_HIZLI_MODEL="$HIZLI" \
K_BU_MAKINE="$MAKINE" K_GIT_YEDEK_BOLUMU="$GIT_BOLUM" \
/usr/bin/python3 - "$SABLON" "$ORTAK" <<'PY'
import os, shutil, sys, datetime
src, dst = sys.argv[1], sys.argv[2]
deg = {"{{%s}}" % k[2:]: v for k, v in os.environ.items() if k.startswith("K_")}
deg["{{TARIH}}"] = datetime.date.today().strftime("%d.%m.%Y")
yeni = 0
for kok, dirs, files in os.walk(src):
    rel = os.path.relpath(kok, src)
    hedef = os.path.normpath(os.path.join(dst, rel))
    os.makedirs(hedef, exist_ok=True)
    for f in files:
        if f == ".gitkeep":
            continue
        s, d = os.path.join(kok, f), os.path.join(hedef, f)
        if os.path.exists(d):
            continue
        shutil.copy2(s, d); yeni += 1
        if f.endswith(".md"):
            t = open(d, encoding="utf-8").read()
            for k, v in deg.items():
                t = t.replace(k, v)
            open(d, "w", encoding="utf-8").write(t)
print(f"Şablondan {yeni} yeni dosya kopyalandı.")
PY
chmod +x "$ORTAK/claude-ortak.sh" "$ORTAK/mods/kur.sh" "$ORTAK"/araclar/*/*.sh 2>/dev/null
[ -n "$GH" ] && [ ! -s "$ORTAK/araclar/git-yedek/hesap.txt" ] && printf '%s\n' "$GH" > "$ORTAK/araclar/git-yedek/hesap.txt"

# 2) Bu bilgisayarda önceden yazılmış ~/.claude/CLAUDE.md varsa kaybolmasın: ortak dosyanın sonuna eklenir.
if [ -f "$HOME/.claude/CLAUDE.md" ] && [ ! -L "$HOME/.claude/CLAUDE.md" ] && [ -s "$HOME/.claude/CLAUDE.md" ]; then
  if ! grep -q "Bu bölüm $MAKINE bilgisayarındaki eski" "$ORTAK/CLAUDE.md"; then
    { echo; echo "## Eski kurallar ($MAKINE)"; echo "<!-- Bu bölüm $MAKINE bilgisayarındaki eski ~/.claude/CLAUDE.md'den eklendi; /iskelet-uyarla ile yukarıdaki bölümlere dağıtabilirsin. -->"; echo; cat "$HOME/.claude/CLAUDE.md"; } >> "$ORTAK/CLAUDE.md"
    echo "Eski ~/.claude/CLAUDE.md ortak dosyanın sonuna eklendi (asıl dosya ~/.claude/backups/ortak-yerel altına yedeklenecek)."
  fi
fi

# 3) Eşitlemeyi kur (symlink'ler, SessionStart hook'u, launchd, Pano).
bash "$ORTAK/claude-ortak.sh" --kur --makine "$MAKINE"

# 4) Doğrulama özeti
echo "# Doğrulama"
[ "$(readlink "$HOME/.claude/CLAUDE.md")" = "$ORTAK/CLAUDE.md" ] && echo "OK  CLAUDE.md bağlı" || echo "SORUN  CLAUDE.md bağlı değil"
for s in "$ORTAK"/skills/*; do
  a="$(basename "$s")"; [ "$(readlink "$HOME/.claude/skills/$a")" = "$s" ] && echo "OK  skill $a" || echo "SORUN  skill $a bağlı değil"
done
grep -q "claude-ortak.sh" "$HOME/.claude/settings.json" 2>/dev/null && echo "OK  SessionStart hook'u" || echo "SORUN  hook yok"
launchctl print "gui/$(id -u)/com.claude-ortak.esitle" >/dev/null 2>&1 && echo "OK  launchd görevi" || echo "SORUN  launchd görevi yüklü değil"
grep -q "^.*HATA" "$HOME/.claude/claude-ortak.log" 2>/dev/null && { echo "Günlükteki hatalar:"; grep "HATA" "$HOME/.claude/claude-ortak.log" | tail -5; }
echo "Pano arka planda kuruluyor olabilir; 1 dk sonra: claude plugin list | grep ortak-mods"
