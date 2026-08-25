# What Makes a Kickstarter Campaign Succeed?

A SQL analysis of Kickstarter campaigns to find out what actually separates
funded projects from failed ones — category, goal size, timing, and
geography.

## Start here (no setup beyond one free app)

`data/kickstarter.db` is already built and included in this repo. You do
not need Python, pip, or the command line to explore it:

1. Install [DB Browser for SQLite](https://sqlitebrowser.org/dl/) — free,
   Windows/Mac/Linux, a few minutes.
2. Open `data/kickstarter.db` with it (File → Open Database).
3. Click the **Execute SQL** tab.
4. Copy a query from [`queries.sql`](./queries.sql) into that tab, click
   the ▶ (run) button. Results appear in a grid below.

That's the entire workflow — no server, no account, no install beyond that
one app.

## The data

- **Source:** Kickstarter campaign scrape (`ks-projects-201801.csv`), a
  widely-used public dataset originally compiled from
  [webrobots.io's Kickstarter datasets](https://webrobots.io/kickstarter-datasets/).
- **What's in this repo:** an 80,001-row **stratified sample** of the full
  ~375,000-row cleaned dataset — sampled proportionally by `main_category`
  (fixed random seed, so it's reproducible) so every category keeps its
  real-world share of the data. This keeps the repo small enough to clone
  normally while every finding below still holds at the same proportions
  as the full dataset. Want the full ~375k rows instead? Set `SAMPLE = None`
  in `load_db.py` and re-run it against the full source CSV (link in
  "Rebuilding from scratch" below).
- **Cleaning:** dropped rows with placeholder `1970-01-01` launch dates and
  rows with a corrupted country code — both clearly bad scrapes, not real
  data (see `load_db.py`).
- **Loaded into:** SQLite (`data/kickstarter.db`), table `projects`.

Why SQLite instead of a "real" database server: it's a single file, anyone
cloning this repo can query it immediately with no setup — just DB Browser
for SQLite (above) or the `sqlite3` command line.

## Schema

| column | type | notes |
|---|---|---|
| id | INTEGER | Kickstarter project ID |
| name | TEXT | campaign title |
| category | TEXT | sub-category, e.g. "Narrative Film" |
| main_category | TEXT | top-level category, e.g. "Film & Video" |
| currency | TEXT | currency the goal was set in |
| deadline | TEXT | campaign end date |
| goal | REAL | funding goal, in original currency |
| launched | TEXT | campaign start datetime |
| pledged | REAL | amount pledged, in original currency |
| state | TEXT | successful / failed / canceled / live / suspended |
| backers | INTEGER | number of backers |
| country | TEXT | 2-letter country code |
| usd_pledged | REAL | pledged amount converted to USD (Kickstarter's estimate) |
| usd_pledged_real | REAL | pledged amount converted to USD (fixed exchange rate) |
| usd_goal_real | REAL | goal converted to USD (fixed exchange rate) |

## Questions this project answers

1. ✅ What's the overall success rate?
2. ✅ Does success rate vary by category?
3. ⏳ Does the size of the funding goal predict success?
4. ⏳ Which categories raise the most money *per successful campaign*?
5. ⏳ What are the top-funded campaigns within each category? (window functions)
6. ⏳ Has the success rate changed over time?
7. ⏳ Which categories outperform the platform-wide average? (subquery/CTE)

All queries live in [`queries.sql`](./queries.sql), in order, each with a
comment explaining the business question and the reasoning behind it.

## Findings so far

- **Overall success rate: 40.6%** (28,675 of 70,715 campaigns that reached
  a real outcome).
- **Category matters a lot.** Dance (64.6%) and Theater (64.0%) campaigns
  succeed at more than double the rate of Technology (23.6%) and
  Journalism (24.3%) campaigns. *(Working theory to test next: this tracks
  with typical funding goal size — performing arts campaigns tend to ask
  for less.)*

## Tools

SQL (SQLite dialect) · Python/pandas (data cleaning + sampling only, see `load_db.py`)

## Rebuilding from scratch (optional)

Only needed if you want to regenerate the database yourself, or swap in
the full ~375k-row dataset instead of the sample:

```bash
mkdir -p data
curl -o data/ks-projects-201801.csv \
  https://raw.githubusercontent.com/deeplearningunb/kickstarter-fail-or-success/master/dataset/ks-projects-201801.csv

pip install pandas
python load_db.py          # cleans + samples the CSV, builds data/kickstarter.db
```
