#!/bin/bash
# claude-ortak.sh — Claude Code'un kalıcı bilgisini bir bulut klasörü (Google Drive, iCloud Drive,
# Dropbox, OneDrive) üzerinden bilgisayarlar arasında ortaklaştırır. Betik kendi bulunduğu
# Claude-Ortak klasörünü esas alır; hiçbir yol ya da hesap adı koda gömülü değildir.
#
# Ortaklaşanlar:
#   ~/.claude/CLAUDE.md                    -> Claude-Ortak/CLAUDE.md
#   ~/.claude/skills/<kendi skill'leriniz> -> Claude-Ortak/skills/<ad>   ("synced" klasörüne dokunulmaz)
#   ~/.claude/mcp/                         -> Claude-Ortak/mcp/   (yalnız betik/kod; şifreler Keychain'de)
#   ~/.claude/projects/<proje>/memory      -> Claude-Ortak/Bilgi/hafiza/<anahtar>
#   Claude-Ortak/mods (Pano vb.)           -> kurulu değilse/eskiyse mods/kur.sh ile kurulur/güncellenir
# Ortaklaşmayanlar (bilerek): oturum kayıtları, ayarlar, giriş bilgileri, Keychain şifreleri.
#
# Kullanım:
#   bash claude-ortak.sh                           # eşitle (tekrar tekrar çalıştırılabilir)
#   bash claude-ortak.sh --kur --makine "Ofis"     # bir bilgisayarda ilk kurulum: eşitle + SessionStart hook'u + launchd
#   bash claude-ortak.sh --kaldir                  # hook'u ve launchd görevini kaldırır (symlink'ler kalır)
# Hook kurulduktan sonra her Claude oturumu açılışında, ayrıca açılışta ve saatte bir kendiliğinden çalışır.

ORTAK="$(cd "$(dirname "$0")" && pwd)"
BULUT="$(dirname "$ORTAK")"                 # bulut kökü (ör. .../My Drive, .../com~apple~CloudDocs, .../Dropbox)
BILGI="$ORTAK/Bilgi"
HAFIZA="$BILGI/hafiza"
C="$HOME/.claude"
LOG="$C/claude-ortak.log"
YEDEK="$C/backups/ortak-yerel"
ETIKET="com.claude-ortak.esitle"
PLIST="$HOME/Library/LaunchAgents/$ETIKET.plist"

# Claude Code proje klasörü adı: yoldaki harf/rakam dışı her karakter "-" olur (Türkçe harfler de).
kodla() { printf '%s' "$1" | LC_ALL=en_US.UTF-8 sed 's/[^A-Za-z0-9]/-/g'; }
ENC_HOME="$(kodla "$HOME")"
ENC_BULUT="$(kodla "$BULUT")"
# Yerel proje adı <-> buluttaki makineden bağımsız anahtar (BULUT-..., HOME-...)
# Bulut kökü bilgisayara göre farklı adlansa da (ör. "My Drive" / "Drive'ım") aynı projenin hafızası birleşir.
anahtar_yap() { case "$1" in "$ENC_BULUT"|"$ENC_BULUT"-*) echo "BULUT${1#"$ENC_BULUT"}";; "$ENC_HOME"|"$ENC_HOME"-*) echo "HOME${1#"$ENC_HOME"}";; *) echo "$1";; esac; }
yerel_ad() { case "$1" in BULUT|BULUT-*) echo "$ENC_BULUT${1#BULUT}";; HOME|HOME-*) echo "$ENC_HOME${1#HOME}";; *) echo "$1";; esac; }

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
mkdir -p "$C/skills" "$C/projects" "$YEDEK"

# --kaldir: otomatik çalışmayı durdurur, dosyalara dokunmaz
if [ "${1:-}" = "--kaldir" ]; then
  launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null; rm -f "$PLIST"
  /usr/bin/python3 - "$C/settings.json" "$ORTAK/claude-ortak.sh" <<'PY'
import json, os, sys
yol, betik = sys.argv[1], sys.argv[2]
if os.path.exists(yol):
    d = json.load(open(yol)); ss = d.get("hooks", {}).get("SessionStart", [])
    d.setdefault("hooks", {})["SessionStart"] = [g for g in ss if not any(betik in h.get("command", "") for h in g.get("hooks", []))]
    json.dump(d, open(yol, "w"), indent=2, ensure_ascii=False)
PY
  echo "Otomatik eşitleme kaldırıldı. Symlink'ler yerinde; geri almak için: bash \"$ORTAK/claude-ortak.sh\" --kur"
  exit 0
fi

mkdir -p "$ORTAK/skills" "$ORTAK/mcp" "$HAFIZA"

# Aynı anda tek çalışma (SessionStart hook'u ile launchd görevi çakışmasın). 10 dk'dan eski kilit bayat sayılır.
KILIT="$C/.claude-ortak.kilit"
find "$KILIT" -maxdepth 0 -mmin +10 -exec rmdir {} \; 2>/dev/null
mkdir "$KILIT" 2>/dev/null || exit 0
trap 'rmdir "$KILIT" 2>/dev/null' EXIT

# Yerel bir öğeyi silmek yerine yedeğe taşır.
yedekle() {
  local hedef; hedef="$(mktemp -d "$YEDEK/$(date +%Y%m%d-%H%M%S)-XXXXXX")" || return 1
  printf '%s\n' "$1" > "$hedef/KAYNAK.txt"
  mv "$1" "$hedef/" && log "yedek: $1 -> $hedef"
}

# $1 klasöründe olup $2'de olmayan dosyaları $2'ye ekler; MEMORY.md'de eksik satırları sona ekler.
birlestir() {
  local f ad
  for f in "$1"/* "$1"/.[!.]*; do
    [ -e "$f" ] && [ ! -L "$f" ] || continue
    ad="$(basename "$f")"
    if [ ! -e "$2/$ad" ]; then cp -R "$f" "$2/$ad"
    elif [ "$ad" = "MEMORY.md" ]; then grep -vxF -f "$2/$ad" "$f" >> "$2/$ad" || true
    fi
  done
}

# Yerel yolu buluttaki karşılığına bağlar. Bulutta yoksa yereli taşır; ikisi de varsa yereli birleştirip yedekler.
bagla() {
  local yerel="$1" ortak="$2"
  [ -L "$yerel" ] && [ "$(readlink "$yerel")" = "$ortak" ] && return 0
  if [ -e "$yerel" ] || [ -L "$yerel" ]; then
    if [ ! -e "$ortak" ]; then
      cp -RL "$yerel" "$ortak" && log "buluta taşındı: $yerel"
    elif [ -d "$yerel" ] && [ -d "$ortak" ] && [ ! -L "$yerel" ]; then
      birlestir "$yerel" "$ortak"; log "birleştirildi: $yerel"
    fi
    if [ -L "$yerel" ]; then rm "$yerel"; else yedekle "$yerel"; fi
  fi
  if [ -e "$yerel" ] || [ -L "$yerel" ]; then log "HATA: $yerel kaldırılamadı, bağlanmadı"; return 1; fi
  ln -s "$ortak" "$yerel" && log "bağlandı: $yerel"
}

# 1) CLAUDE.md
{ [ -e "$ORTAK/CLAUDE.md" ] || [ -e "$C/CLAUDE.md" ]; } && bagla "$C/CLAUDE.md" "$ORTAK/CLAUDE.md"

# 2) Skill'ler (synced ve gizli klasörler hariç)
for s in "$C/skills"/*; do
  ad="$(basename "$s")"; [ "$ad" = "synced" ] && continue; [ -e "$s" ] || [ -L "$s" ] || continue
  bagla "$s" "$ORTAK/skills/$ad"
done
for s in "$ORTAK/skills"/*; do [ -e "$s" ] && bagla "$C/skills/$(basename "$s")" "$s"; done

# 3) MCP sunucularının kodu (şifreler Keychain'de, buluta gitmez)
{ [ -d "$C/mcp" ] || [ -d "$ORTAK/mcp" ]; } && bagla "$C/mcp" "$ORTAK/mcp"

# 4) Proje hafızaları (geçici scratch/tmp projeleri hariç; boş hafızalar taşınmaz)
for m in "$C/projects"/*/memory; do
  [ -d "$m" ] && [ ! -L "$m" ] || continue
  p="$(basename "$(dirname "$m")")"
  case "$p" in *scratch-workspaces*|-private-tmp*|-tmp*) continue;; esac
  anahtar="$(anahtar_yap "$p")"
  [ -n "$(ls -A "$m")" ] || [ -d "$HAFIZA/$anahtar" ] || continue
  bagla "$m" "$HAFIZA/$anahtar"
done
for h in "$HAFIZA"/*; do
  [ -d "$h" ] || continue
  p="$(yerel_ad "$(basename "$h")")"
  mkdir -p "$C/projects/$p" && bagla "$C/projects/$p/memory" "$h"
done

# 5) Okunur adlı hafıza dizini: Bilgi/Claude Hafızası.md
#    Her hafıza klasörüne projenin gerçek yolu .kaynak dosyasına bir kez yazılır (oturum kaydındaki cwd'den).
for h in "$HAFIZA"/*; do
  [ -d "$h" ] && [ ! -s "$h/.kaynak" ] || continue
  p="$(yerel_ad "$(basename "$h")")"; cwd=""
  while IFS= read -r aday; do
    [ "$(kodla "$aday")" = "$p" ] && { cwd="$aday"; break; }
  done < <(for j in "$C/projects/$p"/*.jsonl; do [ -f "$j" ] && head -50 "$j" | grep -o '"cwd":"[^"]*"' | cut -d'"' -f4; done | sort -u)
  [ -n "$cwd" ] || continue
  case "$cwd" in "$BULUT"/*) cwd="Bulut/${cwd#"$BULUT"/}";; "$HOME"*) cwd="~${cwd#"$HOME"}";; esac
  printf '%s\n' "$cwd" > "$h/.kaynak"
done
DIZIN="$BILGI/Claude Hafızası.md"; GECICI="$(mktemp)"
{
  echo "# Claude Hafızası"
  echo
  echo "> Bu sayfa \`claude-ortak.sh\` tarafından her Claude oturumu açılışında yeniden yazılır; elle düzenlemeyin."
  echo "> Her satır bir projenin Claude hafızasını açar. Proje kartları: [[Projeler]]."
  echo
  for h in "$HAFIZA"/*; do
    [ -d "$h" ] || continue
    k="$(basename "$h")"; yol="$(cat "$h/.kaynak" 2>/dev/null)"
    case "$yol" in
      "") case "$k" in BULUT-*) ad="${k#BULUT-}";; HOME-*) ad="${k#HOME-}";; *) ad="$k";; esac;;
      "~") ad="Ana klasör (~)";;
      *) ad="$(basename "$yol")";;
    esac
    n="$(find "$h" -maxdepth 1 -name '*.md' ! -name MEMORY.md | wc -l | tr -d ' ')"
    printf '%s\t- [[hafiza/%s/MEMORY|%s]] — `%s` · %s not\n' "$ad" "$k" "$ad" "${yol:-yol bilinmiyor}" "$n"
  done | LC_ALL=tr_TR.UTF-8 sort -f | cut -f2-
} > "$GECICI"
if ! cmp -s "$GECICI" "$DIZIN"; then mv "$GECICI" "$DIZIN"; log "dizin güncellendi"; else rm -f "$GECICI"; fi

# 6) Mod'lar (Claude-Ortak/mods, eklenti deposu "ortak-mods"): kurulu değilse ya da depodaki
#    sürüm kurulu sürümden yeniyse mods/kur.sh arka planda çalışır. Yeni sürüm bir sonraki oturumda görünür.
CLAUDE_BIN="$(command -v claude || true)"
for b in "$HOME/.local/bin/claude" /opt/homebrew/bin/claude /usr/local/bin/claude; do
  [ -z "$CLAUDE_BIN" ] && [ -x "$b" ] && CLAUDE_BIN="$b"
done
if [ -f "$ORTAK/mods/kur.sh" ]; then
  if [ -z "$CLAUDE_BIN" ]; then
    log "mods: claude komutu yok, Pano kurulamadı (Claude Code CLI kurulmalı)"
  else
    GUNCEL="$(/usr/bin/python3 - "$ORTAK/mods" "$C/plugins/installed_plugins.json" <<'PY'
import json, os, sys
depo, kayit = sys.argv[1:]
d = json.load(open(kayit)).get("plugins", {}) if os.path.exists(kayit) else {}
eski = []
for ad in sorted(os.listdir(depo)):
    pj = os.path.join(depo, ad, ".claude-plugin", "plugin.json")
    if not os.path.isfile(pj):
        continue
    v = json.load(open(pj)).get("version", "0")
    kurulu = (d.get(f"{ad}@ortak-mods") or [{}])[0].get("version")
    surum = lambda s: tuple(int(x) if x.isdigit() else 0 for x in str(s).split("."))
    if kurulu is None or surum(v) > surum(kurulu):
        eski.append(f"{ad}:{kurulu or '-'}->{v}")
print(" ".join(eski))
PY
)"
    if [ -n "$GUNCEL" ]; then
      log "mods: kurulum/güncelleme başladı ($GUNCEL)"
      ( PATH="$(dirname "$CLAUDE_BIN"):$PATH" nohup bash "$ORTAK/mods/kur.sh" >> "$LOG" 2>&1 & )
    fi
  fi
fi

# 7) İlk kurulum (--kur): bilgisayar adı, SessionStart hook'u ve launchd görevi
if [ "${1:-}" = "--kur" ]; then
  [ "${2:-}" = "--makine" ] && [ -n "${3:-}" ] && printf '%s\n' "$3" > "$C/claude-ortak.makine"
  [ -s "$C/claude-ortak.makine" ] || (scutil --get ComputerName 2>/dev/null || hostname) > "$C/claude-ortak.makine"
  /usr/bin/python3 - "$C/settings.json" "$ORTAK/claude-ortak.sh" <<'PY'
import json, os, sys
yol, betik = sys.argv[1], sys.argv[2]
d = json.load(open(yol)) if os.path.exists(yol) else {}
komut = f'bash "{betik}" >/dev/null 2>&1 || true'
ss = d.setdefault("hooks", {}).setdefault("SessionStart", [])
if not any(h.get("command") == komut for g in ss for h in g.get("hooks", [])):
    ss.append({"hooks": [{"type": "command", "command": komut}]})
    json.dump(d, open(yol, "w"), indent=2, ensure_ascii=False)
    print("SessionStart hook'u eklendi.")
else:
    print("SessionStart hook'u zaten var.")
PY
  # launchd: oturum açılışında bulut henüz eşitlenmemiş olabilir (uykudan uyanış); görev açılışta ve saatte bir de çalıştırır.
  P_GECICI="$(mktemp)"
  BETIK_XML="$(printf '%s' "$ORTAK/claude-ortak.sh" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')"
  cat > "$P_GECICI" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$ETIKET</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$BETIK_XML</string></array>
  <key>EnvironmentVariables</key><dict>
    <key>HOME</key><string>$HOME</string>
    <key>PATH</key><string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>StartInterval</key><integer>3600</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$C/claude-ortak-launchd.log</string>
  <key>StandardErrorPath</key><string>$C/claude-ortak-launchd.log</string>
</dict></plist>
EOF
  if ! cmp -s "$P_GECICI" "$PLIST"; then
    mkdir -p "$(dirname "$PLIST")" && mv "$P_GECICI" "$PLIST"
    launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null
    if launchctl bootstrap "gui/$(id -u)" "$PLIST" 2>>"$LOG"; then echo "launchd görevi kuruldu ($ETIKET)."; log "launchd görevi kuruldu"
    else echo "UYARI: launchd görevi yüklenemedi; ayrıntı $LOG"; fi
  else
    rm -f "$P_GECICI"; echo "launchd görevi zaten güncel."
  fi
  echo "Kurulum bitti ($(cat "$C/claude-ortak.makine")). Kayıt: $LOG"
fi
exit 0
