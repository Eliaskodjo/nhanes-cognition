"""Load the six NHANES .xpt files, add a cycle column, stack cycles, and check the grains."""

from pathlib import Path
import os
import pandas as pd
from sqlalchemy import create_engine, text
from urllib.parse import quote_plus

PROJECT_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_DIR / "data" / "raw"
TOPICS = ["DEMO", "CFQ", "PAQ"]
CYCLES = {
    "G": "2011-2012",
    "H": "2013-2014",
}  # suffix -> cycle label stored in the data

tables = {}  # will hold one stacked table per topic

for topic in TOPICS:
    pieces = []
    for suffix, cycle in CYCLES.items():
        df = pd.read_sas(RAW_DIR / f"{topic}_{suffix}.xpt", format="xport")
        # SAS transport zero artefact: true zeros are read as ~5.4e-79. Restore them to 0.
        n_fixed = ((df.abs() < 1e-70) & (df != 0)).sum().sum()
        df = df.mask(df.abs() < 1e-70, 0)
        df["cycle"] = cycle
        print(
            f"{topic}_{suffix}: {df.shape[0]:,} rows, {df.shape[1]} columns, {n_fixed:,} zeros restored"
        )
        pieces.append(df)

    # Do both cycles have the same columns? If not, we need to align them before stacking.
    only_g = set(pieces[0].columns) - set(pieces[1].columns)
    only_h = set(pieces[1].columns) - set(pieces[0].columns)
    print(f" only in G ({len(only_g)}): {sorted(only_g)[:10]}")
    print(f" only in H ({len(only_h)}): {sorted(only_h)[:10]}")

    stacked = pd.concat(pieces, ignore_index=True)
    # read_sas returns floats (62161.0); IDs should be whole numbers
    stacked["SEQN"] = stacked["SEQN"].astype(int)
    assert len(stacked) == len(pieces[0]) + len(pieces[1]), (
        f"{topic}: stacked row count does not match the two cycles"
    )
    assert stacked["SEQN"].is_unique, f"{topic}: SEQN is not unique in stacked"
    print(f" stacked: {len(stacked):,} rows | SEQN unique: {stacked['SEQN'].is_unique}")
    print()
    tables[topic] = stacked

# ---- Write raw tables to MySQL (unchanged) ----
# Encode @, :, / etc. so the connection address isn't broken
password = quote_plus(os.environ["MYSQL_PASSWORD"])
engine = create_engine(f"mysql+pymysql://nhanes_user:{password}@localhost:3306/nhanes")

for topic, table in tables.items():
    table_name = f"raw_{topic.lower()}"
    table.to_sql(table_name, engine, if_exists="replace", index=False)
    with engine.begin() as conn:
        conn.execute(text(f"ALTER TABLE {table_name} ADD PRIMARY KEY (SEQN)"))
    print(f"Wrote {table_name}: {len(table):,} rows, primary key on SEQN")
