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
