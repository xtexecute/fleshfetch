"""Mod archive (.zip) and folder importer for desktop and Android SAF URIs."""

from __future__ import annotations

import json
import os
import re
import shutil
import tempfile
import urllib.parse
import zipfile

from PySide6.QtCore import QDir, QDirIterator, QFile, QFileInfo, QIODevice, QUrl

SKIP_NAMES = {"__pycache__", ".git", "__MACOSX", ".DS_Store", "Thumbs.db"}
MAX_ZIP_BYTES = 256 * 1024 * 1024
MAX_COPY_DEPTH = 24
_COPY_CHUNK_BYTES = 262144
_FORBIDDEN_NAME_CHARS_RE = re.compile(r'[<>:"/\\|?*\x00-\x1f]')


def _sanitize_folder_name(raw_name: str, fallback: str = "imported_mod") -> str:
    """Turn a filename, URI segment, or manifest name into a safe single folder name."""
    text = urllib.parse.unquote(str(raw_name or "")).strip()
    if not text:
        return fallback
    segment = re.split(r"[/\\:]", text.rstrip("/\\"))[-1].strip()
    if segment.lower().endswith(".zip"):
        segment = segment[:-4].strip()
    segment = _FORBIDDEN_NAME_CHARS_RE.sub("_", segment).strip(" .")
    if not segment or segment in (".", ".."):
        return fallback
    return segment


def _manifest_name_hint(mod_dir: str) -> str:
    """Read a folder-name hint from manifest.json when present."""
    manifest_path = os.path.join(mod_dir, "manifest.json")
    if not os.path.isfile(manifest_path):
        return ""
    try:
        with open(manifest_path, "r", encoding="utf-8") as handle:
            manifest = json.load(handle)
    except Exception:
        return ""
    if not isinstance(manifest, dict):
        return ""
    for key in ("id", "name", "title"):
        hint = _sanitize_folder_name(str(manifest.get(key) or ""), fallback="")
        if hint:
            return hint
    return ""


def _source_url_to_local_or_uri(raw: str) -> tuple[str | None, str]:
    """Resolve a picker URL or path to (local_path_or_none, original_uri)."""
    text = str(raw or "").strip()
    if not text:
        raise ValueError("No file or folder selected.")
    url = QUrl(text)
    if url.isLocalFile():
        return (url.toLocalFile(), text)
    if text.startswith("content://"):
        return (None, text)
    return (text, text)


def _copy_qt_file_to_local(src_uri: str, dst_path: str, max_bytes: int | None = None) -> int:
    """Stream a local or Android content:// file into dst_path using QFile."""
    qf = QFile(src_uri)
    if not qf.open(QIODevice.OpenModeFlag.ReadOnly):
        raise OSError(f"Could not open '{src_uri}': {qf.errorString()}")
    total = 0
    try:
        with open(dst_path, "wb") as out:
            while True:
                chunk = bytes(qf.read(_COPY_CHUNK_BYTES))
                if not chunk:
                    break
                total += len(chunk)
                if max_bytes is not None and total > max_bytes:
                    raise ValueError(f"Selected file exceeds the {max_bytes // (1024 * 1024)} MiB import limit.")
                out.write(chunk)
    finally:
        qf.close()
    return total


def _qt_display_name(uri: str) -> str:
    """Resolve a human-readable file or directory name from a Qt/SAF URI when available."""
    for candidate in (QFileInfo(uri).fileName(), QDir(uri).dirName()):
        cleaned = urllib.parse.unquote(str(candidate or "")).strip()
        if cleaned and cleaned not in (".", ".."):
            return cleaned
    return ""


def _safe_entry_name(info: QFileInfo) -> str:
    """Extract a safe single-segment child filename from a QFileInfo (including SAF URIs)."""
    raw = str(info.fileName() or "").strip()
    if not raw or ":" in raw or "/" in raw or "\\" in raw:
        raw = str(info.filePath() or "").strip()
    cleaned = urllib.parse.unquote(raw).rstrip("/\\")
    segment = re.split(r"[/\\:]", cleaned)[-1].strip()
    if not segment or segment in (".", "..") or segment in SKIP_NAMES:
        return ""
    return _FORBIDDEN_NAME_CHARS_RE.sub("_", segment)


def _copy_qt_dir_to_local(src_uri: str, dst_dir: str, depth: int = 0, seen: set[str] | None = None) -> None:
    """Recursively copy a content:// or Qt directory tree into dst_dir."""
    if depth > MAX_COPY_DEPTH:
        raise ValueError("Selected folder nesting exceeds the maximum depth.")
    if seen is None:
        seen = set()
    if src_uri in seen:
        return
    seen.add(src_uri)

    os.makedirs(dst_dir, exist_ok=True)
    flags = QDir.Filter.Dirs | QDir.Filter.Files | QDir.Filter.NoDotAndDotDot
    qdir = QDir(src_uri)
    entries = list(qdir.entryInfoList(flags))
    if not entries:
        it = QDirIterator(src_uri, flags)
        while it.hasNext():
            it.next()
            entries.append(it.fileInfo())

    if depth == 0 and not entries:
        print(f"[mod-import] QDir found 0 entries for '{src_uri}'")

    for info in entries:
        name = _safe_entry_name(info)
        if not name:
            continue
        target_path = os.path.join(dst_dir, name)
        if info.isDir():
            _copy_qt_dir_to_local(info.filePath(), target_path, depth + 1, seen)
        elif info.isFile():
            _copy_qt_file_to_local(info.filePath(), target_path)


def _ignore_local_entries(_directory: str, names: list[str]) -> list[str]:
    """Ignore cache, VCS, and OS metadata entries when copying a mod folder."""
    return [name for name in names if name in SKIP_NAMES]


def _copy_local_dir(src_dir: str, dst_dir: str) -> None:
    """Copy a local directory into dst_dir without following symlinks."""
    if not os.path.isdir(src_dir):
        raise ValueError("The selected folder does not exist.")
    src_real = os.path.realpath(src_dir)
    dst_real = os.path.realpath(dst_dir)
    if os.path.commonpath([src_real, dst_real]) == src_real:
        raise ValueError("Cannot copy a mod folder into itself.")
    shutil.copytree(src_dir, dst_dir, symlinks=False, ignore=_ignore_local_entries, dirs_exist_ok=True)


def _safe_extract_zip(zip_path: str, stage_dir: str) -> None:
    """Safely extract a .zip archive into stage_dir with traversal, symlink, and size checks."""
    os.makedirs(stage_dir, exist_ok=True)
    stage_real = os.path.realpath(stage_dir)
    total_bytes = 0
    try:
        with zipfile.ZipFile(zip_path, "r") as zf:
            for info in zf.infolist():
                raw_name = info.filename.replace("\\", "/")
                if not raw_name or raw_name.endswith("/"):
                    continue
                parts = [part for part in raw_name.split("/") if part and part != "."]
                if not parts:
                    continue
                if raw_name.startswith("/") or re.match(r"^[A-Za-z]:", parts[0]) or ".." in parts:
                    raise ValueError(f"Refusing unsafe archive path: {info.filename}")
                if any(part in SKIP_NAMES for part in parts):
                    continue
                if ((info.external_attr >> 16) & 0o170000) == 0o120000:
                    raise ValueError(f"Refusing symlink inside archive: {info.filename}")
                total_bytes += max(0, int(info.file_size))
                if total_bytes > MAX_ZIP_BYTES:
                    raise ValueError(f"Extracted archive exceeds the {MAX_ZIP_BYTES // (1024 * 1024)} MiB limit.")

                target_path = os.path.join(stage_dir, *parts)
                target_real = os.path.realpath(target_path)
                if os.path.commonpath([stage_real, target_real]) != stage_real:
                    raise ValueError(f"Refusing archive path outside staging directory: {info.filename}")

                os.makedirs(os.path.dirname(target_path), exist_ok=True)
                with zf.open(info, "r") as src, open(target_path, "wb") as dst:
                    while True:
                        chunk = src.read(_COPY_CHUNK_BYTES)
                        if not chunk:
                            break
                        dst.write(chunk)
    except zipfile.BadZipFile as exc:
        raise ValueError("The selected file is not a valid .zip archive.") from exc


def _non_skipped_children(folder: str) -> tuple[list[str], list[str]]:
    """Return (subdirs, files) inside folder excluding SKIP_NAMES."""
    subdirs: list[str] = []
    files: list[str] = []
    for entry in sorted(os.listdir(folder)):
        if entry in SKIP_NAMES:
            continue
        full = os.path.join(folder, entry)
        if os.path.isdir(full):
            subdirs.append(entry)
        elif os.path.isfile(full):
            files.append(entry)
    return subdirs, files


def _resolve_single_mod_name(mod_dir: str, default_name: str) -> str:
    """Pick the installed folder name for a standalone mod directory."""
    sanitized_default = _sanitize_folder_name(default_name, fallback="")
    manifest_hint = _manifest_name_hint(mod_dir)
    if sanitized_default and not sanitized_default.isdigit():
        return sanitized_default
    if manifest_hint:
        return manifest_hint
    return sanitized_default or "imported_mod"


def _discover_staged_mods(stage_root: str, default_name: str, _allow_unwrap: bool = True) -> list[tuple[str, str]]:
    """Locate one or more mod directories containing mod.py inside stage_root."""
    if os.path.isfile(os.path.join(stage_root, "mod.py")):
        return [(_resolve_single_mod_name(stage_root, default_name), stage_root)]

    subdirs, files = _non_skipped_children(stage_root)
    direct_mods: list[tuple[str, str]] = []
    for entry in subdirs:
        candidate = os.path.join(stage_root, entry)
        if os.path.isfile(os.path.join(candidate, "mod.py")):
            direct_mods.append((_sanitize_folder_name(entry), candidate))
    if direct_mods:
        return direct_mods

    if _allow_unwrap and len(subdirs) == 1 and not files:
        nested = os.path.join(stage_root, subdirs[0])
        return _discover_staged_mods(nested, subdirs[0], _allow_unwrap=False)

    raise ValueError("No mod.py found in the selected archive or folder.")


def _install_staged_mods(mods: list[tuple[str, str]], dest_root: str) -> list[str]:
    """Install discovered staged mod directories into dest_root while preserving enabled.txt."""
    os.makedirs(dest_root, exist_ok=True)
    dest_real = os.path.realpath(dest_root)
    installed: list[str] = []

    for mod_id, src_dir in mods:
        safe_id = _sanitize_folder_name(mod_id)
        target_dir = os.path.join(dest_root, safe_id)
        target_real = os.path.realpath(target_dir)
        if os.path.commonpath([dest_real, target_real]) != dest_real or target_real == dest_real:
            raise ValueError(f"Unsafe mod destination folder: {safe_id}")
        src_real = os.path.realpath(src_dir)
        if os.path.commonpath([src_real, target_real]) == src_real:
            raise ValueError("Cannot install a mod folder into itself.")

        preserved_enabled: str | None = None
        existing_enabled = os.path.join(target_dir, "enabled.txt")
        incoming_enabled = os.path.join(src_dir, "enabled.txt")
        if os.path.isfile(existing_enabled) and not os.path.exists(incoming_enabled):
            try:
                with open(existing_enabled, "r", encoding="utf-8") as handle:
                    preserved_enabled = handle.read()
            except OSError:
                preserved_enabled = None

        if os.path.exists(target_dir):
            shutil.rmtree(target_dir)
        shutil.copytree(src_dir, target_dir, symlinks=False, ignore=_ignore_local_entries)

        if preserved_enabled is not None:
            with open(os.path.join(target_dir, "enabled.txt"), "w", encoding="utf-8") as handle:
                handle.write(preserved_enabled)

        installed.append(safe_id)

    return installed


def import_mod_zip(source: str, dest_root: str) -> list[str]:
    """Import one or more mods from a local or Android content:// .zip archive into dest_root."""
    local_path, original_uri = _source_url_to_local_or_uri(source)
    name_hint = local_path or _qt_display_name(original_uri) or original_uri
    default_name = _sanitize_folder_name(name_hint, fallback="imported_mod")

    with tempfile.TemporaryDirectory(prefix="ff-mod-import-") as tmpdir:
        if local_path is not None:
            if not os.path.isfile(local_path):
                raise ValueError("The selected .zip file does not exist.")
            zip_file_path = local_path
        else:
            zip_file_path = os.path.join(tmpdir, "archive.zip")
            _copy_qt_file_to_local(original_uri, zip_file_path, max_bytes=MAX_ZIP_BYTES)

        stage_dir = os.path.join(tmpdir, "extracted")
        _safe_extract_zip(zip_file_path, stage_dir)
        mods = _discover_staged_mods(stage_dir, default_name)
        return _install_staged_mods(mods, dest_root)


def import_mod_folder(source: str, dest_root: str) -> list[str]:
    """Import one or more mods from a local or Android content:// folder into dest_root."""
    local_path, original_uri = _source_url_to_local_or_uri(source)
    name_hint = local_path or _qt_display_name(original_uri) or original_uri
    default_name = _sanitize_folder_name(name_hint, fallback="imported_mod")

    with tempfile.TemporaryDirectory(prefix="ff-mod-import-") as tmpdir:
        stage_dir = os.path.join(tmpdir, "folder")
        if local_path is not None:
            _copy_local_dir(local_path, stage_dir)
        else:
            _copy_qt_dir_to_local(original_uri, stage_dir)

        mods = _discover_staged_mods(stage_dir, default_name)
        return _install_staged_mods(mods, dest_root)
