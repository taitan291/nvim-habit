import math
import sys
from collections import Counter
from statistics import mean, median

from i18n import t
from logs import load_logs
from render import emit

TYPICAL_SHARE = 0.8
DEFAULT_STEPS = [60]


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


def stats_of(result):
    duration = result["duration"]
    return [
        (t("during_time.sessions"), t("times", count=result["count"])),
        (t("during_time.median"), format_duration(duration["median"])),
        (t("during_time.mean"), format_duration(duration["mean"])),
        (t("during_time.longest"), format_duration(duration["max"])),
        (t("during_time.shortest"), format_duration(duration["min"], with_ms=True)),
    ]


def notes_of(result):
    return [
        t("during_time.keys_mean", value=f"{result['keys_mean']:.1f}"),
        t("during_time.commands_mean", value=f"{result['commands_mean']:.1f}"),
    ]


def bin_width(seconds, steps, max_bins):
    ordered = sorted(seconds)
    typical = ordered[math.ceil(len(ordered) * TYPICAL_SHARE) - 1]
    for width in steps:
        if ordered[-1] / width < max_bins or typical / width < max_bins - 1:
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


def format_range(start, width, is_overflow):
    end = start + width
    if width % 60 == 0:
        if is_overflow:
            return t("during_time.minutes_over", start=start // 60)
        return t("during_time.minutes_range", start=start // 60, end=end // 60)
    if is_overflow:
        return t("during_time.range_over", start=format_edge(start))
    return t("during_time.range", start=format_edge(start), end=format_edge(end))


def histogram(durations, width, steps, max_bins):
    seconds = [duration / 1000 for duration in durations]
    width = width or bin_width(seconds, steps, max_bins)
    last = int(max(seconds) // width)
    bin_count = min(last + 1, max_bins)
    counts = Counter(min(int(s // width), bin_count - 1) for s in seconds)
    has_overflow = last >= max_bins
    bins = []
    for i in range(bin_count):
        is_overflow = has_overflow and i == bin_count - 1
        start = i * width
        bins.append(
            {
                "label": format_range(start, width, is_overflow),
                "edge": format_edge(start) + ("+" if is_overflow else ""),
                "value": counts[i],
            }
        )
    return bins, width


def marker_of(label, symbol, style, seconds, width, bin_count):
    position = min(seconds / width, bin_count - 0.5)
    return {
        "label": label,
        "symbol": symbol,
        "style": style,
        "position": position,
        "index": int(position),
    }


def chart_of(result):
    bins, width = histogram(
        result["durations"],
        result["bin_seconds"],
        result["bin_steps"],
        result["max_bins"],
    )
    duration = result["duration"]
    markers = [
        (t("during_time.median"), "─", "-", duration["median"]),
        (t("during_time.mean"), "┄", "--", duration["mean"]),
    ]
    return {
        "params": {"bin_seconds": width},
        "title": t("during_time.chart_title"),
        "interval": t("during_time.chart_interval", width=format_width(width)),
        "text_note": t("during_time.text_note"),
        "image_note": t("during_time.image_note"),
        "items": bins,
        "markers": [
            marker_of(label, symbol, style, ms / 1000, width, len(bins))
            for label, symbol, style, ms in markers
        ],
    }


def main():
    log_path = sys.argv[1]
    bin_seconds = int(sys.argv[4]) if len(sys.argv) > 4 else 0
    bin_steps = (
        sorted(int(step) for step in sys.argv[5].split(",") if step)
        if len(sys.argv) > 5
        else DEFAULT_STEPS
    )
    max_bins = int(sys.argv[6]) if len(sys.argv) > 6 else 8
    result = analyze(load_logs(log_path))
    result["bin_seconds"] = bin_seconds
    result["bin_steps"] = bin_steps or DEFAULT_STEPS
    result["max_bins"] = max(max_bins, 2)
    emit(t("during_time.title"), result, stats_of, chart_of, notes_of=notes_of)


if __name__ == "__main__":
    main()
