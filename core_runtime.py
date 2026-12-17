"""Frontend-independent runtime initialization shared by application windows."""


def initialize_runtime(self):
    """Initialize saved state and registries without building UI or starting services.

    The caller supplies the runtime mixins, including achievement normalization,
    builtin click modifiers, and _register_default_console_commands().
    Loading mods, building the frontend, and starting services remain the caller's
    responsibility.
    """
    import time

    from defaults import (
        BASE_CURRENCIES, BASE_UPGRADES, DEFAULT_ACHIEVEMENTS,
        DEFAULT_SETTINGS, DEFAULT_STATE,
    )
    from paths import LEGACY_SETTINGS_FILE, SETTINGS_FILE, find_app_asset
    from rpc import DEFAULT_GAME_TITLE
    from save_manager import (
        DEFAULT_SAVE_ID, DEFAULT_SAVE_NAME, build_save_slot_data,
        clone_json_data, current_save_timestamp, ensure_save_storage,
        load_json, load_save_slot_data,
        normalize_save_kind, normalize_save_name, save_json,
        write_save_slot_data,
    )

    # ---------- load saved data ----------
    self.settings = load_json(SETTINGS_FILE, DEFAULT_SETTINGS, legacy_path=LEGACY_SETTINGS_FILE)
    for k, v in DEFAULT_SETTINGS.items():
        self.settings.setdefault(k, clone_json_data(v))
    if not isinstance(self.settings.get("mod_settings"), dict):
        self.settings["mod_settings"] = {}

    self.active_save_id = ensure_save_storage(self.settings)
    active_slot = load_save_slot_data(self.active_save_id)
    if active_slot is None:
        active_slot = build_save_slot_data(
            DEFAULT_SAVE_ID,
            DEFAULT_SAVE_NAME,
            DEFAULT_STATE,
            DEFAULT_ACHIEVEMENTS,
        )
        write_save_slot_data(active_slot)
        self.active_save_id = DEFAULT_SAVE_ID
        self.settings["active_save_id"] = self.active_save_id
        save_json(SETTINGS_FILE, self.settings)

    self.active_save_name = normalize_save_name(active_slot.get("name") or DEFAULT_SAVE_NAME)
    self.active_save_kind = normalize_save_kind(active_slot.get("save_kind"))
    self.active_save_created_at = active_slot.get("created_at") or current_save_timestamp()
    self.active_save_updated_at = active_slot.get("updated_at") or self.active_save_created_at
    self.active_save_last_auto_backup_at = active_slot.get("last_auto_backup_at", 0)
    self.state = clone_json_data(active_slot.get("state", DEFAULT_STATE))
    self.achievements = clone_json_data(active_slot.get("achievements", DEFAULT_ACHIEVEMENTS))
    self.active_save_required_mods = list(active_slot.get("required_mods", []))
    self.save_namespaces = clone_json_data(active_slot.get("mod_data", {}))
    if not isinstance(self.save_namespaces, dict):
        self.save_namespaces = {}
    self._normalize_progress_after_load()

    # ---------- registries ----------
    self.currencies = clone_json_data(BASE_CURRENCIES)
    self.upgrades   = clone_json_data(BASE_UPGRADES)
    self._disabled_vanilla = set()

    # primary currency: used for base per-click gain when mods replace vanilla flesh
    self.primary_currency = "flesh"
    self._base_cpc_overrides = {}
    self._rate_cache_dirty = True
    self._cached_cpc = {}
    self._cached_cps = {}

    # mods can override this to change the clickable image
    self.flesh_image_path = find_app_asset("flesh.png")

    self._builtin_tab_ids = {"upgrades", "achievements", "leaderboard", "saves", "settings", "console", "stats", "crates", "rebirth", "goals"}
    self._mod_currency_owners = {}
    self._mod_upgrade_owners = {}
    self._mod_paths = {}
    self.loaded_mod_ids = set()
    self.installed_mods = []
    self._current_mod_info = None
    self._active_mod_owner = None
    self.current_game_title = DEFAULT_GAME_TITLE
    self._event_hooks = {}
    self._mod_crate_rewards = {}
    self._next_event_hook_id = 1
    self._click_modifiers = {}
    self._next_click_modifier_id = 1
    self._in_save_event = False
    self._save_dirty = False
    self._save_dirty_auto_backup = False
    self._dirty_save_timer_id = None
    self._mod_timers = {}
    self._next_mod_timer_id = 1
    self.mod_apis = {}
    self.mod_api_aliases = {}
    self.console_commands = {}
    self.console_aliases = {}
    self._register_builtin_click_modifiers()
    self._register_default_console_commands()

    # mods can override this to change the click sound
    # default lookup lets users drop in their own wav, then falls back to bundled assets
    self.click_sound_path = find_app_asset("click.wav")

    self.start_time      = int(time.time())
    self.rpc_update_timer_id = None
    self._runtime_services_started = False
    self._startup_missing_save = None

