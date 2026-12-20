"""Import original Berka extracts using the PostgreSQL CLI and one transaction."""
import argparse
import csv
import gzip
import json
import subprocess
import tempfile
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAPPING = json.loads((ROOT / "python/mapping.json").read_text(encoding="utf-8"))


def bank_date(value):
    day = value.split()[0]
    if len(day) == 6 and day.isdigit():
        return datetime.strptime("19" + day, "%Y%m%d").date().isoformat()
    return datetime.fromisoformat(day).date().isoformat()


def build_import(folder, encoding, script):
    script.write("BEGIN;\n")
    for source, spec in MAPPING.items():
        names = {source + ext for ext in (".asc", ".csv", ".asc.gz", ".csv.gz")}
        matches = [p for p in folder.rglob("*") if p.is_file() and p.name.lower() in names]
        if source == "trans" and not matches:
            matches = sorted(folder.glob("trans_*.asc"))
            expected = [f"trans_{i:02d}.asc" for i in range(18)]
            if not matches:
                # Earlier versions distributed six compressed parts.
                matches = sorted(folder.glob("trans_*.asc.gz"))
                expected = [f"trans_{i:02d}.asc.gz" for i in range(6)]
            if [path.name for path in matches] != expected:
                raise ValueError("Missing or unexpected Berka transaction parts")
        elif len(matches) != 1:
            raise ValueError(f"{source}: expected one data file, found {len(matches)}")
        total = 0
        for path in matches:
            opener = gzip.open if path.suffix.lower() == ".gz" else open
            with opener(path, "rt", encoding=encoding, newline="") as stream:
                delimiter = ";" if ";" in stream.readline() else ","
                stream.seek(0)
                reader = csv.DictReader(stream, delimiter=delimiter)
                missing = set(spec["columns"]) - set(reader.fieldnames or [])
                if missing:
                    raise ValueError(f"{source}: missing columns {sorted(missing)}")
                columns = ", ".join(spec["columns"].values())
                script.write(f"COPY bank.{spec['table']} ({columns}) FROM STDIN WITH (FORMAT csv);\n")
                writer = csv.writer(script, lineterminator="\n")
                count = 0
                for row in reader:
                    values = []
                    for key in spec["columns"]:
                        value = row[key].strip()
                        values.append(bank_date(value) if key in spec["dates"] else value)
                    writer.writerow(values)
                    count += 1
            if count == 0:
                raise ValueError(f"{source}: empty file")
            script.write("\\.\n")
            total += count
        if len(matches) > 1 and total != 1056320:
            raise ValueError(f"Unexpected transaction count: {total}")
        print(f"{source}: {total}")
    script.write("COMMIT;\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--db", default="berka")
    parser.add_argument("--encoding", default="utf-8-sig")
    args = parser.parse_args()
    with tempfile.TemporaryFile(mode="w+", encoding="utf-8", newline="") as script:
        build_import(args.folder, args.encoding, script)
        script.flush()
        script.seek(0)
        import os
        subprocess.run(["psql", "-X", "-v", "ON_ERROR_STOP=1", "-d", args.db],
                       stdin=script, env={**os.environ, "PGCLIENTENCODING": "UTF8"}, check=True)
