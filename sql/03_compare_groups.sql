-- Step 17. Are completers and non-completers the same age?
-- Finding: non-completers are older on average (72.5 vs 69.5 years).
-- Ages 80+ are recorded as 80, so the true gap is probably larger.

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(AVG(d.RIDAGEYR), 1) AS avg_age
FROM nhanes.clean_cfq AS c
JOIN nhanes.clean_demo AS d
    ON c.SEQN = d.SEQN
GROUP BY c.cog_complete_all;

-- Step 17. How old are the 160 who were not examined?
-- Finding: the 160 non-examined participants are older on average (72.4 years); almost the same average as non-completers (72.5 years).

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(AVG(d.RIDAGEYR), 1) AS avg_age
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY c.cog_complete_all;

-- Step 17. Does the share of women differ between the groups?
-- Finding: Not much, the biggest gap is only 3.1 percentage points; with non-examined participants more likely to be women (54.4% vs 51.3%).

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(100 * AVG(d.RIAGENDR = 2), 1) AS pct_female
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY cog_complete_all;

-- Step 17. Does education differ between the groups?
-- Finding: Non-completers are twice as likely as completers to lack a high school diploma, and non-examined participants also more likely than completers to lack a high school diploma (non-completers: 50.9% vs never-examined: 35.2% vs completers: 25.5%).

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(100 * AVG(d.DMDEDUC2 <= 2), 1) AS pct_no_high_school
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY c.cog_complete_all;

-- Step 17. Does race/ethnicity differ between the groups?
-- Finding: Non-completers are more likely to be non-Hispanic Asian (16.7% vs 8.2%) and less likely to be non-Hispanic White (33.3% vs 47.8%). The Hispanic gap was small (21.9% vs 18.8%). Never-examined participants fall between the two groups: compared with completers,they are less likely to be White (42.5% vs 47.8%) and more likely to be Asian (11.9% vs 8.2%). 

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(100 * AVG(d.RIDRETH3 IN (1, 2)), 1) AS pct_hispanic,
    ROUND(100 * AVG(d.RIDRETH3 = 3), 1) AS pct_white,
    ROUND(100 * AVG(d.RIDRETH3 = 4), 1) AS pct_black,
    ROUND(100 * AVG(d.RIDRETH3 = 6), 1) AS pct_asian
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY c.cog_complete_all;


-- Step 17. Does language differ between the groups?
-- Finding: Non-completers are more likely to speak Spanish (15.2% vs 9.8%) and to need an interpreter (16.0% vs 3.3%) than completers. Never-examined participants fall between the two groups: compared with completers, they are more likely to speak Spanish (15.0% vs 9.8%) and to need an interpreter (8.8% vs 3.3%).

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    ROUND(100 * AVG(d.SIALANG = 2), 1) AS pct_spanish,
    ROUND(100 * AVG(d.SIAINTRP = 1), 1) AS pct_interpreter
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY c.cog_complete_all;

-- Step 17. Does income differ between the groups?
-- Finding: Non-completers are more likely to have missing income data (13.4% vs 8.5%) and lower average income-to-poverty ratios (1.9 vs 2.6) than completers. For never-examined participants, compared with completers, they are more likely to have missing income data (15% vs 8.5%) and lower average income-to-poverty ratios (2.1 vs 2.6).

SELECT
    c.cog_complete_all,
    COUNT(*) AS people,
    COUNT(*) - COUNT(d.INDFMPIR) AS income_missing,
    ROUND(AVG(d.INDFMPIR), 2) AS avg_income_ratio
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY c.cog_complete_all;

-- Step 17 conclusion: completers are younger, more educated, have higher incomes, are more likely to be non-Hispanic White and are less likely to need an interpreter than non-completers. The never-examined differ from completers in the same directions. Sex barely differs. A completers-only analysis would therefore probably overestimate average cognitive scores in adults 60+. This is a judgment: the missing scores cannot be seen.