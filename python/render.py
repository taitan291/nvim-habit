import os
import sys
import unicodedata

import orjson

BAR_BLOCKS = " ▏▎▍▌▋▊▉"
MAX_BAR_WIDTH = 40
MIN_BAR_WIDTH = 5
MIN_COLUMN_WIDTH = 8
COLUMN_GAP = 2
STAT_GAP = 4
DEFAULT_WIDTH = 80
DARK_COLORS = {
    "surface": "#14161b",
    "fg": "#e0e2ea",
    "label": "#9b9ea4",
    "bar": "#8cf8f7",
}
LIGHT_COLORS = {
    "surface": "#e0e2ea",
    "fg": "#14161b",
    "label": "#4f5258",
    "bar": "#007373",
}


def window_width():
    return int(os.environ.get("NVIMHABIT_WIDTH", DEFAULT_WIDTH))


def theme_colors():
    colors = orjson.loads(os.environ.get("NVIMHABIT_COLORS", "{}"))
    defaults = DARK_COLORS if colors.get("dark", True) else LIGHT_COLORS
    return defaults | colors


def display_width(text):
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def pad(text, width, align="left"):
    space = " " * (width - display_width(text))
    return space + text if align == "right" else text + space


def truncate(text, width):
    if display_width(text) <= width:
        return text
    result = ""
    for char in text:
        if display_width(result + char) > width - 1:
            break
        result += char
    return result + "…"


def styled_line(segments):
    text = ""
    marks = []
    for part, style in segments:
        start = len(text.encode())
        text += part
        if style:
            marks.append([start, len(text.encode()), style])
    return text, marks


def text_block(lines):
    styled = [
        styled_line([(line, None)] if isinstance(line, str) else line) for line in lines
    ]
    return {
        "type": "text",
        "lines": [text for text, _ in styled],
        "marks": [marks for _, marks in styled],
    }


def stat_lines(stats):
    groups = [[]]
    used = 1
    for label, value in stats:
        width = max(display_width(label), display_width(value)) + STAT_GAP
        if groups[-1] and used + width - STAT_GAP > window_width():
            groups.append([])
            used = 1
        groups[-1].append((label, value, width))
        used += width
    lines = [""]
    for group in groups:
        labels = "".join(pad(label, width) for label, _, width in group)
        values = "".join(pad(value, width) for _, value, width in group)
        lines += [[(" " + labels.rstrip(), "label")], " " + values.rstrip()]
    return lines + [""]


def note_lines(parts):
    lines = []
    for part in parts:
        joined = f"{lines[-1]} ・ {part}" if lines else ""
        if lines and display_width(joined) <= window_width():
            lines[-1] = joined
        else:
            lines.append(f" {part}")
    return [""] + [[(line, "label")] for line in lines]


def bar_text(value, max_value, width):
    if value == 0:
        return ""
    eighths = max(round(value / max_value * width * 8), 1)
    full, rest = divmod(eighths, 8)
    return "█" * full + (BAR_BLOCKS[rest] if rest else "")


def chart_heading(chart, note, legend=""):
    return [
        (f" {chart['title']}", "title"),
        (f"  {chart['interval']}・{note}{legend}", "label"),
    ]


def render_text(chart):
    items = chart["items"]
    max_value = max(item["value"] for item in items)
    label_width = max(display_width(item["label"]) for item in items)
    value_width = max(len(str(item["value"])) for item in items)
    notes = [
        "・".join(
            marker["label"] for marker in chart["markers"] if marker["index"] == i
        )
        for i in range(len(items))
    ]
    note_width = max(display_width(note) for note in notes) + 4
    free = window_width() - label_width - value_width - note_width - 5
    bar_width = min(max(free, MIN_BAR_WIDTH), MAX_BAR_WIDTH)

    lines = [chart_heading(chart, chart["text_note"])]
    for item, note in zip(items, notes):
        bar = bar_text(item["value"], max_value, bar_width)
        value = f"{' ' if bar else ''}{item['value']}"
        line = [
            (f"  {pad(item['label'], label_width, 'right')}  ", "label"),
            (bar, "bar"),
            (value, None if bar else "label"),
        ]
        if note:
            space = bar_width + value_width + 1 - display_width(bar + value)
            line.append((f"{' ' * space}  ◀ {note}", "label"))
        lines.append(line)
    return lines


def render_image(chart, path):
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patheffects import withStroke

    colors = theme_colors()
    background = colors.get("bg") or "none"
    items = chart["items"]
    max_value = max(item["value"] for item in items)
    outline = withStroke(linewidth=6, foreground=colors.get("bg") or colors["surface"])

    fig, ax = plt.subplots(figsize=(8, 3), dpi=100, facecolor=background)
    ax.set_facecolor(background)
    ax.bar(
        [i + 0.5 for i in range(len(items))],
        [item["value"] for item in items],
        width=0.94,
        color=colors["bar"],
    )
    for marker in chart["markers"]:
        ax.axvline(
            marker["position"],
            color=colors["fg"],
            linestyle=marker["style"],
            linewidth=2,
            path_effects=[outline],
        )
    for i, item in enumerate(items):
        if item["value"]:
            ax.text(
                i + 0.5,
                item["value"] + max_value * 0.04,
                str(item["value"]),
                ha="center",
                color=colors["fg"],
                fontsize=11,
                bbox={"facecolor": background, "edgecolor": "none", "pad": 1},
                zorder=4,
            )
    ax.set_xticks(
        range(len(items)),
        [item["edge"] for item in items],
        color=colors["label"],
        fontsize=11,
    )
    ax.set_yticks([])
    ax.tick_params(length=0)
    ax.set_xlim(0, len(items))
    ax.set_ylim(0, max_value * 1.18)
    ax.spines[["top", "right", "left"]].set_visible(False)
    ax.spines["bottom"].set_color(colors["label"])
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def chart_block(chart, fmt, image_path):
    fallback = text_block(render_text(chart))
    if fmt != "image":
        return fallback
    try:
        render_image(chart, image_path)
    except ImportError:
        return fallback
    legend = "".join(
        f"   {marker['symbol']} {marker['label']}" for marker in chart["markers"]
    )
    return {
        "type": "image",
        "path": image_path,
        "caption": text_block([chart_heading(chart, chart["image_note"], legend)]),
        "fallback": fallback,
    }


def fit_columns(columns):
    space = window_width() - 1 - COLUMN_GAP * (len(columns) - 1)
    flexible = [column for column in columns if column.get("align") != "right"]
    while sum(column["width"] for column in columns) > space:
        widest = max(flexible, key=lambda column: column["width"])
        if widest["width"] <= MIN_COLUMN_WIDTH:
            break
        widest["width"] -= 1


def format_row(cells, columns, failed=False):
    segments = [(" ", None)]
    for i, (cell, column) in enumerate(zip(cells, columns)):
        if i:
            segments.append((" " * COLUMN_GAP, None))
        align = column.get("align", "left")
        text = pad(truncate(cell, column["width"]), column["width"], align)
        style = "failed" if failed and column.get("mark_failed") else None
        segments.append((text, style or column.get("style")))
    return styled_line(segments)


def search_text(row, columns):
    return " ".join(
        cell for cell, column in zip(row, columns) if column.get("align") != "right"
    )


def table_block(table):
    columns = [dict(column) for column in table["columns"]]
    for i, column in enumerate(columns):
        widths = [display_width(row[i]) for row in table["rows"]]
        column["width"] = max([display_width(column["name"]), *widths])
    fit_columns(columns)
    failed = table.get("failed", [False] * len(table["rows"]))
    header, _ = format_row([column["name"] for column in columns], columns)
    rows = [format_row(row, columns, bad) for row, bad in zip(table["rows"], failed)]
    return {
        "type": "table",
        "header": header,
        "rows": [text for text, _ in rows],
        "marks": [marks for _, marks in rows],
        "width": display_width(header),
        "search_texts": [search_text(row, columns) for row in table["rows"]],
    }


def emit(title, result, stats_of, chart_of=None, table_of=None, notes_of=None):
    if "error" in result:
        print(orjson.dumps(result).decode())
        return

    output = {
        "title": title,
        "params": {},
        "blocks": [text_block(stat_lines(stats_of(result)))],
    }
    if chart_of:
        chart = chart_of(result)
        output["params"] = chart["params"]
        output["blocks"].append(chart_block(chart, sys.argv[2], sys.argv[3]))
    if table_of:
        output["blocks"].append(table_block(table_of(result)))
    if notes_of and (notes := notes_of(result)):
        output["blocks"].append(text_block(note_lines(notes)))
    print(orjson.dumps(output).decode())
