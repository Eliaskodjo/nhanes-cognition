"""Load the six NHANES .xpt files, add a cycle column, stack cycles, and check the grains."""
from pathlib import Path
import os
import pandas as pd
from sqlalchemy import create_engine, text
from urllib.parse import quote_plus

RAW_DIR = Path("data/raw")
TOPICS = ["DEMO", "CFQ", "PAQ"]
CYCLES = {"G": "2011-2012", "H": "2013-2014"}   # suffix -> cycle label stored in the data

tables = {} # will hold one stacked table per topic

for topic in TOPICS:
    pieces = []
    for suffix, cycle in CYCLES.items():
        df = pd.read_sas(RAW_DIR / f"{topic}_{suffix}.xpt", format="xport")
        df = pd.read_sas(RAW_DIR / f"{topic}_{suffix}.xpt", format="xport")

        # SAS transport zero artefact: true zeros are read as ~5.4e-79. Restore them to 0.   
        n_fixed = ((df.abs() < 1e-70) & (df != 0)).sum().sum()                              
        df = df.mask(df.abs() < 1e-70, 0)                                                   
        df["cycle"] = cycle
        print(f"{topic}_{suffix}: {df.shape[0]:,} rows, {df.shape[1]} columns, {n_fixed:,} zeros restored")   # ← CHANGED
        df["cycle"] = cycle
        print(f"{topic}_{suffix}: {df.shape[0]:,} rows, {df.shape[1]} columns")
        pieces.append(df)
           
    # Do both cycles have the same columns? If not, we need to align them before stacking.
    only_g = set (pieces[0].columns) - set(pieces[1].columns)
    only_h = set (pieces[1].columns) - set(pieces[0].columns)
    print(f" only in G ({len(only_g)}): {sorted(only_g)[:10]}")
    print(f" only in H ({len(only_h)}): {sorted(only_h)[:10]}")
    
    stacked = pd.concat(pieces, ignore_index=True)
    stacked["SEQN"] = stacked["SEQN"].astype(int)  # SEQN is a unique identifier for each participant
    print (f" stacked: {len(stacked):,} rows | SEQN unique: {stacked['SEQN'].is_unique}")
    print ()
    tables[topic] = stacked
    
    # ---- Write raw tables to MySQL (unchanged) ----
password = quote_plus(os.environ["MYSQL_PASSWORD"])   # encode @, :, / etc. so the address isn't broken$
engine = create_engine(f"mysql+pymysql://root:{password}@localhost:3306/nhanes")

for topic, table in tables.items():
    table_name = f"raw_{topic.lower()}"
    table.to_sql(table_name, engine, if_exists="replace", index=False)
    with engine.begin() as conn:                                              
        conn.execute(text(f"ALTER TABLE {table_name} ADD PRIMARY KEY (SEQN)"))  
    print(f"Wrote {table_name}: {len(table):,} rows, primary key on SEQN")
