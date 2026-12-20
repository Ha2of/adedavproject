"""Пять запросов в новой базе. Сохраняет планы, медианы и проверяет результаты."""
import json
import re
import sys
from pathlib import Path

import psycopg

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "results"
OUT.mkdir(exist_ok=True)
queries = re.split(r"(?m)^-- Q\d+\.[^\n]*\n", (ROOT / "sql/queries.sql").read_text(encoding="utf-8"))[1:]


def measure(conn, query, label):
    runs = []
    for _ in range(3):
        plan = conn.execute("EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) " + query).fetchone()[0][0]
        runs.append(plan)
    (OUT / f"{label}.json").write_text(json.dumps(runs, indent=2), encoding="utf-8")
    median = sorted(runs, key=lambda x: x["Execution Time"])[1]
    node = median["Plan"]
    scans = []
    def visit(step):
        if step.get("Relation Name") == "account_transaction" or "Index Name" in step:
            scans.append(step["Node Type"] + " " + step.get("Index Name", ""))
        for child in step.get("Plans", []):
            visit(child)
    visit(node)
    return [median["Execution Time"],node["Shared Hit Blocks"],node["Shared Read Blocks"],
            ", ".join(dict.fromkeys(scans)),runs[0]["Execution Time"]]


with psycopg.connect(dbname=sys.argv[1] if len(sys.argv)>1 else "berka", autocommit=True,
                     prepare_threshold=None) as conn:
    conn.execute("SET jit=off")
    conn.execute("SET max_parallel_workers_per_gather=0")
    conn.execute("ANALYZE bank.account_transaction")
    results = {}
    answers = {}
    for phase in ("before","after"):
        if phase=="after":
            conn.execute((ROOT / "sql/indexes.sql").read_text(encoding="utf-8"))
        for number in range(3,8):
            query = queries[number-1]
            stats = measure(conn,query,f"Q{number}_{phase}")
            results.setdefault(number,[]).append(stats)
            rows = conn.execute(query).fetchall()
            if phase=="before":
                answers[number] = rows
            elif answers[number] != rows:
                raise ValueError(f"Изменились результаты Q{number}")
    (OUT / "bench.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
    print(results)
