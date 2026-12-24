# Project plan

Done = [x], not done = [ ]. Each step is one small piece of work.

## Stage A. Set up and get the data
- [x] **Step 1.**  Define the task: build a clean MySQL database of adults 60+ from NHANES 2011-2014, show who is missing and why, and answer 10-15 questions in SQL
- [x] **Step 2.** Understand the data: files, codebooks, missing data
- [x] **Step 3.** Plan the pipeline in plain English
- [x] **Step 4.** Create the virtual environment
- [x] **Step 5.** Download the six files: `01_download.py`

## Stage B. Load
- [x] **Step 6.** Load the files into pandas and stack the cycles: `02_load.py`
- [x] **Step 7.** Write the raw tables to MySQL
- [x] **Step 8.** Make SEQN the primary key
- [x] **Step 9.** Set up Git and GitHub
- [x] **Fixes A-D.** Tidy code, asserts, paths from `__file__`, own MySQL user

## Stage C. Clean: `03_clean.py`
- [x] **Step 10.** Education: codes 7 and 9 to missing
- [x] **Step 11.** Moderate work minutes: special codes to missing, No to 0
- [x] **Step 12.** All activity days and minutes in one loop, then sitting time
- [x] **Step 13.** Completeness flags for the cognitive tests
- [x] **Step 14.** Write the clean tables to MySQL

## Stage D. Audit: `sql/`
- [x] **Step 15.** Sample flow: why do 160 adults 60+ have no cognitive record?
- [x] **Step 16.** Why did 538 of the 3,472 not complete all three tests?
  - [x] 16a. How many tests did each person complete?
  - [x] 16b. What reasons are recorded for each test?
  - [x] 16c. Group the reasons by bias risk
- [x] **Step 17.** Compare completers with non-completers: age, sex, education, race/ethnicity, income (`INDFMPIR`), interview language (`SIALANG`, `SIAINTRP`). Also compare the 160 who were not examined.
- [ ] **Step 18.** Define "has physical activity data" and finish the sample flow

## Stage E. Answer questions: `sql/`
- [ ] **Step 19.** Write 10-15 SQL queries

## Stage F. Document
- [ ] **Step 20.** Write the audit note. State that counts are unweighted, so they describe this sample, not the US population
- [ ] **Step 21.** Finish the README: question, answer, findings
- [ ] **Step 22.** Make the GitHub repo public