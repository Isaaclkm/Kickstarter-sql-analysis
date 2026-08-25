"""
Build the project's SQLite database.

This script does two things:
1. Cleans the raw Kickstarter scrape (bad placeholder dates, a corrupted
   country code — see comments below).
2. Takes a stratified random sample (proportional by main_category, fixed
   seed for reproducibility) so the shipped database stays a manageable
   size. The full cleaned dataset is ~375,000 rows / ~55MB; the sample
   below keeps every category's relative share intact so category-level
   findings (Q2 onward) hold at the same proportions as the full data.

Want the full dataset instead of the sample? Set SAMPLE = None below and
re-run — every query in queries.sql works unchanged either way.
"""
import pandas as pd
import sqlite3
from pathlib import Path

DATA_DIR = Path(__file__).parent / "data"
CSV_PATH = DATA_DIR / "ks-projects-201801.csv"
DB_PATH = DATA_DIR / "kickstarter.db"

SAMPLE = 80_000   # rows to keep, stratified by main_category. None = keep all.
SEED = 42

df = pd.read_csv(CSV_PATH, encoding="utf-8")

df = df.rename(columns={
    "ID": "id",
    "usd pledged": "usd_pledged",
})

print("Raw row count:", len(df))

# Known data-quality issues in this dataset:
# 1. A handful of rows have launched == 1970-01-01 (bad scrape / placeholder).
# 2. A few rows have country == 'N,0"' due to a currency/locale scrape bug.
before = len(df)
df = df[df["launched"] != "1970-01-01 01:00:00"]
df = df[df["country"] != 'N,0"']
print(f"Dropped {before - len(df)} known-bad rows (placeholder dates / bad country code)")

if SAMPLE is not None and len(df) > SAMPLE:
    frac = SAMPLE / len(df)
    frames = [g.sample(frac=frac, random_state=SEED) for _, g in df.groupby("main_category")]
    df = pd.concat(frames, ignore_index=True)
    print(f"Sampled down to {len(df)} rows (stratified by main_category, seed={SEED})")

# Parse dates properly so SQLite stores them as clean ISO text (sortable, comparable)
df["deadline"] = pd.to_datetime(df["deadline"], errors="coerce").dt.strftime("%Y-%m-%d")
df["launched"] = pd.to_datetime(df["launched"], errors="coerce").dt.strftime("%Y-%m-%d %H:%M:%S")

conn = sqlite3.connect(DB_PATH)
df.to_sql("projects", conn, if_exists="replace", index=False)

conn.execute("CREATE INDEX idx_main_category ON projects(main_category)")
conn.execute("CREATE INDEX idx_state ON projects(state)")
conn.execute("CREATE INDEX idx_launched ON projects(launched)")
conn.commit()

row_count = conn.execute("SELECT COUNT(*) FROM projects").fetchone()[0]
print(f"Loaded {row_count} rows into {DB_PATH}")

print("\nstate value counts:")
for row in conn.execute("SELECT state, COUNT(*) FROM projects GROUP BY state ORDER BY 2 DESC"):
    print(" ", row)

conn.close()
