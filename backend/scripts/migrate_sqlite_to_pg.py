import re
import sqlite3
import sys
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.db_postgres import get_pg_pool, init_postgres_schemas

init_sql_path = BACKEND_DIR / "app" / "pg_init_schemas.sql"
sqlite_path = BACKEND_DIR / "app" / "mindcheck.db"

if not sqlite_path.exists():
    raise FileNotFoundError(f"Khong tim thay {sqlite_path}")

init_postgres_schemas()
sql_text = init_sql_path.read_text(encoding="utf-8")
ordered_tables = re.findall(r"^-- Table:\s*([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)", sql_text, flags=re.MULTILINE)

sconn = sqlite3.connect(str(sqlite_path))
scur = sconn.cursor()

pool = get_pg_pool()
total_rows = 0
with pool.connection() as pconn:
    with pconn.cursor() as pcur:
        fq_list = [f"{sc}.{tb}" for sc, tb in ordered_tables]
        if fq_list:
            pcur.execute("TRUNCATE TABLE " + ", ".join(fq_list) + " RESTART IDENTITY CASCADE")
        for sc, tb in ordered_tables:
            exists = scur.execute(
                "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (tb,)
            ).fetchone()
            if not exists:
                continue
            rows = scur.execute(f'SELECT * FROM "{tb}"').fetchall()
            if not rows:
                continue
            cols = [d[0] for d in scur.description]
            col_sql = ", ".join(f'"{c}"' for c in cols)
            ph_sql = ", ".join(["%s"] * len(cols))
            pcur.executemany(
                f'INSERT INTO {sc}."{tb}" ({col_sql}) VALUES ({ph_sql}) ON CONFLICT DO NOTHING',
                rows,
            )
            total_rows += len(rows)
    pconn.commit()

sconn.close()
print(f"[OK] Da chuyen {total_rows} ban ghi cua {len(ordered_tables)} bang tu SQLite sang PostgreSQL 16.")