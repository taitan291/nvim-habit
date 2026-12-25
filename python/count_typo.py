import sys
from collections import Counter
from difflib import SequenceMatcher

from count_command import is_aborted, is_success
from i18n import t
from logs import load_logs
from render import emit

MAX_GAP_MS = 30_000
MIN_SIMILARITY = 0.6


def similarity(a, b):
    return SequenceMatcher(None, a.lower(), b.lower(), autojunk=False).ratio()


def is_typo(failed, fixed):
    if failed.replace("!", "") == fixed.replace("!", ""):
        return False

    failed_name, _, failed_args = failed.partition(" ")
    fixed_name, _, fixed_args = fixed.partition(" ")
    if failed_name == fixed_name:
        failed, fixed = failed_args, fixed_args

    if sorted(failed) == sorted(fixed):
        return True
    return similarity(failed, fixed) >= MIN_SIMILARITY


def executed_commands(records):
    for record in records:
        if record.get("type") == "session_start":
            yield None
        elif record.get("type") == "cmd" and not is_aborted(record):
            cmd = (record.get("cmd") or "").strip()
            if cmd:
                yield {"cmd": cmd, "t": record["t"], "success": is_success(record)}


def find_fixes(commands):
    known = {command["cmd"] for command in commands if command and command["success"]}
    fixes = []
    failures = []
    for command in commands:
        if command is None:
            failures = []
        elif not command["success"]:
            failures.append(command)
        else:
            for failure in failures:
                if (
                    failure["cmd"] not in known
                    and command["t"] - failure["t"] <= MAX_GAP_MS
                    and is_typo(failure["cmd"], command["cmd"])
                ):
                    fixes.append((failure["cmd"], command["cmd"]))
            failures = []
    return fixes


def analyze(records):
    commands = list(executed_commands(records))
    fixes = find_fixes(commands)
    if not fixes:
        return {"error": t("count_typo.empty")}
    return {
        "failed": sum(1 for command in commands if command and not command["success"]),
        "total": len(fixes),
        "fixes": [
            {"typo": typo, "fixed": fixed, "count": count}
            for (typo, fixed), count in Counter(fixes).most_common()
        ],
    }


def stats_of(result):
    return [
        (t("count_typo.failed"), t("times", count=result["failed"])),
        (t("count_typo.fixed"), t("times", count=result["total"])),
        (t("count_typo.kinds"), str(len(result["fixes"]))),
    ]


def table_of(result):
    return {
        "columns": [
            {"name": t("col_rank"), "align": "right", "style": "label"},
            {"name": t("col_typo"), "style": "failed"},
            {"name": t("col_fixed")},
            {"name": t("col_count"), "align": "right"},
        ],
        "rows": [
            [str(rank), f":{item['typo']}", f":{item['fixed']}", str(item["count"])]
            for rank, item in enumerate(result["fixes"], start=1)
        ],
    }


def main():
    log_path = sys.argv[1]
    result = analyze(load_logs(log_path))
    emit(t("count_typo.title"), result, stats_of, table_of=table_of)


if __name__ == "__main__":
    main()
