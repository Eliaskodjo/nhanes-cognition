# NHANES 2011–2014: Cognition and Physical Activity in Adults 60+

> > **Status: complete.** The **Working notes** section at the end records the decisions made along the way.

**Question:** Do adults aged 60 and over who exercise score higher on cognitive tests, and who is missing from the data? 

**Answer:**Among 2,924 adults aged 60 and over, those who did any recreational exercise scored 7.8 points higher on a thinking-speed test (Digit Symbol) than those who did none. After allowing
for education, the gap fell to 4.4 points. This is an association, not proof that exercise improves thinking. About one in five adults aged 60+ had to be left out, mostly because they did not complete the cognitive tests. They were older and less educated, so average scores in this sample are probably too high.

## Data

- **Source:** US National Health and Nutrition Examination Survey (NHANES), National Center for Health Statistics (NCHS). Public-use files.
- **Cycles:** 2011–2012 (file suffix `_G`) and 2013–2014 (file suffix `_H`). These are the only cycles with public cognitive-test data for adults 60+. The 2019–2020 cognitive data were not publicly released.
- **Files** (download URL pattern: `https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/{start year}/DataFiles/{TOPIC}_{suffix}.xpt`):

| File | Content | Rows | Columns | Target |
|---|---|---|---|---|
| DEMO_G | Demographics | 9,756 | 48 | All ages (0–150) |
| DEMO_H | Demographics | 10,175 | 47 | All ages (0–150) |
| CFQ_G | Cognitive functioning | 1,687 | 19 | 60+ |
| CFQ_H | Cognitive functioning | 1,785 | 19 | 60+ |
| PAQ_G | Physical activity questionnaire | 9,107 | 21 | 12+ |
| PAQ_H | Physical activity questionnaire | 9,484 | 96 | 12+ |

Column counts are before the added `cycle` column. Stacked across cycles: DEMO 19,931 · CFQ 3,472 · PAQ 18,591 rows.

## Approach

Pipeline (Python in `scripts/`, SQL in `sql/`, audit note in `reports/`):

1. **Get the data.** `01_download.py` downloads the six `.xpt` files into `data/raw/` and skips any file already present, so it is safe to rerun.
2. **Load.** `02_load.py` reads each file, restores true zeros misread by pandas (see *Load-stage fix*), adds a `cycle` column, stacks the two cycles per topic, checks that SEQN is unique, and writes `raw_demo`, `raw_cfq` and `raw_paq` to MySQL with a primary key on SEQN.
3. **Clean.** `03_clean.py` converts refused / don't-know codes to NULL, fixes skip patterns, creates completeness flags, writes clean tables. Cleaning never drops rows.
4. **Audit.** Build the sample flow from all participants to the analytic sample, with counts at each step; break down missing cognitive scores by reason; compare completers and non-completers.
5. **Answer questions.** `06_questions.sql` answers ten questions, using a view of the 2,924 adults, CTEs and window functions.

6. **Document.** Audit note and this README.

**Database design:** two layers. `raw_*` tables hold the data exactly as downloaded, and `clean_*` tables are produced only by code. Raw data is never edited, so any cleaning decision can be corrected and rerun.

## Findings
- **Exercisers scored higher on all three tests.** On Digit Symbol, they averaged 50.2 points, compared with 42.4 for those who did no recreational exercise.
- **Age explains little of the gap.** It stayed at about 7 points within each age group.
- **Education explains part of it.** After comparing people with similar education, the gap fell from 7.8 to 4.4 points; exercise also rose with education, from 28.0% of those without a high school diploma to 50.2% of those with at least some college.
- **Most of the difference is between none and some exercise.** Average Digit Symbol scores were 42.4 for no exercise, 48.9 for under 150 minutes a week and 51.0 for 150 minutes or more (not adjusted for education).
- **The missing people are not a random group.** Among examined adults, 50.9% of those who did not complete all three tests had no high school diploma, compared with 25.5% of those who did, and they were 3 years older on average (72.5 vs 69.5).

These numbers are unweighted, so they describe this sample, not the US population. For details,
see the [audit note](reports/audit_note.md) and the [SQL queries](sql/06_questions.sql).

## How to reproduce
Requires a local MySQL server. Log in as an administrator and run this once, choosing your own password:

```sql
CREATE DATABASE nhanes;
CREATE USER 'nhanes_user'@'localhost' IDENTIFIED BY '<choose a password>';
GRANT ALL PRIVILEGES ON nhanes.* TO 'nhanes_user'@'localhost';
```
The scripts log in as `nhanes_user`, which can only access the `nhanes` database. Then, in PowerShell:
```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python scripts/01_download.py
$env:MYSQL_PASSWORD = "<your nhanes_user password>"   # once per terminal session; never commit it
python scripts/02_load.py
python scripts/03_clean.py
```
Then run the files in `sql/` in order, in MySQL Workbench. `06_questions.sql` starts by creating
the `analytic_sample` view that its queries use.
---

## Working notes

### Grain

- Every table has **one row per participant**. SEQN is unique within each file and across both cycles (checked in `02_load.py`), so joins on SEQN will not duplicate anyone.
- **DEMO is the base table.** It is the only file that contains every participant, so the sample flow starts there and the other tables are attached to it.
- Primary keys on SEQN are created by 02_load.py on every run, so the database enforces one row per participant.

### Column differences across cycles

- DEMO_G has `RIDEXAGY` (age at exam, ages 2–19), which is absent from DEMO_H.
- PAQ_H adds 75 variables, including a youth activity block (`PAQ722`, `PAQ724*`, ages 3–15). This is why PAQ_H (about 7.3 MB) is nearly five times the size of PAQ_G (about 1.5 MB).
- None of these target adults 60+, so the analytic sample is unaffected. In stacked tables these columns are NULL for the cycle that did not collect them.
- CFQ variables are identical across cycles.

### Load-stage fix: SAS transport zero artefact

- pandas `read_sas` returns every true zero in the `.xpt` files as about 5.4e-79. Before the fix, not one exact zero existed in any of the six files.
- `02_load.py` restores values with |x| < 1e-70 to 0, using `mask`, so missing values stay missing. (`where` with the opposite condition would turn every NaN into 0.)
- Zeros restored: CFQ_G 5,210 · CFQ_H 5,630 · DEMO_G 19,277 · DEMO_H 19,889 · PAQ_G 3,585 · PAQ_H 5,605. Affected columns include the CERAD scores (`CFDCST1–3`, `CFDCSR`) and age (`RIDAGEYR`).
- This is applied at load, not during cleaning, because it is a reading error, not a source value: the raw tables then match the source files exactly.

### Four types of missing data

| Type | Meaning | Example |
|---|---|---|
| By design | Not eligible | Under 60, so no CFQ record |
| By non-response | Eligible but refused or could not complete | Quit the CERAD test |
| By skip pattern | Question did not apply; the true value is often 0 | PAQ620 = No → moderate work minutes skipped |
| Not collected in that cycle | Variable exists in one cycle only | The 75 PAQ_H-only columns |

Only non-response is a bias risk for cognition. The audit note keeps the four types separate.

### Special codes

- Refused / don't know use different codes depending on field width: **7 / 9**, **77 / 99**, **7777 / 9999**. Check each variable's codebook. Never apply one code to every column.
- Example: PAQ minutes variables have valid values 10–780, with 7777 = refused and 9999 = don't know. These become NULL during cleaning, and the number converted is reported.
- In `.xpt` files `.` means missing. pandas reads it as NaN and MySQL stores it as NULL.

### Cleaning rules

Each quirk gets its own decision; not every quirk becomes NULL.

| Variable | Quirk | Decision | Why |
|---|---|---|---|
| `DMDEDUC2` (education, adults 20+) | 7 = refused, 9 = don't know (8 people aged 60+) | → NULL | 7 and 9 are not education levels; left as numbers they would count as "very high education" in any average or ordering |
| `RIDAGEYR` (age) | 80 = 80 or older, top-coded for privacy (715 people) | Keep as is; label the top age group "80+" | 80+ is a true, known age group, so NULL would throw away real information. Mean age is slightly underestimated. |
| Activity days (`PAQ610`, `PAQ625`, `PAQ640`, `PAQ655`, `PAQ670`) | 77 = refused, 99 = don't know; 7 is valid | 77, 99 → NULL; No to the activity → 0 | 7 means every day, so it is kept |
| Activity minutes (`PAD615`, `PAD630`, `PAD645`, `PAD660`, `PAD675`) | 7777 = refused, 9999 = don't know | 7777, 9999 → NULL; No to the activity → 0 | The question was skipped because the answer was No, so the true value is 0 |
| `PAD680` (sitting minutes) | 7777 = refused, 9999 = don't know (61 people) | → NULL | No Yes/No question comes before it, so there is no 0 step |

### Skip patterns

- PAQ620 (moderate work activity): 1 Yes = 2,308 · 2 No = 4,837 · 7 Refused = 1 · 9 Don't know = 2 · `.` Missing = 2,336 (PAQ_H counts). No, Refused and Don't know all skip to PAQ635.
- People who answered **No** have no minutes recorded, but their true value is **0**. Cleaning sets their minutes to 0, otherwise averages are inflated.

### Cognitive tests (CFQ)

**Variables**

| Test | Score variables | Status / reason variables |
|---|---|---|
| Overall | | `CFASTAT` (status), `CFALANG` (language of testing) |
| CERAD word list | `CFDCST1`, `CFDCST2`, `CFDCST3` (learning trials), `CFDCSR` (delayed recall) | `CFDCCS` (completion status), `CFDCRNC` (reason not complete) |
| Animal fluency | `CFDAST` | `CFDAPP` (practice pretest), `CFDARNC` (reason not done) |
| Digit symbol (DSST) | `CFDDS` | `CFDDPP` (practice pretest), `CFDDRNC` (reason not done) |

CERAD intrusion counts (`CFDCIT1–3`, `CFDCIR`) are also recorded.

**CFASTAT, 2011–2012**  1 = 3 tests (1,416) · 2 = 2 tests (56) · 3 = 1 test (38) · 4 = ineligible, proxy (30) · 5 = ineligible, other language (9) · 6 = no test done (138). Total 1,687.

**Codebook rules that affect missingness**

- Animal fluency and DSST scores exist only for people who **passed the practice pretest**.
- People who did **not consent to audio recording** took only the DSST.
- NCHS notes that non-response varied by age, education and race-ethnicity, and encourages a non-response bias analysis.

**Completeness flags (decision)**

- `cerad_complete`: all four CERAD scores present (the codebook defines complete CERAD as three learning trials plus delayed recall).
- `af_complete`: `CFDAST` not null.
- `dsst_complete`: `CFDDS` not null.
- `cog_complete_all`: all three flags true. This is the flag used in the sample flow.
- Per-test flags are kept because a single "all complete" flag would drop people who have a valid score on one test just because they are missing another.

**Reasons for missing cognitive scores, classified by bias risk**

| Possibly related to cognition (bias risk) | Why |
|---|---|
| Quit or gave up | Often happens because the task feels too hard |
| Communication problem | Mixed: hearing or language, but possibly word-finding difficulty. Check `CFALANG`. |
| Refused | Some refusals hide difficulty: people avoid tasks they expect to fail |
| Physical limitation | Conditions common in this age group, such as stroke and frailty, affect both physical and cognitive function |
| Needed a proxy | Often because of cognitive impairment, so possibly the most impaired participants |
| Failed the practice pretest | Itself a sign of difficulty; the true score would likely be very low |

| Unrelated to cognition | Why |
|---|---|
| Equipment failure | Closest to completely random (MCAR) |
| Did not consent to audio record | Mostly a privacy preference |
| Other language | Not caused by cognition, but not random either (MAR): linked to immigration, ethnicity and possibly education, so it can skew the sample demographically |
| Other | Unknown; reported separately |

### Physical activity measure

- **Choice:** the PAQ questionnaire. It has one row per person and joins cleanly to DEMO and CFQ on SEQN. The accelerometer files (PAXDAY, PAXMIN, under Examination data) have one row per person per day or per minute and are left as a possible extension.
- **Limitation:** self-reported activity tends to overestimate true activity, so it is best treated as a relative ranking, not an exact measure.

### Sample flow

```
All NHANES participants, 2011–2014     19,931
  → aged 60+                           3,632
    → examined at MEC (RIDSTATR)       3,472
      → has CFQ record                 3,472
        → cog_complete_all             2,934
          → all ten activity columns   2,924
            → analytic sample          80.5% of adults 60+
```

Non-completers will be compared with completers on demographics both groups have: age, sex, education, race/ethnicity, income and interview language and interpreter use.

### Open questions

- [x] Does the number of 60+ participants in DEMO equal the number of CFQ records? **No:** 3,632 aged 60+ vs 3,472 CFQ records, so 160 adults aged 60+ have no CFQ record.
- [x] Is that gap of 160 explained by `RIDSTATR` (interview-only vs examined)? Test in the audit step.
**Yes:** 160 adults aged 60+ were interviewed but not examined, so they were never offered the cognitive tests
- [x] Are true zeros read correctly from the `.xpt` files? **No:** pandas returns them as ~5.4e-79. Fixed in `02_load.py` (see *Load-stage fix*).
- [x] Which earlier PAQ question routes the 2,336 "Missing" past PAQ620?
- **None.** They have no answer to PAQ605, the first activity question, either. Across both cycles, 4,609 of the 4,664 blanks are children under 12, who are not asked these questions; the other 55 are aged 12–17. No adult is affected.
- [x] `CFDCST1` has 1,467 non-missing values but `CFDCCS` codes 1 + 2 total 1,468 (2011–2012). Check in the data.
- **Explained:** one person (SEQN 64194) completed trials 2 and 3 and delayed recall, but trial 1 is missing due to equipment failure. They count as partly complete in `CFDCCS` and as incomplete in `cerad_complete`.
- [x] Decide the definition of "has physical activity data" (which PAQ variables).
- **Decision:** all ten activity days and minutes columns filled in. Sitting time (`PAD680`) is a separate behaviour, so it is not required.
- [x] Check the CFASTAT counts for 2013–2014.
**Same codes as 2011–2012:** 1 = 1,638 · 2 = 44 · 3 = 4 · 4 = 19 · 5 = 16 · 6 = 64. Total 1,785.
- [x] Make the GitHub repo public once the README is complete

