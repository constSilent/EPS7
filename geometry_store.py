# geometry_store.py
import sqlite3
from pathlib import Path
import sys, os, time

def _compute_db_path() -> str:
    """
    Preferuj plik bazy w katalogu aplikacji (tam gdzie main.py / .exe).
    Jeśli nie da się tam pisać (np. Program Files), spadnij do %APPDATA%/MenuApp/appdata.db.
    """
    try:
        # ścieżka aplikacji: obok main.py podczas dev, obok .exe gdy zbudowane
        base = Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) \
               else Path(__file__).resolve().parent
        path = base / "appdata.db"
        path.parent.mkdir(parents=True, exist_ok=True)
        # sprawdź możliwość zapisu
        with open(path, "ab"):
            pass
        return str(path)
    except Exception:
        # fallback: %APPDATA%\MenuApp\appdata.db
        appdata = Path(os.environ.get("APPDATA", str(Path.home()))) / "MenuApp"
        appdata.mkdir(parents=True, exist_ok=True)
        return str(appdata / "appdata.db")

DB_PATH = _compute_db_path()

def _connect() -> sqlite3.Connection:
    con = sqlite3.connect(DB_PATH, timeout=15.0, check_same_thread=False)
    try:
        con.execute("PRAGMA journal_mode=WAL")
        con.execute("PRAGMA synchronous=NORMAL")
    except Exception:
        pass
    return con

def _ensure_schema(con: sqlite3.Connection) -> None:
    # Tabela geometrii okien
    con.execute("""
        CREATE TABLE IF NOT EXISTS window_geometry (
            name  TEXT PRIMARY KEY,
            x     REAL NOT NULL,
            y     REAL NOT NULL,
            w     REAL NOT NULL,
            h     REAL NOT NULL
        )
    """)
    # Prosta KV (używa jej config_store)
    con.execute("""
        CREATE TABLE IF NOT EXISTS kv (
            k TEXT PRIMARY KEY,
            v TEXT
        )
    """)

# ---------- API: geometria okien ----------

def save(name: str, x: float, y: float, w: float, h: float) -> None:
    attempts, delay = 0, 0.05
    while True:
        try:
            with _connect() as con:
                _ensure_schema(con)
                con.execute(
                    "INSERT INTO window_geometry(name,x,y,w,h) VALUES (?,?,?,?,?) "
                    "ON CONFLICT(name) DO UPDATE SET x=excluded.x, y=excluded.y, w=excluded.w, h=excluded.h",
                    (name, float(x), float(y), float(w), float(h)),
                )
                con.commit()
            return
        except sqlite3.OperationalError as err:
            if "locked" in str(err).lower() and attempts < 6:
                time.sleep(delay); attempts += 1; delay *= 2
                continue
            raise

def load(name: str) -> dict | None:
    with _connect() as con:
        _ensure_schema(con)
        cur = con.execute(
            "SELECT x,y,w,h FROM window_geometry WHERE name=?", (name,)
        )
        row = cur.fetchone()
        if not row:
            return None
        x, y, w, h = row
        return {"x": float(x), "y": float(y), "w": float(w), "h": float(h)}


def clear(name: str | None = None) -> None:
    """Remove saved geometry.

    When *name* is provided, delete only that entry; otherwise remove all
    records from the ``window_geometry`` table.
    """
    attempts, delay = 0, 0.05
    while True:
        try:
            with _connect() as con:
                _ensure_schema(con)
                if name is None:
                    con.execute("DELETE FROM window_geometry")
                else:
                    con.execute(
                        "DELETE FROM window_geometry WHERE name=?", (name,)
                    )
                con.commit()
            return
        except sqlite3.OperationalError as err:
            if "locked" in str(err).lower() and attempts < 6:
                time.sleep(delay)
                attempts += 1
                delay *= 2
                continue
            raise

# Dodatkowo: przyda się czasem do debugowania
def get_db_path() -> str:
    return DB_PATH
