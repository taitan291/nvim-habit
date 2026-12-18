import sys
from collections import Counter

import orjson

from logs import load_logs


def count_keys(records):
    return Counter(
        record["key"]
        for record in records
        if record.get("type") == "key" and record.get("key")
    )


def analyze(records, top_n):
    counts = count_keys(records)
    if not counts:
        return {"error": "キーの記録がまだありません"}
    return {
        "total": sum(counts.values()),
        "top": [
            {"key": key, "count": count} for key, count in counts.most_common(top_n)
        ],
    }


def format_lines(result):
    total = result["total"]
    lines = [f" 合計: {total} キー", ""]
    for rank, item in enumerate(result["top"], start=1):
        rate = item["count"] / total
        lines.append(f" {rank}. {item['key']:<10} {item['count']}回 ({rate:.1%})")
    return lines


def main():
    log_path = sys.argv[1]
    top_n = int(sys.argv[2])
    result = analyze(load_logs(log_path), top_n)
    if "error" in result:
        output = result
    else:
        output = {"title": "よく押すキー", "lines": format_lines(result)}
    print(orjson.dumps(output).decode())


if __name__ == "__main__":
    main()
