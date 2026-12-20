"""Download NHANES 2011-2014 raw files (DEMO, CFQ, PAQ) into data/raw/."""

from pathlib import Path
import requests

PROJECT_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_DIR / "data" / "raw"
RAW_DIR.mkdir(parents=True, exist_ok=True)  # create the folder if it isn't there yet
TOPICS = ["DEMO", "CFQ", "PAQ"]
CYCLES = {"G": "2011", "H": "2013"}  # suffix -> start year used in the URL
BASE_URL = "https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/{year}/DataFiles/{file}"
for suffix, year in CYCLES.items():
    for topic in TOPICS:
        file_name = f"{topic}_{suffix}.xpt"
        dest = RAW_DIR / file_name

        if dest.exists():
            print(f"Skip (already have): {file_name}")
            continue  # move on to the next file

        url = BASE_URL.format(year=year, file=file_name)
        response = requests.get(url, timeout=60)
        response.raise_for_status()  # stop with an error if the download failed
        dest.write_bytes(response.content)
        print(f"Downloaded: {file_name} ({len(response.content):,} bytes)")
