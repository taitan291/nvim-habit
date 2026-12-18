import sys
from collections import Counter

from logs import load_logs
from render import emit


def count_keys(records):
    return Counter(
        record["key"]
        for record in records
        if record.get("type") == "key" and record.get("key")
    )


def analyze(records):
    counts = count_keys(records)
    if not counts:
        return {"error": "キーの記録がまだありません"}
    return {
        "total": sum(counts.values()),
        "keys": [{"key": key, "count": count} for key, count in counts.most_common()],
    }


def summary_lines(result):
    return [f" 合計: {result['total']} キー / {len(result['keys'])} 種類", ""]


def table_of(result):
    total = result["total"]
    return {
        "columns": [
            {"name": "順位", "align": "right"},
            {"name": "キー"},
            {"name": "回数", "align": "right"},
            {"name": "割合", "align": "right"},
        ],
        "rows": [
            [str(rank), item["key"], str(item["count"]), f"{item['count'] / total:.1%}"]
            for rank, item in enumerate(result["keys"], start=1)
        ],
    }


def main():
    log_path = sys.argv[1]
    result = analyze(load_logs(log_path))
    emit("よく押すキー", result, summary_lines, table_of=table_of)


if __name__ == "__main__":
    main()
