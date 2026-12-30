-- Step 19. The analytic sample, saved as a view so every question uses the same people

CREATE OR REPLACE VIEW nhanes.analytic_sample AS
SELECT
    c.SEQN,
    d.RIDAGEYR AS age,
    d.RIAGENDR AS sex,
    d.DMDEDUC2 AS education,
    c.CFDDS    AS digit_symbol,
    c.CFDAST   AS animal_fluency,
    c.CFDCSR   AS delayed_recall,
    p.PAQ650   AS vigorous_rec,
    p.PAQ665   AS moderate_rec,
    p.PAQ655 * p.PAD660 + p.PAQ670 * p.PAD675 AS rec_minutes_week
FROM nhanes.clean_cfq AS c
JOIN nhanes.clean_demo AS d ON c.SEQN = d.SEQN
JOIN nhanes.clean_paq  AS p ON c.SEQN = p.SEQN
WHERE c.cog_complete_all = 1
  AND p.pa_complete = 1;

  -- Check: should be 2,924 people, youngest 60
SELECT COUNT(*) AS people, MIN(age) AS youngest, MAX(rec_minutes_week) AS most_minutes
FROM nhanes.analytic_sample;

-- Q1. Do adults who do recreational exercise score higher on Digit Symbol?
-- Finding: exercisers score higher (50.2 vs 42.4) and are about 1 year younger (68.9 vs 69.9) than non-exercisers.This is an association, not proof that exercise improves cognition.
SELECT
    CASE
        WHEN rec_minutes_week > 0 THEN 'Some exercise'
        ELSE 'No exercise'
    END AS exercise_group,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol,
    ROUND(AVG(age), 1) AS avg_age
FROM nhanes.analytic_sample
GROUP BY exercise_group;

-- Q2. Does the exercise gap remain within age groups?
-- Finding: the gap stays at about 7 points in every age group (7.1, 7.3, 7.3), so age explains little of it.

SELECT
    CASE
        WHEN age < 70 THEN '60-69'
        WHEN age < 80 THEN '70-79'
        ELSE '80+'
    END AS age_group,
    CASE
        WHEN rec_minutes_week > 0 THEN 'Some exercise'
        ELSE 'No exercise'
    END AS exercise_group,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol
FROM nhanes.analytic_sample
GROUP BY age_group, exercise_group
ORDER BY age_group, exercise_group;

-- Q3. Does the exercise gap remain within education groups?
-- Finding: the gap shrinks from 7.8 to 3.2, 2.2 and 6.1 points within education groups,
-- so education explains part of it, but not all. 3 people with no education recorded are excluded.

SELECT
    CASE
        WHEN education <= 2 THEN '1. No high school diploma'
        WHEN education = 3 THEN '2. High school graduate'
        ELSE '3. Some college or more'
    END AS education_group,
    CASE
        WHEN rec_minutes_week > 0 THEN 'Some exercise'
        ELSE 'No exercise'
    END AS exercise_group,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol
FROM nhanes.analytic_sample
WHERE education IS NOT NULL
GROUP BY education_group, exercise_group
ORDER BY education_group, exercise_group;

-- Q4. Do more educated adults exercise more?
-- Finding: exercise rises with education (28.0%, 37.9%, 50.2%). Education is linked to both; exercise and scores, so it confounds the exercise gap seen in Q1.
SELECT
    CASE
        WHEN education <= 2 THEN '1. No high school diploma'
        WHEN education = 3 THEN '2. High school graduate'
        ELSE '3. Some college or more'
    END AS education_group,
    COUNT(*) AS people,
    ROUND(100 * AVG(rec_minutes_week > 0), 1) AS pct_exercise
FROM nhanes.analytic_sample
WHERE education IS NOT NULL
GROUP BY education_group
ORDER BY education_group;

-- Q5. How big is the exercise gap in each education group?
-- Finding: within education groups, exercisers score 3.2, 2.1 and 6.1 points higher.

WITH labelled AS (
    SELECT
        digit_symbol,
        rec_minutes_week,
        CASE
            WHEN education <= 2 THEN '1. No high school diploma'
            WHEN education = 3 THEN '2. High school graduate'
            ELSE '3. Some college or more'
        END AS education_group
    FROM nhanes.analytic_sample
    WHERE education IS NOT NULL
)
SELECT
    education_group,
    ROUND(AVG(CASE WHEN rec_minutes_week > 0 THEN digit_symbol END), 1) AS avg_exercise,
    ROUND(AVG(CASE WHEN rec_minutes_week = 0 THEN digit_symbol END), 1) AS avg_no_exercise,
    ROUND(
        AVG(CASE WHEN rec_minutes_week > 0 THEN digit_symbol END)
      - AVG(CASE WHEN rec_minutes_week = 0 THEN digit_symbol END), 1) AS gap
FROM labelled
GROUP BY education_group
ORDER BY education_group;

-- Q6. How big is the exercise gap after allowing for education?
-- Finding: compared with people of similar education, exercisers score 4.4 points higher (+2.6 vs -1.8), down from 7.8. Education explains part of the gap. This is still an association.

WITH labelled AS (
    SELECT
        digit_symbol,
        rec_minutes_week,
        CASE
            WHEN education <= 2 THEN '1. No high school diploma'
            WHEN education = 3 THEN '2. High school graduate'
            ELSE '3. Some college or more'
        END AS education_group
    FROM nhanes.analytic_sample
    WHERE education IS NOT NULL
),
compared AS (
    SELECT
        rec_minutes_week,
        digit_symbol - AVG(digit_symbol) OVER (PARTITION BY education_group) AS diff_from_group
    FROM labelled
)
SELECT
    CASE WHEN rec_minutes_week > 0 THEN 'Some exercise' ELSE 'No exercise' END AS exercise_group,
    COUNT(*) AS people,
    ROUND(AVG(diff_from_group), 1) AS avg_diff
FROM compared
GROUP BY exercise_group;

-- Question 7: does more exercise go with higher scores?
-- Finding: scores rise with exercise (42.4, 48.9, 51.0), but most of the rise is between none and some (6.5 points difference). Not adjusted for education, and poor health could explain part of the "None" group's low scores.

SELECT
    CASE
        WHEN rec_minutes_week = 0 THEN '1.None'
        WHEN rec_minutes_week < 150 THEN '2. Under 150 min'
                ELSE '3. 150 Min or more'
    END AS exercise_band,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol,
    ROUND(AVG(age), 1) AS avg_age
FROM nhanes.analytic_sample
GROUP BY exercise_band
ORDER BY exercise_band;

-- Q8. Does the exercise pattern hold for all three cognitive tests?
-- Finding: exercisers score higher than non-exercisers on all three tests. Most of the difference is between none and some; delayed recall does not rise further (6.2 in both exercise bands).
-- Not adjusted for education or health.
SELECT
    CASE
        WHEN rec_minutes_week = 0 THEN '1.None'
        WHEN rec_minutes_week < 150 THEN '2. Under 150 min'
                ELSE '3. 150 Min or more'
    END AS exercise_band,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol,
    ROUND(AVG(animal_fluency), 1) AS avg_animal_fluency,
    ROUND(AVG(delayed_recall), 1) AS avg_delayed_recall
FROM nhanes.analytic_sample
GROUP BY exercise_band
ORDER BY exercise_band;

-- Q9. Do women and men differ on the three cognitive tests?
-- Finding: women score higher on digit symbol (47.9 vs 43.3) and delayed recall (6.3 vs 5.5).
-- Animal fluency is almost equal (16.4 vs 16.7). Not adjusted for age or education.
SELECT
    CASE
        WHEN sex = 1 THEN '1. Male'
		ELSE '2. Female'
    END AS sex_group,
    COUNT(*) AS people,
    ROUND(AVG(digit_symbol), 1) AS avg_digit_symbol,
    ROUND(AVG(animal_fluency), 1) AS avg_animal_fluency,
    ROUND(AVG(delayed_recall), 1) AS avg_delayed_recall
FROM nhanes.analytic_sample
GROUP BY sex_group
ORDER BY sex_group;

-- Q10. How much do average scores drop between age groups on all three tests?
-- Finding: average scores are lower in each older age group on all three tests. From 60-69 to 70-79: digit symbol -6.1, animal fluency -1.4, delayed recall -0.7. From 70-79 to 80+:   digit symbol -5.5, animal fluency -1.7, delayed recall -1.1.
-- The tests use different scales, so the sizes cannot be compared across tests.
-- These are different people, not the same people ageing. Missing non-completers were older and less educated, so the true differences are probably larger.

WITH by_age AS (
    SELECT
        CASE
            WHEN age < 70 THEN '60-69'
            WHEN age < 80 THEN '70-79'
            ELSE '80+'
        END AS age_group,
        COUNT(*) AS people,
        AVG(digit_symbol)   AS avg_ds,
        AVG(animal_fluency) AS avg_af,
        AVG(delayed_recall) AS avg_dr
    FROM nhanes.analytic_sample
    GROUP BY age_group
)
SELECT
    age_group,
    people,
    ROUND(avg_ds - LAG(avg_ds) OVER w, 1) AS change_digit_symbol,
    ROUND(avg_af - LAG(avg_af) OVER w, 1) AS change_animal_fluency,
    ROUND(avg_dr - LAG(avg_dr) OVER w, 1) AS change_delayed_recall
FROM by_age
WINDOW w AS (ORDER BY age_group)
ORDER BY age_group;