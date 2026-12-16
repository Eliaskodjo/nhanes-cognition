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
print(f"PAD630 missing: {paq['PAD630'].isna().sum():,}")
print(f"PAD630 highest value: {paq['PAD630'].max()}")
# 7777 = refused, 9999 = don't know: not activity levels, so set them to missing
is_special = paq["PAD630"].isin([7777, 9999])
paq["PAD630"] = paq["PAD630"].mask(is_special)
print(f"PAD630: {is_special.sum()} special codes set to missing")
assert not paq["PAD630"].isin([7777, 9999]).any(), "PAD630: special codes still present"
print(
    f"PAD630 after: {paq['PAD630'].isna().sum():,} missing, highest value {paq['PAD630'].max()}"
)


# PAQ620 = 2 (No): minutes question was skipped, so the true value is 0, not missing
is_no = paq["PAQ620"] == 2
paq["PAD630"] = paq["PAD630"].mask(is_no, 0)
print(f"PAD630: {is_no.sum():,} people answered No, minutes set to 0")
print(
    f"PAD630 missing: {paq['PAD630'].isna().sum():,}, average {paq['PAD630'].mean():.1f}"
)

assert (paq["PAD630"][is_no] == 0).all(), "PAD630: some people asnwered No are not 0"
