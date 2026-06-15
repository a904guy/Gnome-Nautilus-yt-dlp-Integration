"""
Nautilus extension: adds a "Download URL" item to the right-click context menu.

Works with both the Nautilus 4.0 (GNOME 43+) and 3.0 python bindings. The menu
item appears on the folder background (so you can download into the folder you
are currently viewing) and on a single selected folder. Activating it launches
the standalone GTK helper `gnome-ytdl-download`, passing the target directory.
"""

import os
import shutil
import subprocess

import gi

# Prefer the modern binding, fall back to older ones. Distros ship varying
# micro-versions of the 4.x typelib (e.g. 4.1 on GNOME 50), so probe a range.
_NAUTILUS_API = None
for _ver in ("4.1", "4.0", "3.0"):
    try:
        gi.require_version("Nautilus", _ver)
        _NAUTILUS_API = _ver
        break
    except ValueError:
        continue

from gi.repository import GObject, Nautilus  # noqa: E402


def _find_helper():
    """Locate the gnome-ytdl-download helper executable."""
    found = shutil.which("gnome-ytdl-download")
    if found:
        return found
    # Common install location even when ~/.local/bin is not on Nautilus' PATH.
    candidate = os.path.expanduser("~/.local/bin/gnome-ytdl-download")
    if os.path.exists(candidate):
        return candidate
    return None


def _path_from_file_info(file_info):
    """Return a local filesystem path for a Nautilus.FileInfo, or None."""
    if file_info is None:
        return None
    try:
        location = file_info.get_location()
        if location is not None:
            path = location.get_path()
            if path:
                return path
    except Exception:
        pass
    # Fall back to parsing the URI.
    uri = file_info.get_uri()
    if uri and uri.startswith("file://"):
        from urllib.parse import unquote, urlparse

        return unquote(urlparse(uri).path)
    return None


class DownloadURLExtension(GObject.GObject, Nautilus.MenuProvider):
    """Adds the "Download URL" context-menu entry."""

    def _make_item(self, dest_dir):
        item = Nautilus.MenuItem(
            name="DownloadURLExtension::download_url",
            label="Download URL",
            tip="Download a video or audio URL into this folder with yt-dlp",
            icon="folder-download-symbolic",
        )
        item.connect("activate", self._on_activate, dest_dir)
        return item

    def _on_activate(self, menu_item, dest_dir):
        helper = _find_helper()
        if not helper:
            # Surface the problem instead of failing silently.
            try:
                subprocess.Popen(
                    [
                        "notify-send",
                        "Download URL",
                        "Helper 'gnome-ytdl-download' not found. Re-run install.sh.",
                    ]
                )
            except Exception:
                pass
            return
        env = dict(os.environ)
        cmd = [helper]
        if dest_dir:
            cmd += ["--dest", dest_dir]
        subprocess.Popen(cmd, env=env, cwd=dest_dir or None)

    # --- Nautilus 4.0 signatures: (self, files) / (self, folder) -----------
    # --- Nautilus 3.0 signatures: (self, window, files) / (..., folder) ----
    # Using *args keeps a single implementation working across both.

    def get_background_items(self, *args):
        folder = args[-1] if args else None
        dest = _path_from_file_info(folder)
        return [self._make_item(dest)]

    def get_file_items(self, *args):
        files = args[-1] if args else None
        if not files:
            return []
        target = files[0]
        # A single selected folder: download into it. Otherwise (a file, or a
        # multi-selection): download into the folder that contains it. This is
        # what makes the item reachable in list view, where there is no empty
        # background to right-click.
        if len(files) == 1 and target.is_directory():
            dest = _path_from_file_info(target)
        else:
            path = _path_from_file_info(target)
            dest = os.path.dirname(path) if path else None
        if not dest:
            return []
        return [self._make_item(dest)]
