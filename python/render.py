import sys
import unicodedata

import orjson

COLUMN_BLOCKS = " ▁▂▃▄▅▆▇█"
COLUMN_HEIGHT = 8
COLUMN_WIDTH = 6


def display_width(text):
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def pad(text, width):
    return text + " " * (width - display_width(text))


def column_char(eighths, row):
    level = min(max(eighths - row * 8, 0), 8)
    return COLUMN_BLOCKS[level]


def render_text(chart):
    items = chart["items"]
    max_value = max(item["value"] for item in items)
    heights = [
        round(item["value"] / max_value * COLUMN_HEIGHT * 8) if max_value > 0 else 0
        for item in items
    ]
    width = max(COLUMN_WIDTH, *(display_width(item["label"]) + 2 for item in items))
    lines = [f" {chart['title']}", ""]
    lines.append("  " + "".join(pad(str(item["value"]), width) for item in items))
    for row in reversed(range(COLUMN_HEIGHT)):
        cells = [pad(column_char(height, row) * 3, width) for height in heights]
        lines.append("  " + "".join(cells).rstrip())
    lines.append("  " + "─" * (width * len(items)))
    labels = [pad(item["label"], width) for item in items]
    lines.append("  " + "".join(labels) + chart["end_label"])
    lines.extend(marker_lines(chart.get("markers", []), width))
    lines.append(f"  {chart['xlabel']}")
    return lines


def marker_lines(markers, width):
    if not markers:
        return []
    row = {}
    for marker in markers:
        position = round(marker["position"] * width)
        row[position] = "◆" if position in row else marker["symbol"]
    length = max(row) + 1
    line = "".join(row.get(i, " ") for i in range(length))
    legend = "  ".join(
        f"{marker['symbol']}: {marker['label']} ({marker['text']})"
        for marker in markers
    )
    return ["  " + line, "  " + legend]


def render_image(chart, path):
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.ticker import MaxNLocator

    plt.style.use("dark_background")
    items = chart["items"]
    fig, ax = plt.subplots(figsize=(8, 4), dpi=100)
    ax.bar(
        [item["x"] for item in items],
        [item["value"] for item in items],
        width=chart["bar_width"] * 0.9,
    )
    for line in chart.get("lines", []):
        ax.axvline(
            line["x"],
            color=line["color"],
            linestyle=line["style"],
            label=line["label"],
            linewidth=2,
            zorder=3,
        )
    if chart.get("lines"):
        ax.legend()
    ax.yaxis.set_major_locator(MaxNLocator(integer=True))
    ax.set_xlabel(chart["xlabel"])
    ax.set_ylabel(chart["ylabel"])
    ax.grid(axis="y", alpha=0.3)
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def format_row(cells, columns):
    parts = []
    for cell, column in zip(cells, columns):
        space = " " * (column["width"] - display_width(cell))
        parts.append(space + cell if column.get("align") == "right" else cell + space)
    return " " + "  ".join(parts).rstrip()


def table_block(table):
    columns = [dict(column) for column in table["columns"]]
    for i, column in enumerate(columns):
        widths = [display_width(row[i]) for row in table["rows"]]
        column["width"] = max([display_width(column["name"]), *widths])
    names = [column["name"] for column in columns]
    return {
        "type": "table",
        "header": format_row(names, columns),
        "rows": [format_row(row, columns) for row in table["rows"]],
    }


def text_block(lines):
    return {"type": "text", "lines": lines}


def chart_block(chart, fmt, image_path):
    text_lines = [""] + render_text(chart.get("text", chart))
    if fmt != "image" or not chart["items"]:
        return text_block(text_lines)
    try:
        render_image(chart, image_path)
    except ImportError:
        return text_block(text_lines)
    return {"type": "image", "path": image_path, "fallback": text_lines}


def emit(title, result, summary_lines, chart_of=None, table_of=None):
    fmt = sys.argv[2]
    image_path = sys.argv[3]
    if "error" in result:
        print(orjson.dumps(result).decode())
        return

    output = {
        "title": title,
        "params": {},
        "blocks": [text_block(summary_lines(result))],
    }
    if chart_of:
        chart = chart_of(result)
        output["params"] = chart.get("params", {})
        output["blocks"].append(chart_block(chart, fmt, image_path))
    if table_of:
        output["blocks"].append(table_block(table_of(result)))
    print(orjson.dumps(output).decode())
