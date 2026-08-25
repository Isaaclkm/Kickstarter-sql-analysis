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
3. ✅ Does the size of the funding goal predict success?
4. ✅ Which categories raise the most money *per successful campaign*?
5. ✅ What are the top-funded campaigns within each category? (window functions)
6. ✅ Has the success rate changed over time?
7. ✅ Which categories outperform the platform-wide average? (subquery/CTE)

All queries live in [`queries.sql`](./queries.sql), in order, each with a
comment explaining the business question and the reasoning behind it.

## The story, in one paragraph

Kickstarter succeeds 40.6% of the time overall, but that single number
hides two different games. Dance, Theater, Comics, and Music are
easy-to-fund, small-payoff categories — high success rates (52–65%),
modest goals, modest payouts. Technology, Games, and Design are the
opposite — hard to fund (Technology succeeds only 23.6% of the time) but
pay off biggest when they land (Technology averages $81,901 per
successful campaign — the highest in the dataset). Smaller funding goals
correlate strongly with success generally (55.3% under $1,000 vs. 9.3% at
$100,000+), but goal size alone doesn't fully explain the category gap —
Theater succeeds 64% of the time despite a $55k average ask. Platform-wide,
success rates dropped sharply in 2014–2015 as campaign volume exploded,
then partially recovered by 2017. Practical read for a creator: the goal
that makes sense depends entirely on which category you're in and which
kind of "success" you're actually optimizing for.

## Findings, in the order they were found

- **Overall success rate: 40.6%** (28,675 of 70,715 campaigns that reached
  a real outcome).
- **Category matters a lot.** Dance (64.6%) and Theater (64.0%) campaigns
  succeed at more than double the rate of Technology (23.6%) and
  Journalism (24.3%) campaigns.
- **Smaller asks succeed far more often — a clean, near-monotonic
  relationship.** Success rate falls from 55.3% (goals under $1,000) to
  9.3% (goals of $100,000+), dropping at every bucket in between.
- **But goal size only partly explains the category gap.** Average goals:
  Dance $12.3k, Journalism $31.1k, Theater $55.3k, Technology $115.1k.
  Dance and Technology fit the "smaller ask, higher success" story —
  Theater doesn't: a $55k average goal but still a 64% success rate, well
  above Journalism's $31k/24%. Worth naming honestly rather than forcing
  a tidier story than the data supports — something beyond goal size is
  driving Theater's numbers (community size? backer loyalty per category?
  — a question for a follow-up cut of this data, not this project).
- **The category ranking flips completely once you ask about payout size
  instead of success rate.** Technology averages $81,901 per successful
  campaign, Games $68,035, Design $67,174 — the same categories that were
  hardest to get funded (Q2) pay off biggest when they land. Theater
  ($5,836) and Dance ($5,245) sit at the bottom here despite topping the
  success-rate ranking. Two genuinely different definitions of "does well
  on Kickstarter" were hiding behind one number — worth knowing which one
  a stakeholder actually means before reporting a single "success rate."
- **A handful of outliers can distort a category average.** The single
  top-funded campaign in the dataset — Pebble 2 (Design) — raised
  $12.78M on a $1M goal from 66,673 backers, dwarfing everything else.
  Averages (Q4) can get pulled upward by a small number of extreme wins;
  worth checking the top-N alongside the mean, not the mean alone.
- **Success rate dropped hard in 2014-2015, then partly recovered.**
  ~47-50% in Kickstarter's early years (2009-2013) fell to 32.5% by 2015,
  then climbed back to 43.0% by 2017. Reading: 2014-2015 is when campaign
  *volume* on the platform exploded — more creators competing for a
  backer pool that didn't grow as fast — and the platform/backer base
  appears to have caught up somewhat by 2016-2017.
- **8 of 15 categories beat the platform-wide average.** Dance (64.6%),
  Theater (64.0%), Comics (58.9%), Music (52.4%), Art (45.5%), Games
  (44.7%), Design (42.2%), and Film & Video (41.7%) all outperform the
  40.6% overall rate; Publishing, Photography, Fashion, Food, Crafts,
  Journalism, and Technology sit below it.

## Bug found and fixed: character encoding

While running Q5, three campaign names (in Games, Music, and Journalism)
displayed as `BLOB` in DB Browser's grid instead of as text. Root cause:
`load_db.py` originally read the source CSV with `encoding="latin1"` —
which never raises an error (that's exactly why it's a tempting default),
but it silently misreads UTF-8 punctuation like em dashes into
control-range byte sequences, which some viewers then flag as binary
data rather than render as garbled text. The real encoding was UTF-8.
One-line fix — `encoding="utf-8"` in `load_db.py` — and every name in the
dataset renders correctly (verified: re-ran every query above afterward,
zero numbers changed). Left the details here rather than quietly amending
history, because "the file decoded without an error" and "the file
decoded correctly" turned out to be two different things — worth knowing
before trusting a silent decode on the next messy CSV.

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
