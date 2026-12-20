"""Выгрузка восьми аналитических результатов для владельца БД."""
import re
import sys
from pathlib import Path
import pandas as pd
import psycopg

root = Path(__file__).resolve().parents[1]
output = root / "results"
output.mkdir(exist_ok=True)
queries = re.split(r"(?m)^-- Q\d+\.[^\n]*\n", (root / "sql/queries.sql").read_text(encoding="utf-8"))[1:]
with psycopg.connect(dbname=sys.argv[1] if len(sys.argv)>1 else "berka") as conn:
    for number, query in enumerate(queries, 1):
        cursor = conn.execute(query)
        frame = pd.DataFrame(cursor.fetchall(), columns=[c.name for c in cursor.description])
        frame.to_csv(output / f"Q{number}.csv", index=False)
        print(f"Q{number}: {len(frame)}")
