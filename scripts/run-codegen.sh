#!/usr/bin/env bash
# Run arc-codegen over the entry points of the demo (main_<app>.4gl + <app>.per).
#   run-codegen.sh <arc-codegen cli.js> <config.json> <out dir> <app>...
# arc-codegen's form parser does not know the responsive tags of TABLE ( FLIPPED@MEDIUM ), the
# %"key" localized strings, `LABEL x : ...` labels, nor an INSTRUCTIONS section without END, all of which the forms use
# for GBC. It reads a sanitized copy instead (the forms of the program are not touched).
set -euo pipefail
CLI="$1"; CONFIG="$2"; OUT="$3"; shift 3
test -f "$CLI" || { echo "arc-codegen not found: $CLI (set ARC_GATEWAY_DIR or ARC_CODEGEN)"; exit 1; }
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
for app in "$@"; do
  cp "main_$app.4gl" "$TMP/"
  sed -E 's/^TABLE *\(.*\)/TABLE/; s/%"/"/g; s/^(SCREEN RECORD .*\))[; ]*$/\1;/; s/^(LABEL +[A-Za-z0-9_]+) *: */\1 = /' "$app.per" > "$TMP/$app.per"
  # a form that ends with its SCREEN RECORD (INSTRUCTIONS section without END) gets the END
  tail -n1 "$TMP/$app.per" | grep -q '^SCREEN RECORD' && echo END >> "$TMP/$app.per" || true
done
node "$CLI" --project "$TMP" --config "$CONFIG" --out "$OUT"
