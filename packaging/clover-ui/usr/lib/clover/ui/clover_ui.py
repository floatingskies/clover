#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Clover GNU/Linux - shared UI helpers (clover_ui)
=====================================================================
Small, dependency-light module shared by the Clover GTK 3 tools:
  - design tokens (spacing, sidebar/card sizes, line limits, icon sizes)
  - deterministic icon resolver: theme icon -> bundled Clover icon ->
    one clean fallback (never a loose blank sheet)
  - line clamp helper for cards (clean "..." at the end of a full line)
  - guarded read-only metrics (memory, disk, kernel, init) with an explicit
    "Unavailable" fallback instead of a silent "?"
  - edition profile detection (desktop, summit, server, netinstall) from
    /etc/clover-release, /etc/os-release CLOVER_EDITION or /etc/clover/edition
    and feature flags for Summit (LTS/schools/office) and Server (hardening)

No custom GTK CSS is used: the tokens only tune sizes and spacing so every
tool follows the active GTK theme (light or dark).
"""
from __future__ import annotations

import os
import re
from pathlib import Path

VERSION = "26.12.15"
UNAVAILABLE = "Unavailable"


# ---------------------------------------------------------------------------
# Design tokens
# ---------------------------------------------------------------------------
class Tokens:
    """Shared sizes so Central Clover and Yogurt share one visual rhythm."""

    SIDEBAR_WIDTH = 236
    SIDEBAR_PAD = 12
    SIDEBAR_ROW_PAD = 8
    SIDEBAR_ICON = 18
    CONTENT_PAD = 20

    CARD_MIN_WIDTH = 268
    CARD_HEIGHT = 176
    CARD_PAD = 16
    CARD_SPACING = 8
    CARD_ICON = 40
    CARD_GAP = 12

    GRID_ICON = 52
    GRID_CARD_WIDTH = 172
    GRID_CARD_HEIGHT = 176
    GRID_GAP = 10

    TITLE_LINES = 2
    DESC_LINES = 3
    BADGE_CHARS = 18
    TITLE_CHARS = 26
    DESC_CHARS = 36

    ICON_SMALL = 16
    ICON_NAV = 18
    ICON_TILE = 20
    ICON_DIALOG = 48


TOKENS = Tokens()


# ---------------------------------------------------------------------------
# Icon resolver
# ---------------------------------------------------------------------------
# Theme icon names with deterministic fallbacks. Breeze (KDE) and Adwaita
# (GTK) name some icons differently, so every semantic icon lists aliases.
ICON_ALIASES = {
    "applications-office": ("x-office-document", "applications-other", "package-x-generic"),
    "applications-system": ("preferences-system", "emblem-system", "applications-other"),
    "applications-games": ("applications-games-symbolic", "applications-other"),
    "applications-graphics": ("applications-graphics-symbolic", "applications-other"),
    "applications-education": ("applications-education-symbolic", "applications-other"),
    "applications-utilities": ("applications-utilities-symbolic", "applications-other"),
    "applications-development": ("applications-development-symbolic", "applications-other"),
    "applications-internet": ("applications-internet-symbolic", "applications-other"),
    "applications-multimedia": ("applications-multimedia-symbolic", "applications-other"),
    "applications-other": ("applications-other-symbolic", "package-x-generic"),
    "preferences-system": ("preferences-system-symbolic", "emblem-system", "applications-system"),
    "preferences-other": ("preferences-other-symbolic", "preferences-system"),
    "preferences-desktop-theme": ("preferences-desktop-theme-symbolic", "preferences-desktop-color", "preferences-system"),
    "preferences-desktop-color": ("preferences-desktop-color-symbolic", "preferences-desktop-theme"),
    "preferences-desktop-wallpaper": ("preferences-desktop-wallpaper-symbolic", "preferences-desktop-theme"),
    "preferences-desktop-locale": ("preferences-desktop-locale-symbolic", "preferences-desktop"),
    "preferences-desktop-font": ("preferences-desktop-font-symbolic", "preferences-desktop"),
    "preferences-desktop-accessibility": ("preferences-desktop-accessibility-symbolic", "preferences-desktop"),
    "preferences-system-network": ("preferences-system-network-symbolic", "network-workgroup", "network-wired"),
    "preferences-system-time": ("preferences-system-time-symbolic", "preferences-system"),
    "preferences-system-services": ("preferences-system-services-symbolic", "preferences-system"),
    "preferences-system-bluetooth": ("preferences-system-bluetooth-symbolic", "bluetooth"),
    "network-wired": ("network-wired-symbolic", "network-workgroup", "network-wireless"),
    "network-wireless": ("network-wireless-symbolic", "network-workgroup", "network-wired"),
    "network-server": ("network-server-symbolic", "network-workgroup", "network-wired"),
    "drive-harddisk": ("drive-harddisk-root", "drive-harddisk-system", "drive-removable-media"),
    "drive-harddisk-system": ("drive-harddisk-root", "drive-harddisk"),
    "system-software-update": ("software-update-available", "software-update-available-symbolic", "view-refresh"),
    "system-software-install": ("system-software-install-symbolic", "package-x-generic", "system-software-update"),
    "system-users": ("system-users-symbolic", "user-home"),
    "system-help": ("help-browser", "help-about", "help-contents"),
    "system-run": ("system-run-symbolic", "application-x-executable"),
    "system-search": ("system-search-symbolic", "edit-find"),
    "system-search-symbolic": ("system-search", "edit-find"),
    "utilities-system-monitor": ("utilities-system-monitor-symbolic", "applications-system"),
    "utilities-terminal": ("utilities-terminal-symbolic", "system-run"),
    "user-home": ("user-home-symbolic", "go-home"),
    "computer": ("computer-symbolic", "applications-system"),
    "video-display": ("video-display-symbolic", "video-x-generic", "computer"),
    "audio-x-generic": ("audio-x-generic-symbolic", "audio-volume-high"),
    "audio-volume-high": ("audio-volume-high-symbolic", "audio-x-generic"),
    "multimedia-video-player": ("video-x-generic", "video-display", "applications-multimedia"),
    "input-keyboard": ("input-keyboard-symbolic", "preferences-desktop"),
    "input-mouse": ("input-mouse-symbolic", "preferences-desktop"),
    "printer": ("printer-symbolic", "system-print"),
    "camera-web": ("camera-web-symbolic", "camera-photo"),
    "battery-good": ("battery-good-symbolic", "battery"),
    "bluetooth": ("bluetooth-symbolic", "preferences-system-bluetooth"),
    "security-high": ("security-high-symbolic", "preferences-system"),
    "document-save": ("document-save-symbolic", "document-save-as"),
    "edit-clear": ("edit-clear-symbolic", "user-trash"),
    "edit-delete": ("edit-delete-symbolic", "user-trash"),
    "edit-undo": ("edit-undo-symbolic", "view-refresh"),
    "edit-copy": ("edit-copy-symbolic", "edit-copy"),
    "tools-wizard": ("tools-wizard-symbolic", "applications-system"),
    "text-x-log": ("text-x-generic", "text-x-script", "accessories-text-editor"),
    "accessories-text-editor": ("accessories-text-editor-symbolic", "text-x-generic"),
    "help-about": ("help-about-symbolic", "system-help"),
    "view-refresh": ("view-refresh-symbolic", "system-software-update"),
    "view-refresh-symbolic": ("view-refresh", "system-software-update"),
    "go-next-symbolic": ("go-next", "go-previous"),
    "emblem-ok-symbolic": ("emblem-ok", "dialog-ok-apply", "emblem-default"),
    "emblem-ok": ("emblem-ok-symbolic", "dialog-ok-apply", "emblem-default"),
    "emblem-default": ("emblem-ok-symbolic", "dialog-ok-apply"),
    "dialog-ok-apply": ("emblem-ok-symbolic", "emblem-default"),
    "dialog-warning": ("dialog-warning-symbolic", "emblem-warning"),
    "dialog-warning-symbolic": ("dialog-warning", "emblem-warning"),
    "dialog-error": ("dialog-error-symbolic", "emblem-error"),
    "dialog-error-symbolic": ("dialog-error", "emblem-error"),
    "package-x-generic": ("system-software-install", "package-x-generic-symbolic", "applications-other"),
    "application-x-executable": ("application-x-executable-symbolic", "system-run", "preferences-other"),
    "application-x-appimage": ("application-x-executable", "system-software-install"),
    "flatpak": ("system-software-install", "package-x-generic"),
    "emblem-system": ("emblem-system-symbolic", "preferences-system"),
}

# Local Clover icons shipped by clover-base-config (used before the generic
# fallback, so Clover tools keep their own crisp artwork).
LOCAL_ICONS = {
    "clover-doctor": (
        "/usr/share/pixmaps/clover-doctor.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-doctor.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-doctor.png",
    ),
    "clover-rescue": (
        "/usr/share/pixmaps/clover-rescue.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-rescue.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-rescue.png",
    ),
    "clover-services": (
        "/usr/share/pixmaps/clover-services.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-services.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-services.png",
    ),
    "clover-help": (
        "/usr/share/pixmaps/clover-help.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-help.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-help.png",
    ),
    "clover-install": (
        "/usr/share/pixmaps/clover-install.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-install.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-install.png",
    ),
    "clover-logo": (
        "/usr/share/pixmaps/clover-logo.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-logo.png",
        "/usr/share/icons/hicolor/128x128/apps/clover-logo.png",
    ),
    "clover-tux": (
        "/usr/share/pixmaps/clover-tux.png",
        "/usr/share/icons/hicolor/256x256/apps/clover-tux.png",
    ),
}

# When GTK cannot decode SVG icons (gdk-pixbuf SVG loader missing, i.e.
# librsvg2-common not installed), theme.has_icon() can still be True while
# lookup_icon() fails and GTK paints a generic placeholder. For that case,
# map semantic icons to PNG icons that GTK can always render: bundled Clover
# artwork or PNG app icons already on disk.
SEMANTIC_PNG = {
    "utilities-system-monitor": ("clover-doctor",),
    "preferences-system": ("clover-services",),
    "applications-system": ("clover-services",),
    "preferences-system-services": ("clover-services",),
    "preferences-other": ("clover-services",),
    "applications-utilities": ("clover-services",),
    "preferences-desktop": ("clover-services",),
    "tools-wizard": ("clover-services",),
    "applications-office": ("libreoffice-startcenter", "clover-install"),
    "x-office-document": ("libreoffice-writer", "clover-install"),
    "x-office-spreadsheet": ("libreoffice-calc", "clover-install"),
    "x-office-presentation": ("libreoffice-impress", "clover-install"),
    "system-help": ("clover-help",),
    "help-browser": ("clover-help",),
    "help-about": ("clover-help",),
    "help-contents": ("clover-help",),
    "system-software-install": ("clover-install",),
    "system-software-update": ("clover-install",),
    "package-x-generic": ("clover-install",),
    "applications-other": ("clover-install",),
    "drive-harddisk": ("clover-rescue",),
    "drive-harddisk-root": ("clover-rescue",),
    "drive-removable-media": ("clover-rescue",),
    "user-home": ("clover-tux",),
    "system-users": ("clover-tux",),
    "computer": ("clover-logo",),
}
PNG_CONTEXTS = ("apps", "devices", "actions", "places", "status", "mimetypes", "categories")
PNG_SIZES = (256, 128, 96, 64, 48, 32, 24, 22, 16)
PNG_THEME_BASES = ("/usr/share/icons/hicolor", "/usr/local/share/icons/hicolor")
PNG_PIXMAP_DIRS = ("/usr/share/pixmaps", "/usr/local/share/pixmaps")

# Last-resort crisp fallback: a bundled Clover icon if present, otherwise the
# theme's generic executable icon. Never a blank document sheet.
FALLBACK_ICON = "application-x-executable"
BUNDLED_FALLBACK_FILES = (
    "/usr/share/pixmaps/clover-services.png",
    "/usr/share/pixmaps/clover-logo.png",
    "/usr/share/icons/hicolor/256x256/apps/clover-services.png",
    "/usr/share/icons/hicolor/256x256/apps/clover-logo.png",
)
BUNDLED_FALLBACK_ICONS = (
    "clover-services",
    "clover-logo",
    "application-x-executable",
    "system-run",
    "image-missing",
    "preferences-other",
)
GENERIC_ICONS = (
    FALLBACK_ICON,
    "application-x-executable-symbolic",
    "image-missing",
    "package-x-generic",
    "preferences-other",
    "system-run",
)


class IconResolver:
    """Deterministic icon resolution: theme -> local Clover -> clean fallback."""

    def __init__(self, theme=None, aliases=None, local=None, cache=None):
        self.theme = theme
        self.aliases = dict(ICON_ALIASES)
        if aliases:
            self.aliases.update(aliases)
        self.local = dict(LOCAL_ICONS)
        if local:
            self.local.update(local)
        self.cache = cache if cache is not None else {}
        self._lookup = {}
        self._png = {}

    def set_theme(self, theme):
        self.theme = theme
        self.cache.clear()
        self._lookup.clear()
        self._png.clear()

    def theme_has(self, name):
        if not name or self.theme is None:
            return False
        if name in self._lookup:
            return self._lookup[name]
        ok = False
        try:
            # lookup_icon() only succeeds when GTK can decode the icon.
            # has_icon() can be True for SVG icons that fail to load when
            # the gdk-pixbuf SVG loader (librsvg2-common) is missing.
            ok = self.theme.lookup_icon(name, 24, 0) is not None
        except Exception:
            ok = False
        self._lookup[name] = ok
        return ok

    def _local_file(self, name):
        for path in self.local.get(name, ()):
            if os.path.isfile(path):
                return path
        return ""

    def _png_file(self, name):
        if not name or "/" in name:
            return self._png.get(name, "")
        if name in self._png:
            return self._png[name]
        found = ""
        for base in PNG_THEME_BASES:
            for size in PNG_SIZES:
                size_dir = os.path.join(base, f"{size}x{size}")
                for context in PNG_CONTEXTS:
                    path = os.path.join(size_dir, context, name + ".png")
                    if os.path.isfile(path):
                        found = path
                        break
                if found:
                    break
            if found:
                break
        if not found:
            for folder in PNG_PIXMAP_DIRS:
                path = os.path.join(folder, name + ".png")
                if os.path.isfile(path):
                    found = path
                    break
        self._png[name] = found
        return found

    def _png_for_name(self, png_name):
        if png_name.startswith("clover-"):
            return self._local_file(png_name) or self._png_file(png_name)
        return self._png_file(png_name) or self._local_file(png_name)

    def _candidates(self, name):
        out = []

        def add(value):
            if value and value not in out:
                out.append(value)

        add(name)
        for alias in self.aliases.get(name, ()):
            add(alias)
        if name.endswith("-symbolic"):
            base = name[:-9]
            add(base)
            for alias in self.aliases.get(base, ()):
                add(alias)
        else:
            add(name + "-symbolic")
        return out

    def has_icon(self, name):
        """True when the theme can decode the icon or a local PNG file exists."""
        if not name:
            return False
        if os.path.isabs(name):
            return os.path.isfile(name)
        for cand in self._candidates(name):
            if self.theme_has(cand):
                return True
            if self._local_file(cand) or self._png_file(cand):
                return True
            for png_name in SEMANTIC_PNG.get(cand, ()):
                if self._png_for_name(png_name):
                    return True
        return False

    def resolve(self, name):
        key = name or FALLBACK_ICON
        if key in self.cache:
            return self.cache[key]
        if os.path.isabs(key):
            chosen = key if os.path.isfile(key) else self._bundled_fallback()
            self.cache[key] = chosen
            return chosen
        for cand in self._candidates(key):
            if self.theme_has(cand):
                self.cache[key] = cand
                return cand
            local_path = self._local_file(cand)
            if local_path:
                self.cache[key] = local_path
                return local_path
            png_path = self._png_file(cand)
            if png_path:
                self.cache[key] = png_path
                return png_path
            for png_name in SEMANTIC_PNG.get(cand, ()):
                png_path = self._png_for_name(png_name)
                if png_path:
                    self.cache[key] = png_path
                    return png_path
        for cand in GENERIC_ICONS:
            if self.theme_has(cand):
                self.cache[key] = cand
                return cand
            local_path = self._local_file(cand) or self._png_for_name(cand) or self._png_file(cand)
            if local_path:
                self.cache[key] = local_path
                return local_path
        chosen = self._bundled_fallback()
        self.cache[key] = chosen
        return chosen

    def _bundled_fallback(self):
        for name in BUNDLED_FALLBACK_ICONS:
            path = self._local_file(name)
            if path:
                return path
        for path in BUNDLED_FALLBACK_FILES:
            if os.path.isfile(path):
                return path
        return FALLBACK_ICON


def setup_icon_theme(Gtk, prefer="breeze"):
    """Return the active GTK icon theme, preferring Breeze if core icons miss."""
    try:
        theme = Gtk.IconTheme.get_default()
    except Exception:
        return None
    if theme is None:
        return None
    try:
        usable = theme.lookup_icon("user-home", 24, 0) is not None
        if not usable and os.path.isfile(f"/usr/share/icons/{prefer}/index.theme"):
            theme.set_custom_theme(prefer)
    except Exception:
        pass
    return theme


def clamp_label(label, lines=TOKENS.TITLE_LINES, max_chars=None):
    """Word-wrap a label and cut it with a clean ellipsis after `lines` lines."""
    try:
        from gi.repository import Pango
    except Exception:
        return label
    label.set_line_wrap(True)
    label.set_line_wrap_mode(Pango.WrapMode.WORD_CHAR)
    label.set_lines(lines)
    label.set_ellipsize(Pango.EllipsizeMode.END)
    if max_chars:
        label.set_max_width_chars(max_chars)
    return label


# ---------------------------------------------------------------------------
# Guarded read-only metrics (explicit fallback instead of "?")
# ---------------------------------------------------------------------------
def human_bytes(value):
    """Format a byte count with binary units (B, KiB, MiB, GiB, TiB)."""
    try:
        value = float(value)
    except (TypeError, ValueError):
        return ""
    for unit in ("B", "KiB", "MiB", "GiB", "TiB"):
        if value < 1024 or unit == "TiB":
            if unit == "B":
                return f"{int(value)} B"
            return f"{value:.1f} {unit}"
        value /= 1024.0
    return ""


def read_kernel():
    """Kernel release, or an explicit fallback."""
    try:
        release = os.uname().release.strip()
    except Exception:
        release = ""
    return release or UNAVAILABLE


def read_init():
    """PID 1 name mapped to SysVinit/runit, or an explicit fallback."""
    try:
        comm = Path("/proc/1/comm").read_text(encoding="utf-8", errors="replace").strip()
    except OSError:
        comm = ""
    if comm in ("init", "sysvinit"):
        return "SysVinit"
    if comm in ("runit", "runit-init"):
        return "runit"
    return comm or UNAVAILABLE


def read_mem_usage():
    """Used / total memory from /proc/meminfo, or an explicit fallback."""
    try:
        info = {}
        for line in Path("/proc/meminfo").read_text(encoding="utf-8", errors="replace").splitlines():
            if ":" not in line:
                continue
            key, rest = line.split(":", 1)
            parts = rest.split()
            if parts and parts[0].isdigit():
                info[key.strip()] = int(parts[0]) * 1024
        total = info.get("MemTotal", 0)
        if total <= 0:
            return UNAVAILABLE
        avail = info.get("MemAvailable")
        if avail is None:
            avail = info.get("MemFree", 0) + info.get("Buffers", 0) + info.get("Cached", 0)
        used = max(0, total - avail)
        return f"{human_bytes(used)} / {human_bytes(total)}"
    except (OSError, ValueError):
        return UNAVAILABLE


def read_disk_usage(path="/"):
    """Used / total disk space on `path` from statvfs, or an explicit fallback."""
    try:
        st = os.statvfs(path)
        total = st.f_blocks * st.f_frsize
        free = st.f_bavail * st.f_frsize
        if total <= 0:
            return UNAVAILABLE
        used = max(0, total - free)
        pct = int(round(used * 100.0 / total))
        return f"{human_bytes(used)} / {human_bytes(total)} ({pct}%)"
    except (OSError, ValueError):
        return UNAVAILABLE


def read_metric(getter, fallback=UNAVAILABLE):
    """Run a metric getter and always return a non-empty, explicit value."""
    try:
        value = getter()
    except Exception:
        value = ""
    if value is None:
        return fallback
    text = str(value).strip()
    if not text or text in ("?", "-", "N/A"):
        return fallback
    return text


# ---------------------------------------------------------------------------
# Suggested action extraction (Doctor warnings: cause + suggested action)
# ---------------------------------------------------------------------------
_SUGGESTION_RE = re.compile(
    r"^(.*?)\s*\(([^()]*\b(?:run|reboot|install|reinstall|remove|purge|open|update|start|stop|restart|"
    r"enable|disable|check|free|customize|connect|download|configure|restore|choose|"
    r"clear|correct|re-plug|use)\b[^()]*)\)\.?\s*$",
    re.IGNORECASE,
)


def split_suggestion(message):
    """Split 'cause (suggested action)' into (cause, suggestion)."""
    text = (message or "").strip()
    match = _SUGGESTION_RE.match(text)
    if not match:
        return text, ""
    cause = match.group(1).rstrip(" .;,")
    if cause and not cause.endswith("."):
        cause += "."
    return cause, match.group(2).strip()


# ---------------------------------------------------------------------------
# Edition profile and feature flags
# ---------------------------------------------------------------------------
PROFILES = ("desktop", "summit", "server", "netinstall")
PROFILE_LABELS = {
    "desktop": "Clover GNU/Linux (Desktop)",
    "summit": "Clover Summit (LTS)",
    "server": "Clover Server",
    "netinstall": "Clover Netinstall",
}
FEATURES = {
    "desktop": {
        "backports": True, "kde_desktop": True, "rescue": True, "hardening": True,
        "server_tools": False, "summit_lts": False, "schools_office": False,
    },
    "summit": {
        "backports": False, "kde_desktop": True, "rescue": True, "hardening": True,
        "server_tools": False, "summit_lts": True, "schools_office": True,
    },
    "server": {
        "backports": False, "kde_desktop": False, "rescue": True, "hardening": True,
        "server_tools": True, "summit_lts": False, "schools_office": False,
    },
    "netinstall": {
        "backports": False, "kde_desktop": True, "rescue": True, "hardening": False,
        "server_tools": False, "summit_lts": False, "schools_office": False,
    },
}


def parse_key_values(text):
    """Parse KEY=VALUE lines (quotes stripped) from a release-style file."""
    data = {}
    for line in (text or "").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" in line:
            key, value = line.split("=", 1)
            data[key.strip()] = value.strip().strip('"').strip("'")
        elif line and "EDITION" not in data:
            data["EDITION"] = line
    return data


def read_clover_release(paths=("/etc/clover-release", "/etc/os-release", "/etc/clover/edition")):
    """Read the Clover edition hints from the release files (first wins)."""
    data = {}
    for path in paths:
        try:
            text = Path(path).read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for key, value in parse_key_values(text).items():
            data.setdefault(key, value)
    return data


def detect_profile(data=None, env=None):
    """Detect desktop / summit / server / netinstall (safe default: desktop)."""
    env = os.environ if env is None else env
    for key in ("CLOVER_PROFILE", "CLOVER_EDITION"):
        value = str(env.get(key, "")).strip().lower()
        if value in PROFILES:
            return value
    data = read_clover_release() if data is None else data
    hints = " ".join(
        str(data.get(key, ""))
        for key in ("CLOVER_EDITION", "EDITION", "EDITION_KIND", "NAME", "PRETTY_NAME")
    ).lower()
    for name in ("netinstall", "summit", "server"):
        if name in hints:
            return name
    if not data.get("CLOVER_EDITION") and not data.get("EDITION"):
        # No Clover metadata (e.g. development host): plain server has no KDE.
        if os.path.isfile("/usr/local/bin/clover-server") and not os.path.isfile("/usr/bin/systemsettings"):
            return "server"
    return "desktop"


def profile_label(profile=None):
    return PROFILE_LABELS.get(profile or detect_profile(), PROFILE_LABELS["desktop"])


def features(profile=None):
    """Feature flags for the detected (or given) edition profile."""
    return dict(FEATURES.get(profile or detect_profile(), FEATURES["desktop"]))


def action_enabled(action, profile=None):
    """Respect the optional `profiles` list of an action (feature flag)."""
    allowed = action.get("profiles")
    if not allowed:
        return True
    return (profile or detect_profile()) in allowed


def find_tool_script(name, here=None):
    """Locate a Clover tool script: sibling of the caller, installed, or repo."""
    here = Path(here or __file__).resolve()
    candidates = []
    if here.is_file() or here.suffix:
        candidates.append(here.parent / name)
    candidates.append(Path("/usr/local/bin") / name)
    for parent in here.parents:
        candidates.append(parent / name)
        # Repo layout: packaging/<pkg>/usr/local/bin/<tool>
        for pkg in ("clover-magic", "yogurt", "clover-server"):
            candidates.append(parent / pkg / "usr" / "local" / "bin" / name)
    seen = set()
    for cand in candidates:
        key = str(cand)
        if key in seen:
            continue
        seen.add(key)
        try:
            if cand.is_file():
                return key
        except OSError:
            continue
    return ""


def load_script_module(module_name, filename, here=None):
    """Load a sibling Clover script as a module to reuse its backend code."""
    import importlib.util
    from importlib.machinery import SourceFileLoader

    path = find_tool_script(filename, here)
    if not path:
        return None
    try:
        # Clover tool scripts have no .py suffix, so load them explicitly.
        loader = SourceFileLoader(module_name, path)
        spec = importlib.util.spec_from_loader(module_name, loader)
        module = importlib.util.module_from_spec(spec)
        loader.exec_module(module)
        return module
    except Exception:
        return None
