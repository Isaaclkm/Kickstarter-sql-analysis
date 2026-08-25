-- =====================================================================
-- Kickstarter Campaign Analysis — SQL Portfolio Project
-- Database: data/kickstarter.db (SQLite)
-- Table:    projects (80,001-row stratified sample of the cleaned data —
--           see load_db.py for how the sample was drawn and why)
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. How many campaigns are in the dataset, and what's the overall
--     success rate?
--
-- We exclude 'live' (no outcome yet), 'canceled', and 'suspended' —
-- those aren't the creator running out the clock and losing, they're a
-- different outcome entirely, and mixing them in would understate the
-- real failure/success split.
-- ---------------------------------------------------------------------
SELECT
    COUNT(*) AS total_campaigns,
    SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) AS successful_campaigns,
    ROUND(100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS success_rate_pct
FROM projects
WHERE state IN ('successful', 'failed');

-- Result: 70,715 campaigns | 28,675 successful | 40.6% success rate


-- ---------------------------------------------------------------------
-- Q2. Does success rate vary by category?
--
-- Same logic as Q1, but grouped. ORDER BY on the calculated column
-- (works in SQLite/Postgres/MySQL — some engines require you to repeat
-- the expression or use the column position instead).
-- ---------------------------------------------------------------------
SELECT
    main_category,
    COUNT(*) AS total_campaigns,
    SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) AS successful_campaigns,
    ROUND(100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS success_rate_pct
FROM projects
WHERE state IN ('successful', 'failed')
GROUP BY main_category
ORDER BY success_rate_pct DESC;

-- Result: Dance (64.6%) and Theater (64.0%) top the list;
-- Technology (23.6%) and Journalism (24.3%) sit at the bottom —
-- a >2x gap in success rate by category alone.


-- ---------------------------------------------------------------------
-- Q3. Does the size of the funding goal predict success?
--
-- CASE WHEN buckets usd_goal_real into ranges (fixed USD, so currency
-- doesn't distort the comparison). The '1. ', '2. ' prefixes are a
-- trick: GROUP BY + ORDER BY on a text column sorts alphabetically, so
-- without the prefix "$10,000-$49,999" would sort before "$5,000-$9,999"
-- (because '1' < '5' as characters). Numbering forces the real order.
-- ---------------------------------------------------------------------
SELECT
    CASE
        WHEN usd_goal_real < 1000 THEN '1. Under $1,000'
        WHEN usd_goal_real < 5000 THEN '2. $1,000 - $4,999'
        WHEN usd_goal_real < 10000 THEN '3. $5,000 - $9,999'
        WHEN usd_goal_real < 50000 THEN '4. $10,000 - $49,999'
        WHEN usd_goal_real < 100000 THEN '5. $50,000 - $99,999'
        ELSE '6. $100,000+'
    END AS goal_bucket,
    COUNT(*) AS total_campaigns,
    SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) AS successful_campaigns,
    ROUND(100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS success_rate_pct
FROM projects
WHERE state IN ('successful', 'failed')
GROUP BY goal_bucket
ORDER BY goal_bucket;

-- Result: a clean, almost perfectly monotonic decline —
--   Under $1,000        55.3%
--   $1,000 - $4,999      48.7%
--   $5,000 - $9,999      40.5%
--   $10,000 - $49,999    32.9%
--   $50,000 - $99,999    18.1%
--   $100,000+             9.3%
-- Ask for less, get funded more often. No surprise on its own — but does
-- it explain the CATEGORY gap from Q2? Checked average goal by category:
-- Dance $12.3k, Journalism $31.1k, Theater $55.3k, Technology $115.1k.
-- Partial answer: Dance (low goal, high success) and Technology (high
-- goal, low success) fit the story. Theater breaks it — a $55k average
-- ask but still a 64% success rate, well above Journalism's $31k/24%.
-- So goal size explains PART of the category gap, not all of it — a
-- more complete answer needs another variable (backer count? community
-- size per category?). Worth stating honestly rather than forcing a
-- clean narrative the data doesn't fully support.


-- ---------------------------------------------------------------------
-- Q4. Which categories raise the most money PER SUCCESSFUL CAMPAIGN?
--
-- Different question from Q2 on purpose. Q2 asked "how often does this
-- category get funded at all" (a rate, denominator = every campaign).
-- This asks "when it works, how big is the payout" (an average, filtered
-- to state = 'successful' only — average pledged size only makes sense
-- once you already know it succeeded).
-- ---------------------------------------------------------------------
SELECT
    main_category,
    COUNT(*) AS successful_campaigns,
    ROUND(AVG(usd_pledged_real), 0) AS avg_pledged_usd,
    ROUND(SUM(usd_pledged_real), 0) AS total_pledged_usd
FROM projects
WHERE state = 'successful'
GROUP BY main_category
ORDER BY avg_pledged_usd DESC;

-- Result: the exact INVERSE of the Q2 success-rate ranking.
--   Technology   $81,901 avg   (was 2nd-LOWEST success rate: 23.6%)
--   Games        $68,035 avg
--   Design       $67,174 avg
--   ...
--   Theater       $5,836 avg   (was 2nd-HIGHEST success rate: 64.0%)
--   Dance         $5,245 avg   (was HIGHEST success rate: 64.6%)
--
-- The real story, combining Q2-Q4: Dance and Theater campaigns are easy
-- to fund but raise small amounts when they do. Technology and Games are
-- hard to fund but pay off big when they land. Two very different kinds
-- of "successful campaign" hiding behind one success_rate_pct number —
-- this is why a single metric rarely tells the whole story.


-- ---------------------------------------------------------------------
-- Q5. What's the single top-funded campaign within each category?
--
-- First use of a window function. ROW_NUMBER() OVER (PARTITION BY ...
-- ORDER BY ...) numbers rows 1, 2, 3... *within each group* without
-- collapsing the groups the way GROUP BY does — we keep every column
-- (name, backers, goal) instead of just an aggregate.
--
-- Can't filter a window function's result directly in WHERE (it's
-- computed after WHERE runs), so this wraps it in a CTE (the WITH
-- block) and filters the CTE's output instead. This pattern — window
-- function inside a CTE, filter outside — comes up constantly.
--
-- ---------------------------------------------------------------------
WITH ranked AS (
    SELECT
        main_category,
        name,
        usd_pledged_real,
        usd_goal_real,
        backers,
        ROW_NUMBER() OVER (PARTITION BY main_category ORDER BY usd_pledged_real DESC) AS rank_in_category
    FROM projects
    WHERE state = 'successful'
)
SELECT main_category, name, usd_pledged_real, usd_goal_real, backers
FROM ranked
WHERE rank_in_category = 1
ORDER BY usd_pledged_real DESC;

-- Result: recognizable outlier at #1 — "Pebble 2, Time 2 + All-New
-- Pebble Core" (Design category) raised $12,779,843 on a $1,000,000
-- goal from 66,673 backers. Nothing else in the dataset comes close;
-- a real example of why AVG() (Q4) and MAX()/top-N (Q5) tell different
-- stories — a handful of extreme outliers can pull a category average
-- up without being remotely typical of that category's campaigns.
--
-- Bug found and fixed while running this: three names in this result
-- (Games, Music, Journalism) rendered as "BLOB" in DB Browser's grid
-- instead of text. Root cause: load_db.py originally read the source
-- CSV with encoding="latin1" — which never raises an error, so it looks
-- like it worked, but it silently misreads UTF-8 punctuation (em/en
-- dashes) as control-range bytes, which some viewers then flag as
-- binary rather than display as garbled text. Fix: read the CSV as
-- encoding="utf-8" (the scrape's actual encoding) instead — see
-- load_db.py. An em dash silently turning into a control character is
-- exactly the kind of encoding bug that shows up on real scraped data.


-- ---------------------------------------------------------------------
-- Q6. Has the success rate changed over time?
--
-- strftime('%Y', launched) pulls just the year out of a datetime string
-- (works because load_db.py stored launched as clean ISO text — this is
-- exactly why that formatting step in the cleaning script mattered).
-- Same success-rate pattern as Q1/Q2, now grouped by year instead of
-- category.
-- ---------------------------------------------------------------------
SELECT
    strftime('%Y', launched) AS launch_year,
    COUNT(*) AS total_campaigns,
    SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) AS successful_campaigns,
    ROUND(100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS success_rate_pct
FROM projects
WHERE state IN ('successful', 'failed')
GROUP BY launch_year
ORDER BY launch_year;

-- Result: a real shape, not noise.
--   2009-2013   ~47-50% success rate (Kickstarter's early years)
--   2014         35.2%
--   2015         32.5%   <- low point
--   2016         38.2%
--   2017         43.0%   <- recovering
-- Reading: 2014-2015 is when Kickstarter's campaign VOLUME exploded
-- (more campaigns launched per year than 2009-2013 combined) — more
-- creators competing for a backer pool that didn't grow as fast, so the
-- average campaign's odds got worse. Success rate partly recovering by
-- 2016-2017 suggests the platform/backer base caught up somewhat.
-- (Note: 2017 is the last full year in this scrape — dated Jan 2018 —
-- so it's not a partial-year artifact.)


-- ---------------------------------------------------------------------
-- Q7. Which categories consistently outperform the platform-wide average?
--
-- HAVING filters on a GROUP BY result the way WHERE filters raw rows —
-- you need HAVING here because "success_rate_pct > overall average"
-- depends on an aggregate (can't be evaluated before grouping happens).
-- The overall average itself comes from a scalar subquery — a query
-- that returns a single number, used right inline as if it were a
-- literal value. SQLite recalculates it once; it's not repeated work.
-- ---------------------------------------------------------------------
SELECT
    main_category,
    COUNT(*) AS total_campaigns,
    ROUND(100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS success_rate_pct
FROM projects
WHERE state IN ('successful', 'failed')
GROUP BY main_category
HAVING success_rate_pct > (
    SELECT 100.0 * SUM(CASE WHEN state = 'successful' THEN 1 ELSE 0 END) / COUNT(*)
    FROM projects
    WHERE state IN ('successful', 'failed')
)
ORDER BY success_rate_pct DESC;

-- Result: 8 of 15 categories beat the 40.6% platform-wide average —
-- Dance (64.6%), Theater (64.0%), Comics (58.9%), Music (52.4%),
-- Art (45.5%), Games (44.7%), Design (42.2%), Film & Video (41.7%).
-- The other 7 (Publishing, Photography, Fashion, Food, Crafts,
-- Journalism, Technology) sit below the platform average.


-- =====================================================================
-- SUMMARY — the story across all 7 questions
-- =====================================================================
-- Kickstarter succeeds 40.6% of the time overall, but that single number
-- hides two very different games:
--   1. EASY-TO-FUND, SMALL-PAYOFF categories (Dance, Theater, Comics,
--      Music): high success rates (52-65%), small average asks, small
--      average payouts when they land.
--   2. HARD-TO-FUND, BIG-PAYOFF categories (Technology, Games, Design):
--      low success rates (down to 23.6% for Technology), large average
--      asks, but the biggest payouts in the entire dataset when they win
--      (Technology averages $81,901 per successful campaign).
-- Smaller funding goals correlate strongly with higher success (55.3%
-- under $1,000 vs. 9.3% at $100,000+) — but goal size alone doesn't
-- fully explain the category gap (Theater succeeds at 64% despite a
-- $55k average ask). Platform-wide, success rates dropped sharply in
-- 2014-2015 as campaign volume exploded, then partially recovered.
-- Practical takeaway for a creator: pick a goal near what your specific
-- category and community can realistically support, not a number that
-- sounds impressive — and know which kind of "success" you're actually
-- optimizing for before you launch.
