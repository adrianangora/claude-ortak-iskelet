#!/bin/bash
# Claude-Ortak/mods eklenti deposunu bu bilgisayara ekler ve içindeki mod'ları bütün
# oturumlar için (user kapsamı) kurar/günceller. Tekrar çalıştırmak zararsızdır.
# Claude eklentiyi ~/.claude/plugins/cache altına kopyalayıp oradan yükler; buradaki
# değişiklik kendiliğinden gelmez: mod değişince plugin.json'da sürümü artırın,
# claude-ortak.sh bir sonraki çalışmasında bu betiği kendisi çağırır.
set -u
DEPO="$(cd "$(dirname "$0")" && pwd)"
echo "Depo: $DEPO"
command -v claude >/dev/null 2>&1 || { echo "HATA: 'claude' komutu bulunamadı (Claude Code CLI)." >&2; exit 1; }

claude plugin marketplace add "$DEPO" 2>&1 | tail -2
claude plugin marketplace update ortak-mods 2>&1 | tail -1
for pj in "$DEPO"/*/.claude-plugin/plugin.json; do
  MOD="$(basename "$(dirname "$(dirname "$pj")")")"
  claude plugin install "$MOD@ortak-mods" --scope user 2>&1 | tail -2
  claude plugin update "$MOD@ortak-mods" 2>&1 | tail -1
done
claude plugin list 2>&1 | grep -A4 "@ortak-mods"
echo "Bitti. Açık oturumlarda /reload-plugins, yeni oturumlarda kendiliğinden yüklenir."
