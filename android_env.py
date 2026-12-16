"""Platform detection and storage paths for the Android build."""

import os
import sys
import tempfile

IS_ANDROID_DEVICE = sys.platform == "android" or bool(os.environ.get("ANDROID_PRIVATE"))
IS_ANDROID_UI = IS_ANDROID_DEVICE or os.environ.get("FLESHFETCH_ANDROID") == "1"


def android_config_dir():
    private_dir = os.environ.get("ANDROID_PRIVATE")
    if private_dir:
        return os.path.join(private_dir, "fleshfetch")
    try:
        from PySide6.QtCore import QStandardPaths

        location = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.AppDataLocation)
        if location:
            return os.path.join(location, "fleshfetch")
    except Exception:
        pass
    return os.path.join(os.path.expanduser("~"), ".config", "fleshfetch")


def android_cache_dir():
    private_dir = os.environ.get("ANDROID_PRIVATE")
    if private_dir:
        return os.path.join(private_dir, "cache", "audio")
    return os.path.join(tempfile.gettempdir(), "fleshfetch", "audio")
