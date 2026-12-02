"""
MindCheck Campus — PostgreSQL 16 Pure SQL Adapter (psycopg3 + ConnectionPool)
Tách biệt 2 Schema: identity_vault & anon_clinical, tương thích hoàn toàn truy vấn SQL hiện có.
"""

from contextlib import contextmanager
import json
import os
from pathlib import Path
import re
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple

try:
    import psycopg
    from psycopg_pool import ConnectionPool
    PG_AVAILABLE = True
    PG_INTEGRITY_ERROR = psycopg.IntegrityError
except ImportError:
    psycopg = None  # type: ignore
    ConnectionPool = None  # type: ignore
    PG_AVAILABLE = False

    class _DummyPgIntegrityError(Exception):
        pass

    PG_INTEGRITY_ERROR = _DummyPgIntegrityError  # type: ignore

_META_PATH = Path(__file__).resolve().parent / "pg_table_meta.json"
_INIT_SQL_PATH = Path(__file__).resolve().parent / "pg_init_schemas.sql"
_TABLE_META: Dict[str, Dict[str, Any]] = (
    json.loads(_META_PATH.read_text(encoding="utf-8")) if _META_PATH.exists() else {}
)
_POOL: Optional[Any] = None
_INSERT_OR_REPLACE_RE = re.compile(
    r"(?is)^\s*INSERT\s+OR\s+REPLACE\s+INTO\s+([a-zA-Z0-9_.]+)\s*\(([^)]+)\)\s*(VALUES[\s\S]+?);?\s*$"
)


def is_postgres_enabled() -> bool:
    dsn = (os.getenv("DATABASE_URL", "") or "").strip().lower()
    return dsn.startswith("postgresql://") or dsn.startswith("postgres://")


class CompatRow(dict):
    """Hỗ trợ đồng thời truy cập theo tên cột row['col'], vị trí row[0] và dict(row)."""

    def __init__(self, columns: Sequence[str], values: Sequence[Any]):
        super().__init__(zip(columns, values))
        self._values = tuple(values)

    def __getitem__(self, key: Any) -> Any:
        if isinstance(key, (int, slice)):
            return self._values[key]
        return super().__getitem__(key)


def _compat_row_factory(cursor: Any):
    if cursor.description is None:
        return lambda values: values
    columns = [col.name for col in cursor.description]

    def make_row(values: Sequence[Any]) -> CompatRow:
        return CompatRow(columns, values)

    return make_row


def _convert_placeholders(sql: str, has_params: bool) -> str:
    """Đổi ? ngoài chuỗi sang %s và escape % trong chuỗi khi có params."""
    out: List[str] = []
    in_single = False
    i = 0
    n = len(sql)
    while i < n:
        ch = sql[i]
        if ch == "'":
            out.append(ch)
            if in_single and i + 1 < n and sql[i + 1] == "'":
                out.append("'")
                i += 2
                continue
            in_single = not in_single
            i += 1
            continue
        if not in_single and ch == "?":
            out.append("%s")
            i += 1
            continue
        if has_params and ch == "%":
            out.append("%%")
            i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def translate_sql_for_postgres(sql: str, has_params: bool = False) -> Optional[str]:
    stripped = sql.strip()
    if not stripped:
        return None
    if stripped.upper().startswith("PRAGMA "):
        return None

    text = re.sub(r"(?i)datetime\(\s*'now'\s*\)", "CURRENT_TIMESTAMP::text", stripped)

    # INSERT OR IGNORE INTO -> ON CONFLICT DO NOTHING
    if re.match(r"(?is)^INSERT\s+OR\s+IGNORE\s+INTO\b", text):
        text = re.sub(r"(?is)^INSERT\s+OR\s+IGNORE\s+INTO\b", "INSERT INTO", text, count=1)
        text = text.rstrip(";") + " ON CONFLICT DO NOTHING"
    else:
        m = _INSERT_OR_REPLACE_RE.match(text)
        if m:
            raw_tbl, cols_raw, values_part = m.group(1), m.group(2), m.group(3)
            short_tbl = raw_tbl.split(".")[-1].strip('"')
            cols = [c.strip().strip('"') for c in cols_raw.split(",")]
            pk_cols = _TABLE_META.get(short_tbl, {}).get("pk") or ([cols[0]] if cols else [])
            non_pk = [c for c in cols if c not in pk_cols]
            if pk_cols and non_pk:
                set_clause = ", ".join(f"{c} = EXCLUDED.{c}" for c in non_pk)
                conflict = f" ON CONFLICT ({', '.join(pk_cols)}) DO UPDATE SET {set_clause}"
            elif pk_cols:
                conflict = f" ON CONFLICT ({', '.join(pk_cols)}) DO NOTHING"
            else:
                conflict = ""
            text = f"INSERT INTO {raw_tbl} ({cols_raw}) {values_part.rstrip(';')}{conflict}"

    return _convert_placeholders(text, has_params=has_params)


class _NoOpCursor:
    rowcount = 0
    lastrowid = None

    def fetchone(self):
        return None

    def fetchall(self):
        return []

    def fetchmany(self, size: int = 1):
        return []

    def close(self):
        pass


class PgCompatCursor:
    def __init__(self, raw_cursor: Any):
        self._cur = raw_cursor

    def execute(self, sql: str, params: Optional[Any] = None):
        has_params = params is not None and (not isinstance(params, (list, tuple, dict)) or len(params) > 0)
        pg_sql = translate_sql_for_postgres(sql, has_params=has_params)
        if pg_sql is None:
            return _NoOpCursor()
        if has_params:
            self._cur.execute(pg_sql, params)
        else:
            self._cur.execute(pg_sql)
        return self

    def executemany(self, sql: str, seq_of_params: Iterable[Any]):
        pg_sql = translate_sql_for_postgres(sql, has_params=True)
        if pg_sql is None:
            return _NoOpCursor()
        self._cur.executemany(pg_sql, seq_of_params)
        return self

    def fetchone(self):
        return self._cur.fetchone()

    def fetchall(self):
        return self._cur.fetchall()

    def fetchmany(self, size: int = 1):
        return self._cur.fetchmany(size)

    @property
    def rowcount(self) -> int:
        return self._cur.rowcount

    @property
    def description(self):
        return self._cur.description

    def close(self):
        self._cur.close()


class PgCompatConnection:
    def __init__(self, raw_conn: Any):
        self._conn = raw_conn

    def cursor(self) -> PgCompatCursor:
        return PgCompatCursor(self._conn.cursor())

    def execute(self, sql: str, params: Optional[Any] = None):
        cur = self.cursor()
        return cur.execute(sql, params)

    def executemany(self, sql: str, seq_of_params: Iterable[Any]):
        cur = self.cursor()
        return cur.executemany(sql, seq_of_params)

    def commit(self):
        self._conn.commit()

    def rollback(self):
        self._conn.rollback()

    def close(self):
        pass


def get_pg_pool():
    global _POOL
    if not PG_AVAILABLE:
        raise RuntimeError(
            "Thiếu thư viện psycopg3. Cài đặt bằng: pip install 'psycopg[binary]' psycopg-pool"
        )
    if _POOL is None:
        dsn = os.getenv("DATABASE_URL", "").strip()
        dsn_lower = dsn.lower()
        is_serverless = "neon.tech" in dsn_lower or "supabase.com" in dsn_lower
        is_pooler = "-pooler." in dsn_lower or ":6543" in dsn_lower
        min_size = int(os.getenv("PG_POOL_MIN_SIZE", "0" if is_serverless else "2"))
        max_size = int(os.getenv("PG_POOL_MAX_SIZE", "10" if is_serverless else "15"))
        max_idle = float(os.getenv("PG_POOL_MAX_IDLE", "240"))
        conn_kwargs: Dict[str, Any] = {
            "row_factory": _compat_row_factory,
        }
        if not is_pooler:
            conn_kwargs["options"] = "-c search_path=identity_vault,anon_clinical,public"
        _POOL = ConnectionPool(
            conninfo=dsn,
            min_size=min_size,
            max_size=max_size,
            max_idle=max_idle,
            check=ConnectionPool.check_connection,
            kwargs=conn_kwargs,
            open=True,
        )
    return _POOL


@contextmanager
def get_pg_db():
    pool = get_pg_pool()
    dsn_lower = (os.getenv("DATABASE_URL", "") or "").lower()
    needs_local_search_path = "-pooler." in dsn_lower or ":6543" in dsn_lower
    with pool.connection() as raw_conn:
        compat = PgCompatConnection(raw_conn)
        try:
            if needs_local_search_path:
                raw_conn.execute("SET LOCAL search_path TO identity_vault, anon_clinical, public")
            yield compat
            raw_conn.commit()
        except Exception:
            raw_conn.rollback()
            raise


def init_postgres_schemas():
    if not _INIT_SQL_PATH.exists():
        raise FileNotFoundError(f"Không tìm thấy tệp khởi tạo schema: {_INIT_SQL_PATH}")
    sql_script = _INIT_SQL_PATH.read_text(encoding="utf-8")
    pool = get_pg_pool()
    with pool.connection() as raw_conn:
        with raw_conn.cursor() as cur:
            cur.execute(sql_script)
        raw_conn.commit()


def get_all_schema_qualified_tables() -> List[str]:
    return [f"{meta['schema']}.{tbl}" for tbl, meta in _TABLE_META.items()]