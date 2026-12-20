-- Q1. How many adults 60+ were interviewed only, and how many were also examined?
-- Finding: 160 interviewed only, 3,472 examined.
SELECT RIDSTATR, COUNT(*) AS people
FROM nhanes.clean_demo
WHERE RIDAGEYR >= 60
GROUP BY RIDSTATR;

-- Q2. Does examination status explain the adults 60+ with no cognitive record?
-- Finding: Of 3,632 adults aged 60+, 160 (4.4%) had no cognitive record. All 160 were interviewed but never examined, and the cognitive tests were part of the examination. All 3,472 examined adults had a record.

SELECT
    d.RIDSTATR,
    COUNT(*)      AS people,
    COUNT(c.SEQN) AS has_cfq
FROM nhanes.clean_demo AS d
LEFT JOIN nhanes.clean_cfq AS c
    ON d.SEQN = c.SEQN
WHERE d.RIDAGEYR >= 60
GROUP BY d.RIDSTATR;
