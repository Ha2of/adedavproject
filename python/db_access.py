"""Запуск от владельца учебной схемы. Параметры подключения задаёт libpq."""
import argparse
import csv
import json
from pathlib import Path

import pandas as pd
import psycopg
from psycopg import sql

ROOT = Path(__file__).resolve().parents[1]
MAPPING = json.loads((ROOT / "python/mapping.json").read_text(encoding="utf-8"))


def quality(conn):
    records = []
    for spec in MAPPING.values():
        table = spec["table"]
        key = next(iter(spec["columns"].values()))
        columns = list(spec["columns"].values())
        missing = [sql.SQL("count(*) FILTER (WHERE {} IS NULL)").format(sql.Identifier(c))
                   for c in columns]
        query = sql.SQL("SELECT count(*), count(*)-count(DISTINCT {}), {} FROM bank.{}").format(
            sql.Identifier(key), sql.SQL(", ").join(missing), sql.Identifier(table))
        total, duplicates, *nulls = conn.execute(query).fetchone()
        for column, count in zip(columns, nulls):
            records.append((table, column, total, duplicates, count))
    return pd.DataFrame(records, columns=["table", "column", "rows", "duplicate_keys", "nulls"])


def export_portfolio(conn, directory):
    conn.execute("REFRESH MATERIALIZED VIEW bank.portfolio")
    result = conn.execute("SELECT * FROM bank.portfolio ORDER BY client_id")
    frame = pd.DataFrame(result.fetchall(), columns=[c.name for c in result.description])
    frame.to_csv(directory / "portfolio.csv", index=False, encoding="utf-8-sig")
    quality(conn).to_csv(directory / "quality.csv", index=False, encoding="utf-8-sig")


def load_valuations(conn, filename):
    # Паттерн staging: копируем пакет в промежуточную таблицу, проверяем и обновляем.
    with conn.transaction():
        conn.execute("""CREATE TEMP TABLE stage_pledges(
            pledge_id bigint PRIMARY KEY, valuation numeric(18,2) NOT NULL CHECK(valuation>0)
        ) ON COMMIT DROP""")
        with filename.open(encoding="utf-8-sig", newline="") as stream, conn.cursor() as cur:
            with cur.copy("COPY stage_pledges FROM STDIN") as copy:
                for row in csv.DictReader(stream):
                    copy.write_row((int(row["pledge_id"]), row["valuation"]))
        expected = conn.execute("SELECT count(*) FROM stage_pledges").fetchone()[0]
        updated = conn.execute("""UPDATE bank.collateral c SET valuation=s.valuation
            FROM stage_pledges s WHERE c.pledge_id=s.pledge_id""").rowcount
        if updated != expected:
            raise ValueError("Не все залоги найдены. Пакет отменён.")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--db", default="berka")
    parser.add_argument("--client", type=int)
    parser.add_argument("--batch", type=Path)
    parser.add_argument("--out", type=Path, default=ROOT / "results")
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    with psycopg.connect(dbname=args.db, autocommit=True) as conn:
        if args.batch:
            try:
                load_valuations(conn, args.batch)
            except (ValueError, KeyError, psycopg.Error) as exc:
                raise SystemExit(f"Откат транзакции: {exc}") from exc
        with conn.transaction():
            export_portfolio(conn, args.out)
            client = args.client
            if client is None:
                client = conn.execute("SELECT min(client_id) FROM bank.portfolio").fetchone()[0]
            print(conn.execute("SELECT * FROM bank.portfolio WHERE client_id=%s", (client,)).fetchall())


if __name__ == "__main__":
    main()
