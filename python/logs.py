import orjson


def load_logs(path):
    records = []
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                records.append(orjson.loads(line))
            except orjson.JSONDecodeError:
                continue
    return records


def pressed_key(record):
    typed = record.get("typed", True)
    if isinstance(typed, str):
        return typed
    return record.get("key") if typed else None
