"""Small helper to run a .sql file (or inline query) against kickstarter.db and print results."""
import sqlite3
import sys
from pathlib import Path

DB_PATH = Path(__file__).parent / "data" / "kickstarter.db"

def run(sql, params=()):
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cur = conn.execute(sql, params)
    rows = cur.fetchall()
    if rows:
        cols = rows[0].keys()
        widths = [max(len(str(c)), *(len(str(r[c])) for r in rows)) for c in cols]
        print("  ".join(c.ljust(w) for c, w in zip(cols, widths)))
        print("  ".join("-" * w for w in widths))
        for r in rows:
            print("  ".join(str(r[c]).ljust(w) for c, w in zip(cols, widths)))
    else:
        print("(no rows)")
    conn.close()

if __name__ == "__main__":
    sql = Path(sys.argv[1]).read_text() if sys.argv[1].endswith(".sql") else sys.argv[1]
    run(sql)
