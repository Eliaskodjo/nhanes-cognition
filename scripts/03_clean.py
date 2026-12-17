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

# Yes/No question -> its minutes column
ACTIVITIES = {
    "PAQ605": "PAD615",
    "PAQ620": "PAD630",
    "PAQ635": "PAD645",
    "PAQ650": "PAD660",
    "PAQ665": "PAD675",
}

for question, minutes in ACTIVITIES.items():
    # 7777 = refused, 9999 = don't know: set to missing
    is_special = paq[minutes].isin([7777, 9999])
    paq[minutes] = paq[minutes].mask(is_special)

    # 2 = No: minutes were skipped, so the true value is 0
    is_no = paq[question] == 2
    paq[minutes] = paq[minutes].mask(is_no, 0)

    assert not paq[minutes].isin([7777, 9999]).any(), (
        f"{minutes}: special codes still present"
    )
    assert (paq[minutes][is_no] == 0).all(), (
        f"{minutes}: some people who answered No are not 0"
    )
    print(
        f"{minutes}: {is_special.sum()} special codes, {is_no.sum():,} set to 0, "
        f"{paq[minutes].isna().sum():,} still missing"
    )
