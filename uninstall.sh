#!/usr/bin/env bash
# Remove the "Download URL" context-menu item and helper.
set -euo pipefail

EXT_DIR="${HOME}/.local/share/nautilus-python/extensions"
BIN_DIR="${HOME}/.local/bin"

rm -f "${EXT_DIR}/nautilus_download_url.py"
rm -f "${BIN_DIR}/gnome-ytdl-download"
# Drop the compiled cache if present.
rm -f "${EXT_DIR}/__pycache__/nautilus_download_url."*.pyc 2>/dev/null || true

echo "Removed extension and helper. Restarting Nautilus..."
nautilus -q >/dev/null 2>&1 || true
echo "Done. (yt-dlp / ffmpeg were left installed.)"
