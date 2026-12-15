"""Convert typed download fields into the existing Census export query contract."""
import argparse
import json
from pathlib import Path


FILTERS = ("dataset_id", "tissue_general", "disease", "cell_type")


def build_query(fields):
    if not isinstance(fields, dict):
        raise ValueError("Input fields must be an object")
    allowed = set(FILTERS) | {"census_version", "organism", "primary_only"}
    unknown = set(fields) - allowed
    if unknown:
        raise ValueError(f"Unknown fields: {sorted(unknown)}")
    query = {
        "census_version": fields.get("census_version", "2025-11-08"),
        "organism": fields.get("organism", "Homo sapiens"),
        "filters": {},
        "primary_only": fields.get("primary_only", True),
    }
    for name in ("census_version", "organism"):
        if not isinstance(query[name], str) or not query[name].strip():
            raise ValueError(f"{name} must be a nonempty string")
    if type(query["primary_only"]) is not bool:
        raise ValueError("primary_only must be boolean")
    for name in FILTERS:
        values = fields.get(name, [])
        if not isinstance(values, list) or any(
            not isinstance(v, str) or not v.strip() or v != v.strip() for v in values
        ):
            raise ValueError(f"{name} must be a list of exact nonempty labels")
        if values:
            query["filters"][name] = list(dict.fromkeys(values))
    if not query["filters"]:
        raise ValueError("Provide a dataset ID or at least one metadata filter")
    return query


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fields", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    query = build_query(json.loads(args.fields.read_text()))
    with args.output.open("x") as handle:
        handle.write(json.dumps(query, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
