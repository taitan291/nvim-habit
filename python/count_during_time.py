import sys
from collections import Counter
from statistics import mean, median

from i18n import t
from logs import load_logs
from render import emit


def is_aborted(record):
    return record.get("aborted", False)


def collect_sessions(records):
    sessions = []
    current = None
    for record in records:
        match record.get("type"):
            case "session_start":
                current = {"start": record.get("t"), "keys": 0, "commands": 0}
            case "session_end":
                if (
                    current is None
                    or current["start"] is None
                    or record.get("t") is None
                ):
                    continue
                current["duration"] = record["t"] - current["start"]
                sessions.append(current)
                current = None
            case "key":
                if current is not None:
                    current["keys"] += 1
            case "cmd":
                if current is not None and not is_aborted(record):
                    current["commands"] += 1
    return sessions


def analyze(records):
    sessions = collect_sessions(records)
    if not sessions:
        return {"error": t("during_time.empty")}

    durations = [session["duration"] for session in sessions]
    return {
        "count": len(sessions),
        "duration": {
            "max": max(durations),
            "min": min(durations),
            "mean": mean(durations),
            "median": median(durations),
        },
        "keys_mean": mean(session["keys"] for session in sessions),
        "commands_mean": mean(session["commands"] for session in sessions),
        "durations": durations,
    }


def format_duration(ms, with_ms=False):
    seconds, millis = divmod(int(ms), 1000)
    if with_ms and seconds == 0:
        return f"{millis}ms"
    hours, seconds = divmod(seconds, 3600)
    minutes, seconds = divmod(seconds, 60)
    if hours:
        text = t("duration.hms", h=hours, m=minutes, s=seconds)
    elif minutes:
        text = t("duration.ms", m=minutes, s=seconds)
    else:
        text = t("duration.s", s=seconds)
    if with_ms:
        text += t("duration.millis", value=millis)
    return text


def summary_lines(result):
    duration = result["duration"]
    return [
        t("during_time.sessions", count=result["count"]),
        "",
        t("during_time.length"),
        t("during_time.longest", value=format_duration(duration["max"])),
        t("during_time.shortest", value=format_duration(duration["min"], with_ms=True)),
        t("during_time.mean", value=format_duration(duration["mean"])),
        t("during_time.median", value=format_duration(duration["median"])),
        "",
        t("during_time.per_session"),
        t("during_time.keys_mean", value=f"{result['keys_mean']:.1f}"),
        t("during_time.commands_mean", value=f"{result['commands_mean']:.1f}"),
    ]


def bin_width(max_seconds, steps, max_bins):
    for width in steps:
        if max_seconds / width < max_bins:
            return width
    return steps[-1]


def format_edge(seconds):
    minutes, seconds = divmod(int(seconds), 60)
    return f"{minutes}:{seconds:02d}"


def format_width(seconds):
    minutes, seconds = divmod(seconds, 60)
    if minutes and seconds:
        return t("duration.ms", m=minutes, s=seconds)
    if minutes:
        return t("duration.m", m=minutes)
    return t("duration.s", s=seconds)


def histogram(durations, width, steps, max_bins):
    seconds = [duration / 1000 for duration in durations]
    width = width or bin_width(max(seconds), steps, max_bins)
    counts = Counter(int(s // width) for s in seconds)
    bins = [
        {"start": i * width, "middle": (i + 0.5) * width, "count": counts[i]}
        for i in range(max(counts) + 1)
    ]
    return bins, width


def chart_of(result):
    bins, width = histogram(
        result["durations"],
        result["bin_seconds"],
        result["bin_steps"],
        result["max_bins"],
    )
    mean_seconds = result["duration"]["mean"] / 1000
    median_seconds = result["duration"]["median"] / 1000
    return {
        "params": {"bin_seconds": width},
        "bar_width": width / 60,
        "xlabel": "minutes",
        "ylabel": "count",
        "lines": [
            {"x": mean_seconds / 60, "label": "mean", "color": "orange", "style": "--"},
            {
                "x": median_seconds / 60,
                "label": "median",
                "color": "violet",
                "style": ":",
            },
        ],
        "items": [{"x": b["middle"] / 60, "value": b["count"]} for b in bins],
        "text": {
            "title": t("during_time.chart_title"),
            "xlabel": t("during_time.chart_xlabel", width=format_width(width)),
            "end_label": format_edge(bins[-1]["start"] + width),
            "markers": [
                {
                    "position": mean_seconds / width,
                    "symbol": "▲",
                    "label": t("during_time.marker_mean"),
                    "text": format_duration(result["duration"]["mean"]),
                },
                {
                    "position": median_seconds / width,
                    "symbol": "△",
                    "label": t("during_time.marker_median"),
                    "text": format_duration(result["duration"]["median"]),
                },
            ],
            "items": [
                {"label": format_edge(b["start"]), "value": b["count"]} for b in bins
            ],
        },
    }


def main():
    log_path = sys.argv[1]
    bin_seconds = int(sys.argv[4]) if len(sys.argv) > 4 else 0
    bin_steps = (
        sorted(int(step) for step in sys.argv[5].split(",") if step)
        if len(sys.argv) > 5
        else [60]
    )
    max_bins = int(sys.argv[6]) if len(sys.argv) > 6 else 8
    result = analyze(load_logs(log_path))
    result["bin_seconds"] = bin_seconds
    result["bin_steps"] = bin_steps or [60]
    result["max_bins"] = max_bins
    emit(t("during_time.title"), result, summary_lines, chart_of)


if __name__ == "__main__":
    main()
