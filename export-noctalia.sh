#!/usr/bin/env bash
# Export the merged Noctalia v5 config into modules/features/noctalia.toml.
#
# Usage:
#   ./export-noctalia.sh          # build, export, validate, show the diff
#   ./export-noctalia.sh --write  # also replace the declarative file
#
# The wrapped package is used so the export sees both layers:
#   1. the config baked from this flake, and
#   2. the GUI overrides in ~/.local/state/noctalia/settings.toml.
#
# Runtime-only sections are removed from the export: the lockscreen widget
# layout, the "last" wallpaper selection, and per-monitor wallpaper choices.
# A [wallpaper.default] entry is only kept when it points at a real file rather
# than the bundled asset under /nix/store.
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="$repo_dir/modules/features/noctalia.toml"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "==> Building wrapped Noctalia"
nix build "path:$repo_dir#myNoctalia" --out-link "$work/noctalia" >/dev/null
noctalia="$work/noctalia/bin/noctalia"

echo "==> Validating active config"
"$noctalia" config validate

echo "==> Exporting merged config"
"$noctalia" config export > "$work/export.toml"

# The setup wizard can persist the bundled wallpaper as an absolute /nix/store
# path. Baking that would pin a store path that disappears on the next update.
drop_default=0
if grep -q '/share/noctalia/assets/noctalia-wallpaper\.png' "$work/export.toml"; then
  drop_default=1
  echo
  echo "WARNING: dropping the bundled setup-wizard wallpaper path from the export."
  echo "Pick a real wallpaper in the GUI if [wallpaper.default] should be kept."
fi

echo "==> Removing runtime-only sections"
awk -v drop_default="$drop_default" '
  BEGIN { drop = 0; prefix = "" }
  {
    if ($0 ~ /^[[:space:]]*\[/) {
      hdr = $0
      sub(/^[[:space:]]*\[/, "", hdr)
      sub(/\].*$/, "", hdr)
      gsub(/[[:space:]]/, "", hdr)

      if (drop && hdr != prefix && index(hdr, prefix ".") != 1) {
        drop = 0
        prefix = ""
      }

      should = 0
      if (hdr == "lockscreen_widgets" || index(hdr, "lockscreen_widgets.") == 1) should = 1
      if (hdr == "wallpaper.last" || index(hdr, "wallpaper.last.") == 1) should = 1
      if (hdr == "wallpaper.monitors" || index(hdr, "wallpaper.monitors.") == 1) should = 1
      if (drop_default && (hdr == "wallpaper.default" || index(hdr, "wallpaper.default.") == 1)) should = 1

      if (should) {
        drop = 1
        prefix = hdr
        next
      }
      print
      next
    }

    if (!drop) print
  }
' "$work/export.toml" > "$work/clean.toml"

echo
echo "==> Diff against modules/features/noctalia.toml"
if diff -u "$target" "$work/clean.toml"; then
  echo "No differences."
  exit 0
fi

if [[ "${1:-}" == "--write" ]]; then
  cp "$work/clean.toml" "$target"
  echo
  echo "Wrote $target"
  "$noctalia" config validate "$target"
else
  echo
  echo "Review the diff above. Re-run with --write to replace the file."
  echo "Note: this drops the comments currently in $target."
fi
