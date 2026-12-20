-- Step 16a. How many tests did each of the 538 non-completers finish?
-- Finding: 292 did none, 47 did one and 199 did two.

SELECT
    cerad_complete + af_complete + dsst_complete AS tests_done,
    COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE cog_complete_all = 0
GROUP BY tests_done
ORDER BY tests_done;

-- Step 16b. Why did 292 people finish no tests?
-- Finding: 202 no test done, 49 needed a proxy, 25 other language, 16 started but finished none.

SELECT CFASTAT, COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE cerad_complete + af_complete + dsst_complete = 0
GROUP BY CFASTAT
ORDER BY people DESC;

-- Step 16b. Why is digit symbol missing for 182 people who started testing?
-- Finding: 113 failed the practice round, so their scores would probably have been low.
-- The other 69 did not do the practice (refused, physical limitation, communication problem, other).

SELECT CFDDPP, CFDDRNC, COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE dsst_complete = 0
  AND CFASTAT <= 3
GROUP BY CFDDPP, CFDDRNC
ORDER BY people DESC;

-- Step 16b. Why is animal fluency missing for 86 people who started testing?
-- Finding: equipment failure was the main reason (39). 18 failed the practice round,
-- 13 did not consent to audio recording, 10 refused, and 6 had a communication or physical problem.

SELECT CFDAPP, CFDARNC, COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE af_complete = 0
	AND CFASTAT <= 3
GROUP BY CFDAPP, CFDARNC
ORDER BY people DESC;

-- Step 16b. Why is CERAD incomplete for 73 people who started testing?
-- Finding: 25 equipment failure, 15 quit or gave up, 13 did not consent to audio recording,
-- 10 refused, 6 communication problem, 4 physical limitation.

SELECT CFDCRNC, COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE cerad_complete = 0 
	AND CFASTAT <= 3
GROUP BY CFDCRNC
ORDER BY people DESC;

-- Step 16c. How much of the missing data is a bias risk?
-- Finding: 253 (47%) possibly related to cognition, 202 (38%) reason not recorded,
-- 83 (15%) probably unrelated. The missing data cannot be assumed to be random.

SELECT
    CASE
        WHEN CFASTAT = 4                       -- needed a proxy
          OR CFDAPP = 2 OR CFDDPP = 2          -- failed a practice round
          OR CFDCRNC IN (2, 3, 4, 5)           -- CERAD: communication, physical, quit, refused
          OR CFDARNC IN (2, 3, 5)              -- animal fluency: same, without quit
          OR CFDDRNC IN (2, 3, 5)              -- digit symbol: same, without quit
            THEN 'Possibly related to cognition'
        WHEN CFASTAT = 6 THEN 'Reason not recorded'
        ELSE 'Probably unrelated'
    END AS bias_risk,
    COUNT(*) AS people
FROM nhanes.clean_cfq
WHERE cog_complete_all = 0
GROUP BY bias_risk
ORDER BY people DESC;