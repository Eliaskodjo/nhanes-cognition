"""Clean the raw NHANES tables and write clean_* tables to MySQL."""

import os
from urllib.parse import quote_plus

import pandas as pd
from sqlalchemy import create_engine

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
