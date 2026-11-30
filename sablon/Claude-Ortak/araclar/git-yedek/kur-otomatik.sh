#!/bin/bash
# Bu bilgisayarda git yedeğini her gün 21:00'de ve oturum açılışında otomatik çalıştırır.
# Yedeği yapacak TEK bilgisayarda bir kez çalıştırın:  bash kur-otomatik.sh
# Kaldırmak için:                  bash kur-otomatik.sh --kaldir
set -e
ETIKET="com.claude-ortak.git-yedek"
PLIST="$HOME/Library/LaunchAgents/$ETIKET.plist"
BETIK_DIR="$(cd "$(dirname "$0")" && pwd)"
ORTAK="$(cd "$BETIK_DIR/../.." && pwd)"
KOPYA="$HOME/.local/bin/git-yedekle.sh"

if [ "${1:-}" = "--kaldir" ]; then
  launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
  rm -f "$PLIST" "$KOPYA"; echo "Kaldırıldı."; exit 0
fi

command -v gh >/dev/null || { echo "gh yok: 'brew install gh' ve 'gh auth login' gerekli."; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh oturumu yok: 'gh auth login' çalıştırın."; exit 1; }

mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents" "$HOME/.cache/git-yedek"
[ -s "$BETIK_DIR/hesap.txt" ] || { echo "Önce GitHub hesap adını yazın: echo HESAP_ADI > \"$BETIK_DIR/hesap.txt\""; exit 1; }
cp "$BETIK_DIR/git-yedekle.sh" "$KOPYA"; chmod +x "$KOPYA"

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$ETIKET</string>
  <key>ProgramArguments</key><array>
    <string>/bin/bash</string><string>-c</string>
    <string>cp "\$GIT_YEDEK_ORTAK/araclar/git-yedek/git-yedekle.sh" "$KOPYA" 2>/dev/null; exec /bin/bash "$KOPYA"</string>
  </array>
  <key>EnvironmentVariables</key><dict>
    <key>GIT_YEDEK_ORTAK</key><string>$ORTAK</string>
    <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
    <key>HOME</key><string>$HOME</string>
  </dict>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>21</integer><key>Minute</key><integer>0</integer></dict>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$HOME/.cache/git-yedek/launchd.log</string>
  <key>StandardErrorPath</key><string>$HOME/.cache/git-yedek/launchd.log</string>
</dict></plist>
EOF

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Kuruldu. İlk çalışma başladı; 1-2 dk sonra kontrol:"
echo "  tail ~/.cache/git-yedek/launchd.log"
echo "  head -5 \"$(dirname "$ORTAK")/Git-Yedek/NEREDE-KALDIK.md\""
echo "macOS bulut klasörüne erişim izni sorarsa 'İzin Ver' deyin."
