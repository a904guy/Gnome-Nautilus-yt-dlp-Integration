#!/usr/bin/env bash
#
# Installer for the GNOME "Download URL" yt-dlp context-menu item.
#
# - Installs the Nautilus python extension (the right-click menu item).
# - Installs the GTK helper `gnome-ytdl-download`.
# - Bootstraps runtime dependencies:
#       * python3-nautilus  (apt): needed for the context menu binding
#       * yt-dlp            (pipx, user-level)
#       * ffmpeg            (apt, Debian/Ubuntu only)
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXT_DIR="${HOME}/.local/share/nautilus-python/extensions"
BIN_DIR="${HOME}/.local/bin"

info()  { printf '\033[1;34m::\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m!!\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32mok\033[0m %s\n' "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

is_debian() { have apt-get; }

apt_install() {
    # $@ = packages
    if have pkexec; then
        pkexec apt-get update || true
        pkexec apt-get install -y "$@"
    else
        sudo apt-get update || true
        sudo apt-get install -y "$@"
    fi
}

# --- 1. Nautilus python binding -------------------------------------------
info "Checking the Nautilus python binding..."
if python3 -c "import gi; gi.require_version('Nautilus','4.0')" 2>/dev/null \
   || python3 -c "import gi; gi.require_version('Nautilus','3.0')" 2>/dev/null; then
    ok "Nautilus python binding present."
elif is_debian; then
    info "Installing python3-nautilus..."
    apt_install python3-nautilus || warn "Could not install python3-nautilus automatically."
else
    warn "python3-nautilus not found. Install your distro's 'nautilus-python' package."
fi

# --- 2. yt-dlp via pipx ----------------------------------------------------
# Verify it actually runs. A pipx venv whose Python was removed by a system
# upgrade leaves a binary that exists but fails to exec.
info "Checking yt-dlp..."
yt_dlp_runs() {
    for c in yt-dlp "${HOME}/.local/bin/yt-dlp" /usr/bin/yt-dlp; do
        command -v "$c" >/dev/null 2>&1 || [ -x "$c" ] || continue
        "$c" --version >/dev/null 2>&1 && return 0
    done
    return 1
}
if yt_dlp_runs; then
    ok "yt-dlp present and runnable."
else
    if ! have pipx; then
        info "Installing pipx..."
        if is_debian; then
            apt_install pipx || python3 -m pip install --user --break-system-packages pipx || true
        else
            python3 -m pip install --user --break-system-packages pipx || true
        fi
        have pipx || { python3 -m pipx --version >/dev/null 2>&1 && PIPX="python3 -m pipx"; }
    fi
    PIPX="${PIPX:-pipx}"
    info "Installing yt-dlp via pipx..."
    $PIPX install yt-dlp || true
    yt_dlp_runs || { info "Repairing yt-dlp environment..."; $PIPX reinstall yt-dlp || $PIPX install --force yt-dlp || warn "yt-dlp install failed."; }
    have pipx && pipx ensurepath >/dev/null 2>&1 || true
fi

# --- 3. ffmpeg -------------------------------------------------------------
info "Checking ffmpeg..."
if have ffmpeg; then
    ok "ffmpeg present."
elif is_debian; then
    info "Installing ffmpeg..."
    apt_install ffmpeg || warn "Could not install ffmpeg automatically."
else
    warn "ffmpeg missing; install it with your package manager for merged/converted output."
fi

# --- 3b. deno (yt-dlp's JS runtime for YouTube) ----------------------------
info "Checking deno (JavaScript runtime for YouTube)..."
if have deno || [ -x "${HOME}/.deno/bin/deno" ]; then
    ok "deno present."
else
    if ! have curl && is_debian; then
        apt_install curl unzip || true
    fi
    if have curl; then
        info "Installing deno (user-level, no root)..."
        DENO_INSTALL="${HOME}/.deno" sh -c \
            "curl -fsSL https://deno.land/install.sh | sh -s -- -y" \
            || warn "deno install failed (YouTube still works; some formats may be missing)."
    else
        warn "curl not available; skipping deno (optional)."
    fi
fi

# --- 4. Optional but recommended helpers ----------------------------------
for opt in notify-send:libnotify-bin zenity:zenity wl-paste:wl-clipboard xclip:xclip; do
    cmd="${opt%%:*}"; pkg="${opt##*:}"
    if ! have "$cmd" && is_debian; then
        info "Installing ${pkg} (for ${cmd})..."
        apt_install "$pkg" || warn "Could not install ${pkg}."
    fi
done

# --- 5. Install the project files -----------------------------------------
info "Installing extension and helper..."
mkdir -p "$EXT_DIR" "$BIN_DIR"
install -m 0644 "${SCRIPT_DIR}/src/nautilus_download_url.py" "${EXT_DIR}/nautilus_download_url.py"
install -m 0755 "${SCRIPT_DIR}/src/gnome-ytdl-download" "${BIN_DIR}/gnome-ytdl-download"
ok "Installed extension to ${EXT_DIR}"
ok "Installed helper to ${BIN_DIR}/gnome-ytdl-download"

case ":${PATH}:" in
    *":${BIN_DIR}:"*) : ;;
    *) warn "${BIN_DIR} is not on your PATH. Add it (e.g. 'pipx ensurepath') and re-login." ;;
esac

# --- 6. Restart Nautilus so the extension loads ----------------------------
info "Restarting Nautilus..."
nautilus -q >/dev/null 2>&1 || true
ok 'Done. Right-click inside any folder and choose "Download URL".'
