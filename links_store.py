# links_store.py
import sqlite3
import time
from typing import List, Dict
from geometry_store import DB_PATH

def _connect() -> sqlite3.Connection:
    con = sqlite3.connect(DB_PATH, timeout=15.0, check_same_thread=False)
    try:
        con.execute("PRAGMA journal_mode=WAL")
        con.execute("PRAGMA synchronous=NORMAL")
    except Exception:
        pass
    return con

def _ensure_schema(con: sqlite3.Connection) -> None:
    con.execute("""
        CREATE TABLE IF NOT EXISTS mumble_links (
            server TEXT NOT NULL,
            name   TEXT NOT NULL,
            url    TEXT NOT NULL,
            pos    INTEGER NOT NULL DEFAULT 0,
            UNIQUE(server, name)
        )
    """)

def get_list(server: str) -> List[Dict[str, str]]:
    """Zwraca listę linków dla danego serwera w kolejności 'pos'."""
    with _connect() as con:
        _ensure_schema(con)
        cur = con.execute(
            "SELECT name, url FROM mumble_links WHERE server=? ORDER BY pos ASC, rowid ASC",
            (server,),
        )
        return [{"name": n, "url": u} for (n, u) in cur.fetchall()]

def set_all(server: str, items: List[Dict[str, str]]) -> None:
    """
    Podmienia całą listę linków dla serwera (atomowo).
    Puste wpisy są pomijane. Duplikaty 'name' w obrębie serwera nadpisują się (UNIQUE + REPLACE).
    """
    attempts, delay = 0, 0.05
    while True:
        try:
            with _connect() as con:
                _ensure_schema(con)
                con.execute("DELETE FROM mumble_links WHERE server=?", (server,))
                idx = 0
                for e in (items or []):
                    name = (e.get("name") or "").strip()
                    url  = (e.get("url")  or "").strip()
                    if not name or not url:
                        continue
                    con.execute(
                        "INSERT OR REPLACE INTO mumble_links(server,name,url,pos) VALUES (?,?,?,?)",
                        (server, name, url, idx),
                    )
                    idx += 1
                con.commit()
            return
        except sqlite3.OperationalError as err:
            # Retry na „database is locked”
            if "locked" in str(err).lower() and attempts < 6:
                time.sleep(delay); attempts += 1; delay *= 2
                continue
            raise

# Aliasy — gdybyś gdzieś używał starych nazw:
def list(server: str):
    return get_list(server)

def set(server: str, items):
    return set_all(server, items)
