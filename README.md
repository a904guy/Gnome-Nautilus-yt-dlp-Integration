# GNOME "Download URL": a yt-dlp quick menu item

Adds a **Download URL** entry to the GNOME Files (Nautilus) right-click menu.
Click it, paste (or auto-fill) a link, and it downloads the content with
[`yt-dlp`](https://github.com/yt-dlp/yt-dlp) straight into the folder you're in.

## Screenshots

The dialog when opened with nothing on the clipboard:

![The Download URL dialog on open, with an empty URL field](docs/screenshots/dialog-empty.png)

A finished download with the Details log expanded:

![A completed download showing 100% progress and the expanded Details log](docs/screenshots/download-complete.png)

## Features

- **Right-click "Download URL"** on a folder background or a selected folder.
- **Clipboard auto-fill**: if your clipboard holds an `http(s)` link, the URL
  box is pre-filled and selected.
- **Saves into the current folder** (the one you right-clicked in).
- **Best video + audio** by default, merged with ffmpeg.
- **Live progress bar** + collapsible log.
- **Login-required content**: if a download fails in a way that looks like it
  needs a session, it auto-detects your installed browsers (Firefox, Chrome,
  Chromium, Brave, Edge, Vivaldi, Opera) and retries with
  `--cookies-from-browser`, trying Firefox first (most reliable on Linux).
- **Self-bootstrapping dependencies**: installs `yt-dlp` (via `pipx`) and
  `ffmpeg` (via `apt` on Debian/Ubuntu) on first run if they're missing.

## Install

```bash
./install.sh
```

This will:

1. Install `python3-nautilus` (the context-menu binding) on Debian/Ubuntu.
2. Install `yt-dlp` with `pipx` (user-level, no root).
3. Install `ffmpeg` with `apt` (Debian/Ubuntu).
4. Copy the extension to `~/.local/share/nautilus-python/extensions/` and the
   helper to `~/.local/bin/gnome-ytdl-download`.
5. Restart Nautilus.

Then right-click inside any folder and choose **Download URL**.

> On non-Debian distros, install `nautilus-python`, `yt-dlp`, and `ffmpeg`
> with your package manager; the helper can still bootstrap `yt-dlp` itself.

## Usage from a terminal

The helper also works standalone:

```bash
gnome-ytdl-download --dest ~/Videos                 # opens the dialog
gnome-ytdl-download --dest ~/Videos "https://..."     # pre-filled URL
```

## How it works

| Component | Role |
|-----------|------|
| `src/nautilus_download_url.py` | Nautilus `MenuProvider` extension (the menu item). Works with both the Nautilus 4.0 and 3.0 python bindings. Launches the helper with the clicked folder as `--dest`. |
| `src/gnome-ytdl-download` | GTK4/Adwaita app: URL prompt, clipboard fill, progress, cookie auto-retry, dependency bootstrap. |
| `install.sh` / `uninstall.sh` | Set up / tear down. |

## Uninstall

```bash
./uninstall.sh
```

Leaves `yt-dlp` and `ffmpeg` installed (remove them yourself if you want:
`pipx uninstall yt-dlp`).

## Notes

- Chromium-family cookies are decrypted via your login keyring; the first time
  yt-dlp reads them you may get a keyring prompt. Firefox cookies need no
  keyring and are tried first.
- Close the source browser if it holds a lock on its cookie database.
