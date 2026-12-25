import sys
from collections import Counter

from i18n import t
from logs import load_logs, pressed_key
from render import emit


def count_keys(records):
    return Counter(
        pressed_key(record)
        for record in records
        if record.get("type") == "key" and pressed_key(record)
    )


def analyze(records):
    counts = count_keys(records)
    if not counts:
        return {"error": t("count_char.empty")}
    return {
        "total": sum(counts.values()),
        "keys": [{"key": key, "count": count} for key, count in counts.most_common()],
    }


def stats_of(result):
    return [
        (t("count_char.total"), t("times", count=result["total"])),
        (t("count_char.kinds"), str(len(result["keys"]))),
    ]


def table_of(result):
    total = result["total"]
    return {
        "columns": [
            {"name": t("col_rank"), "align": "right", "style": "label"},
            {"name": t("col_key")},
            {"name": t("col_count"), "align": "right"},
            {"name": t("col_share"), "align": "right", "style": "label"},
        ],
        "rows": [
            [str(rank), item["key"], str(item["count"]), f"{item['count'] / total:.1%}"]
            for rank, item in enumerate(result["keys"], start=1)
        ],
    }


def main():
    log_path = sys.argv[1]
    result = analyze(load_logs(log_path))
    emit(t("count_char.title"), result, stats_of, table_of=table_of)


if __name__ == "__main__":
    main()
