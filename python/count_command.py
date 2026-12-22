import sys
from collections import Counter

from i18n import t
from logs import load_logs
from render import emit

CMDLINE_START_MODES = ("n", "v", "V", "\x16")
BACKSPACE_KEYS = ("<BS>", "<C-H>")


def is_aborted(record):
    return record.get("aborted", record.get("isExec", False))


def is_success(record):
    return record.get("success", record.get("isSuccess", False))


def collect_typed_commands(records, exec_keys, abort_keys):
    typed_commands = []
    keys = None
    for record in records:
        if record.get("type") != "key":
            continue
        key = record.get("key")
        mode = record.get("mode", "")

        if keys is not None and not mode.startswith("c"):
            keys = None

        if keys is None:
            if key == ":" and mode.startswith(CMDLINE_START_MODES):
                keys = []
            continue

        if key in exec_keys:
            typed_commands.append(keys)
            keys = None
        elif key in abort_keys:
            keys = None
        else:
            keys.append(key)
    return typed_commands


def analyze(records, exec_keys, abort_keys):
    cmd_records = [r for r in records if r.get("type") == "cmd" and r.get("cmd")]
    if not cmd_records:
        return {"error": t("count_command.empty")}

    aborted = [record for record in cmd_records if is_aborted(record)]
    executed = [record for record in cmd_records if not is_aborted(record)]

    counts = Counter(record["cmd"] for record in executed)
    result = {
        "commands": [
            {"cmd": cmd, "count": count} for cmd, count in counts.most_common()
        ],
        "abort": {"count": len(aborted), "rate": len(aborted) / len(cmd_records)},
    }

    if executed:
        success_count = sum(1 for record in executed if is_success(record))
        result["success"] = {
            "count": success_count,
            "total": len(executed),
            "rate": success_count / len(executed),
        }

    typed_commands = collect_typed_commands(records, exec_keys, abort_keys)
    if typed_commands:
        bs_counts = [
            sum(1 for key in keys if key in BACKSPACE_KEYS) for keys in typed_commands
        ]
        result["backspace"] = {
            "avg": sum(bs_counts) / len(bs_counts),
            "rate": sum(1 for n in bs_counts if n > 0) / len(bs_counts),
        }

    return result


def summary_lines(result):
    lines = []
    if "success" in result:
        success = result["success"]
        lines.append(
            t(
                "count_command.success_rate",
                rate=f"{success['rate']:.1%}",
                total=success["total"],
            )
        )
    abort = result["abort"]
    lines.append(t("count_command.cancel_rate", rate=f"{abort['rate']:.1%}"))
    if "backspace" in result:
        backspace = result["backspace"]
        lines.append(t("count_command.bs_rate", rate=f"{backspace['rate']:.1%}"))
        lines.append(t("count_command.bs_avg", avg=f"{backspace['avg']:.2f}"))
    lines.append("")
    return lines


def table_of(result):
    total = sum(item["count"] for item in result["commands"])
    return {
        "columns": [
            {"name": t("col_rank"), "align": "right"},
            {"name": t("col_command")},
            {"name": t("col_count"), "align": "right"},
            {"name": t("col_share"), "align": "right"},
        ],
        "rows": [
            [
                str(rank),
                f":{item['cmd']}",
                str(item["count"]),
                f"{item['count'] / total:.1%}",
            ]
            for rank, item in enumerate(result["commands"], start=1)
        ],
    }


def main():
    log_path = sys.argv[1]
    exec_keys = sys.argv[4].split(",")
    abort_keys = sys.argv[5].split(",")
    result = analyze(load_logs(log_path), exec_keys, abort_keys)
    emit(t("count_command.title"), result, summary_lines, table_of=table_of)


if __name__ == "__main__":
    main()
