-- Step 18. Among people who finished all three tests, who has activity data?
-- Finding: all 2,934 completers have a row in the activity file, and very few answers are missing:
-- 7 (0.2%) lack moderate work minutes and 18 (0.6%) lack sitting minutes.

SELECT
    COUNT(*) AS people,
    COUNT(p.SEQN) AS has_paq_row,
    COUNT(p.PAD630) AS has_moderate_work_minutes,
    COUNT(p.PAD680) AS has_sitting_minutes
FROM nhanes.clean_cfq AS c
LEFT JOIN nhanes.clean_paq AS p
    ON c.SEQN = p.SEQN
WHERE c.cog_complete_all = 1;

-- Step 18. Final sample: all three tests and all ten activity columns
-- Rule: activity data = all ten days and minutes columns filled in.
-- Sitting time (PAD680) is a separate behaviour, so it is not required.
-- Finding: Using the full definition (all ten day and minute columns present), 2,924 of 2,934 (99.7%) have physical activity data. Only 10 people are lost at this step.

SELECT COUNT(*) AS analytic_sample
FROM nhanes.clean_cfq AS c
JOIN nhanes.clean_paq AS p
    ON c.SEQN = p.SEQN
WHERE c.cog_complete_all = 1
  AND p.PAQ610 IS NOT NULL AND p.PAD615 IS NOT NULL   -- vigorous work
  AND p.PAQ625 IS NOT NULL AND p.PAD630 IS NOT NULL   -- moderate work
  AND p.PAQ640 IS NOT NULL AND p.PAD645 IS NOT NULL   -- walking or cycling
  AND p.PAQ655 IS NOT NULL AND p.PAD660 IS NOT NULL     -- vigorous recreation
  AND p.PAQ670 IS NOT NULL AND p.PAD675 IS NOT NULL;    -- moderate recreation