import sys
from collections import Counter

from command_line import CommandLine
from i18n import t
from logs import load_logs, pressed_key
from render import emit

CMDLINE_START_MODES = ("n", "v", "V", "\x16")


def is_aborted(record):
    return record.get("aborted", record.get("isExec", False))


def is_success(record):
    return record.get("success", record.get("isSuccess", False))


def collect_command_lines(records, exec_keys, abort_keys):
    lines = []
    line = None
    finished = None
    for record in records:
        match record.get("type"):
            case "session_start":
                line = None
                finished = None
            case "cmd":
                if finished is not None and not is_aborted(record):
                    finished.cmd = record.get("cmd")
                    finished = None
            case "key" if pressed_key(record):
                key = pressed_key(record)
                mode = record.get("mode", "")

                if line is not None and not mode.startswith("c"):
                    line = None

                if line is None:
                    if record["key"] == ":" and mode.startswith(CMDLINE_START_MODES):
                        line = CommandLine(exec_keys, abort_keys)
                    continue

                action = line.feed(key)
                if action == "exec":
                    lines.append(line)
                    finished = line
                if action is not None:
                    line = None
    return lines


def count_length(lines):
    total = sum(len(line.cmd) for line in lines)
    typed = sum(min(len(line.chars), len(line.cmd)) for line in lines)
    return {
        "avg": total / len(lines),
        "typed_avg": typed / len(lines),
        "auto_avg": (total - typed) / len(lines),
        "literal": sum(line.counts["literal"] for line in lines),
        "tab": sum(line.counts["tab"] for line in lines),
        "register": sum(line.counts["register"] for line in lines),
    }


def analyze(records, exec_keys, abort_keys):
    cmd_records = [r for r in records if r.get("type") == "cmd" and r.get("cmd")]
    if not cmd_records:
        return {"error": t("count_command.empty")}

    aborted = [record for record in cmd_records if is_aborted(record)]
    executed = [record for record in cmd_records if not is_aborted(record)]

    counts = Counter(record["cmd"] for record in executed)
    success_counts = Counter(record["cmd"] for record in executed if is_success(record))
    result = {
        "commands": [
            {"cmd": cmd, "count": count, "success": success_counts[cmd]}
            for cmd, count in counts.most_common()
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

    lines = collect_command_lines(records, exec_keys, abort_keys)
    if lines:
        bs_counts = [line.counts["backspace"] for line in lines]
        result["backspace"] = {
            "avg": sum(bs_counts) / len(bs_counts),
            "rate": sum(1 for n in bs_counts if n > 0) / len(bs_counts),
        }

    recorded_lines = [line for line in lines if line.cmd]
    if recorded_lines:
        result["length"] = count_length(recorded_lines)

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
    if "length" in result:
        length = result["length"]
        lines.append(
            t(
                "count_command.length",
                avg=f"{length['avg']:.1f}",
                typed=f"{length['typed_avg']:.1f}",
                auto=f"{length['auto_avg']:.1f}",
            )
        )
        lines.append(
            t(
                "count_command.assist",
                literal=length["literal"],
                tab=length["tab"],
                register=length["register"],
            )
        )
    lines.append("")
    return lines


def format_success_rate(item):
    if item["success"] == 0:
        return "*"
    return f"{item['success'] / item['count']:.1%}"


def table_of(result):
    total = sum(item["count"] for item in result["commands"])
    return {
        "columns": [
            {"name": t("col_rank"), "align": "right"},
            {"name": t("col_command")},
            {"name": t("col_count"), "align": "right"},
            {"name": t("col_share"), "align": "right"},
            {"name": t("col_success"), "align": "right"},
        ],
        "rows": [
            [
                str(rank),
                f":{item['cmd']}",
                str(item["count"]),
                f"{item['count'] / total:.1%}",
                format_success_rate(item),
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
