import sqlite3
import threading
from geometry_store import DB_PATH

_lock = threading.Lock()


def _connect() -> sqlite3.Connection:
    con = sqlite3.connect(DB_PATH, timeout=15.0, check_same_thread=False)
    try:
        con.execute("PRAGMA journal_mode=WAL")
        con.execute("PRAGMA synchronous=NORMAL")
    except Exception:
        pass
    return con


def _ensure_schema(con: sqlite3.Connection) -> None:
    con.execute(
        """CREATE TABLE IF NOT EXISTS kv (
  key TEXT PRIMARY KEY,
  value TEXT
)"""
    )


def get(key: str, default: str | None = None) -> str | None:
    with _lock, _connect() as con:
        _ensure_schema(con)
        cur = con.execute("SELECT value FROM kv WHERE key=?", (key,))
        row = cur.fetchone()
        return row[0] if row else default


def set(key: str, value: str):
    with _lock, _connect() as con:
        _ensure_schema(con)
        con.execute("REPLACE INTO kv(key,value) VALUES(?,?)", (key, str(value)))
        con.commit()

def get_bool(key: str, default: bool=False) -> bool:
    v = get(key, "1" if default else "0")
    return str(v).lower() in ("1","true","yes","on")

def set_bool(key: str, value: bool):
    set(key, "1" if value else "0")

def get_float(key: str, default: float=0.0) -> float:
    v = get(key, str(default))
    try:
        return float(v)
    except Exception:
        return default

def set_float(key: str, value: float):
    set(key, str(float(value)))
