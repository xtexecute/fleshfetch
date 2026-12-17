import os
import sys

from bootstrap import CONFIG_DIR

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
# The Windows launcher keeps the runtime separate from user-replaceable assets.
EXE_DIR = os.path.abspath(os.environ.get("FLESHFETCH_ROOT") or BASE_DIR)
ASSETS_DIR = os.path.join(EXE_DIR, "assets")
BASE_ASSETS_DIR = os.path.join(BASE_DIR, "assets")


def find_app_asset(filename: str) -> str:
    roots = (BASE_DIR, EXE_DIR)
    assets = (ASSETS_DIR, BASE_ASSETS_DIR)
    search = roots + assets if sys.platform == "win32" else assets + roots
    for directory in dict.fromkeys(search):
        path = os.path.join(directory, filename)
        if os.path.exists(path):
            return path
    return os.path.join(search[0], filename)


STATE_FILE        = os.path.join(CONFIG_DIR, "state.json")
SETTINGS_FILE     = os.path.join(CONFIG_DIR, "settings.json")
ACHIEVEMENTS_FILE = os.path.join(CONFIG_DIR, "achievements.json")
COUNTER_FILE      = os.path.join(CONFIG_DIR, "flesh_counter.txt")
SAVES_DIR         = os.path.join(CONFIG_DIR, "saves")
SAVE_BACKUPS_DIR  = os.path.join(SAVES_DIR, "backups")

LEGACY_STATE_FILE        = os.path.join(BASE_DIR, "state.json")
LEGACY_SETTINGS_FILE     = os.path.join(BASE_DIR, "settings.json")
LEGACY_ACHIEVEMENTS_FILE = os.path.join(BASE_DIR, "achievements.json")
LEGACY_COUNTER_FILE      = os.path.join(BASE_DIR, "flesh_counter.txt")

SYSTEM_MODS_DIR = os.path.join(BASE_DIR, "mods")
USER_MODS_DIR   = os.path.join(CONFIG_DIR, "mods")


def ensure_app_dirs():
    os.makedirs(CONFIG_DIR, exist_ok=True)
    os.makedirs(USER_MODS_DIR, exist_ok=True)
    os.makedirs(SAVES_DIR, exist_ok=True)
    os.makedirs(SAVE_BACKUPS_DIR, exist_ok=True)
