-- Open question 1. Who is missing PAQ620, and did PAQ605 route them past it?
-- Finding: none were routed. All 4,664 people missing PAQ620 are also missing PAQ605. 4,609 are under 12 (not asked these questions) and 55 are aged 12 to 17. No adults are affected.

SELECT
    CASE
        WHEN d.RIDAGEYR < 12 THEN '1. Under 12'
        WHEN d.RIDAGEYR < 18 THEN '2. 12 to 17'
        WHEN d.RIDAGEYR < 60 THEN '3. 18 to 59'
        ELSE '4. 60 and over'
    END AS age_group,
    COUNT(*) AS people,
    COUNT(*) - COUNT(p.PAQ605) AS missing_605,
    COUNT(*) - COUNT(p.PAQ620) AS missing_620
FROM nhanes.clean_paq AS p
JOIN nhanes.clean_demo AS d
    ON p.SEQN = d.SEQN
GROUP BY age_group
ORDER BY age_group;

-- Open question 2. Who has a CERAD status of 1 or 2 but no first-trial score?
-- Finding: one person (SEQN 64194) is missing only the first trial, due to equipment failure. CFDCCS marks them as partly complete, and cerad_complete correctly marks them as 0.
SELECT SEQN, CFDCCS, CFDCRNC, CFDCST1, CFDCST2, CFDCST3, CFDCSR, cerad_complete
FROM nhanes.clean_cfq
WHERE CFDCCS IN (1, 2)
  AND CFDCST1 IS NULL;