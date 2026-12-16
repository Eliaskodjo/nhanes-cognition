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
