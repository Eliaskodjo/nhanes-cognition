"""Clean the raw NHANES tables and write clean_* tables to MySQL."""

import os
from urllib.parse import quote_plus

import pandas as pd
from sqlalchemy import create_engine, text

password = quote_plus(os.environ["MYSQL_PASSWORD"])
engine = create_engine(f"mysql+pymysql://nhanes_user:{password}@localhost:3306/nhanes")

# ---- Demographics ----
demo = pd.read_sql("SELECT * FROM raw_demo", engine)
print(f"demo: {len(demo):,} rows")
print(demo["DMDEDUC2"].value_counts(dropna=False).sort_index())
# 7 = refused, 9 = don't know: not education levels, so set them to missing
is_special = demo["DMDEDUC2"].isin([7, 9])
demo["DMDEDUC2"] = demo["DMDEDUC2"].mask(is_special)
print(f"DMDEDUC2: {is_special.sum()} special codes set to missing")
print(demo["DMDEDUC2"].value_counts(dropna=False).sort_index())

assert not demo["DMDEDUC2"].isin([7, 9]).any(), "DMDEDUC2: special codes still present"


# ---- Physical activity ----
paq = pd.read_sql("SELECT * FROM raw_paq", engine)
print(f"paq: {len(paq):,} rows")

DAY_CODES = [77, 99]  # refused, don't know (7 is a real answer: every day)
MINUTE_CODES = [7777, 9999]  # refused, don't know

# Yes/No question, column to clean, its special codes
COLUMNS = [
    ("PAQ605", "PAQ610", DAY_CODES),
    ("PAQ605", "PAD615", MINUTE_CODES),
    ("PAQ620", "PAQ625", DAY_CODES),
    ("PAQ620", "PAD630", MINUTE_CODES),
    ("PAQ635", "PAQ640", DAY_CODES),
    ("PAQ635", "PAD645", MINUTE_CODES),
    ("PAQ650", "PAQ655", DAY_CODES),
    ("PAQ650", "PAD660", MINUTE_CODES),
    ("PAQ665", "PAQ670", DAY_CODES),
    ("PAQ665", "PAD675", MINUTE_CODES),
]
for question, column, codes in COLUMNS:
    # codes = refused and don't know: set to missing
    is_special = paq[column].isin(codes)
    paq[column] = paq[column].mask(is_special)

    # 2 = No: the question was skipped, so the true value is 0
    is_no = paq[question] == 2
    paq[column] = paq[column].mask(is_no, 0)

    assert not paq[column].isin(codes).any(), f"{column}: special codes still present"
    assert (paq[column][is_no] == 0).all(), (
        f"{column}: some people who answered No are not 0"
    )
    print(
        f"{column}: {is_special.sum()} special codes, {is_no.sum():,} set to 0, "
        f"{paq[column].isna().sum():,} still missing"
    )

# PAD680: minutes of sedentary activity on a typical day.
# There is no Yes/No question before it, so there is no "No means 0" step.
is_special = paq["PAD680"].isin(MINUTE_CODES)
paq["PAD680"] = paq["PAD680"].mask(is_special)

assert not paq["PAD680"].isin(MINUTE_CODES).any(), "PAD680: special codes still present"
print(
    f"PAD680: {is_special.sum()} special codes set to missing, "
    f"{paq['PAD680'].isna().sum():,} still missing"
)

# Physical activity is complete only when all ten day and minute columns are present.
# 0 counts as present: it means the person answered No.
ACTIVITY_COLUMNS = [column for question, column, codes in COLUMNS]
paq["pa_complete"] = paq[ACTIVITY_COLUMNS].notna().all(axis=1)
print(f"pa_complete: {paq['pa_complete'].sum():,} of {len(paq):,}")

# ---- Cognition ----
cfq = pd.read_sql("SELECT * FROM raw_cfq", engine)
print(f"cfq: {len(cfq):,} rows")

# Completeness flags: True when the score is present
cfq["af_complete"] = cfq["CFDAST"].notna()
cfq["dsst_complete"] = cfq["CFDDS"].notna()

print(f"af_complete: {cfq['af_complete'].sum():,}")
print(f"dsst_complete: {cfq['dsst_complete'].sum():,}")


# CERAD is complete only when all three learning trials and delayed recall are present
CERAD_SCORES = ["CFDCST1", "CFDCST2", "CFDCST3", "CFDCSR"]
cfq["cerad_complete"] = cfq[CERAD_SCORES].notna().all(axis=1)
print(f"cerad_complete: {cfq['cerad_complete'].sum():,}")


# Complete on all three tests: this is the flag used in the sample flow
TEST_FLAGS = ["cerad_complete", "af_complete", "dsst_complete"]
cfq["cog_complete_all"] = cfq[TEST_FLAGS].all(axis=1)
print(f"cog_complete_all: {cfq['cog_complete_all'].sum():,}")


# ---- Write clean tables to MySQL ----
clean_tables = {"demo": demo, "cfq": cfq, "paq": paq}

for topic, table in clean_tables.items():
    n_raw = pd.read_sql(f"SELECT COUNT(*) AS n FROM raw_{topic}", engine)["n"].iloc[0]
    assert len(table) == n_raw, f"{topic}: cleaning changed the number of rows"

    table_name = f"clean_{topic}"
    table.to_sql(table_name, engine, if_exists="replace", index=False)
    with engine.begin() as conn:
        conn.execute(text(f"ALTER TABLE {table_name} ADD PRIMARY KEY (SEQN)"))
    print(f"Wrote {table_name}: {len(table):,} rows, primary key on SEQN")
    
   