import json
import os
import shutil
import sys
from pathlib import Path


DEFAULT_FUND_CODES = [
    "001811", "161725", "512690", "005827", "163406",
    "003095", "005911", "001838", "161022", "519670"
]

DATA_FILES = {
    "favorite_funds.json",
    "fund_codes_cache.json",
    "invest_cache.json",
    "watchlist_cache.json",
}


def get_data_dir():
    configured_dir = os.environ.get("FOND_DATA_DIR")
    if configured_dir:
        data_dir = Path(configured_dir).expanduser()
    elif sys.platform == "darwin":
        data_dir = Path.home() / "Library" / "Application Support" / "Fond"
    elif os.name == "nt":
        app_data = os.environ.get("APPDATA")
        data_dir = Path(app_data) / "Fond" if app_data else Path.home() / "AppData" / "Roaming" / "Fond"
    else:
        xdg_data_home = os.environ.get("XDG_DATA_HOME")
        data_dir = Path(xdg_data_home) / "fond" if xdg_data_home else Path.home() / ".local" / "share" / "fond"

    data_dir.mkdir(parents=True, exist_ok=True)
    return data_dir


def resolve_data_path(file_path):
    path = Path(file_path)
    if path.is_absolute() or path.name not in DATA_FILES:
        return path

    data_path = get_data_dir() / path.name
    if os.environ.get("FOND_DATA_DIR") and not data_path.exists():
        bundled_path = Path(__file__).resolve().parents[2] / "data" / path.name
        if bundled_path.exists():
            try:
                shutil.copy2(bundled_path, data_path)
            except Exception:
                pass
    return data_path


def normalize_fund_code(fund_code):
    code = str(fund_code).strip()
    if not code:
        return ""
    return code.zfill(6) if code.isdigit() and len(code) <= 6 else code


def read_json_file(file_path, fallback):
    data_path = resolve_data_path(file_path)
    if not data_path.exists():
        return fallback

    try:
        with open(data_path, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return fallback


def write_json_file(file_path, data, indent=None):
    try:
        data_path = resolve_data_path(file_path)
        data_path.parent.mkdir(parents=True, exist_ok=True)
        with open(data_path, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=indent)
    except Exception:
        pass


def get_cached_fund_codes():
    codes = read_json_file("fund_codes_cache.json", DEFAULT_FUND_CODES)
    if codes and isinstance(codes, list):
        return codes
    return DEFAULT_FUND_CODES


def load_invest_amts():
    return read_json_file("invest_cache.json", {})


def save_invest_amts(data):
    write_json_file("invest_cache.json", data)


def load_favorite_funds():
    raw_funds = read_json_file("favorite_funds.json", [])
    favorites = []
    seen_codes = set()

    for item in raw_funds if isinstance(raw_funds, list) else []:
        if isinstance(item, dict):
            code = normalize_fund_code(item.get("code", ""))
            name = str(item.get("name", "")).strip()
        else:
            code = normalize_fund_code(item)
            name = ""

        if code and code not in seen_codes:
            favorites.append({"code": code, "name": name})
            seen_codes.add(code)

    return favorites


def save_favorite_funds(favorites):
    write_json_file("favorite_funds.json", favorites, indent=2)


def add_favorite_fund(favorites, fund_code, fund_name=""):
    code = normalize_fund_code(fund_code)
    if not code:
        return False

    name = str(fund_name or "").strip()
    for favorite in favorites:
        if favorite["code"] == code:
            if name and not favorite.get("name"):
                favorite["name"] = name
                save_favorite_funds(favorites)
            return False

    favorites.append({"code": code, "name": name})
    save_favorite_funds(favorites)
    return True


def remove_favorite_fund(favorites, fund_code):
    code = normalize_fund_code(fund_code)
    updated_favorites = [
        favorite for favorite in favorites
        if favorite["code"] != code
    ]
    save_favorite_funds(updated_favorites)
    return updated_favorites


def move_favorite_to_top(favorites, fund_code):
    code = normalize_fund_code(fund_code)
    if not code:
        return favorites

    selected_favorite = None
    remaining_favorites = []
    for favorite in favorites:
        if favorite["code"] == code and selected_favorite is None:
            selected_favorite = favorite
        else:
            remaining_favorites.append(favorite)

    if selected_favorite is None:
        return favorites

    updated_favorites = [selected_favorite, *remaining_favorites]
    save_favorite_funds(updated_favorites)
    return updated_favorites
