"""Запуск в новой базе. Существующую схему не перезаписывает."""
import os
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
database = sys.argv[1] if len(sys.argv)>1 else "berka"
os.environ["PGCLIENTENCODING"] = "UTF8"


def run(*args):
    subprocess.run(args,cwd=root,check=True)


def sql_file(name):
    run("psql","-X","-v","ON_ERROR_STOP=1","-d",database,"-f","sql/"+name+".sql")


sql_file("schema")
run(sys.executable,"python/load.py","data","--db",database)
for name in ["model","seed","triggers_functions","views","roles","checks"]:
    sql_file(name)
run(sys.executable,"python/benchmark.py",database)
run(sys.executable,"python/db_access.py","--db",database)
run(sys.executable,"python/export_queries.py",database)
sql_file("workload")
sql_file("statistics")
