import sys
from collections import Counter
import orjson

temp_path = sys.argv[1]
top_n = int(sys.argv[2])
stop_maps = sys.argv[3].split(",")
exec_maps = sys.argv[4].split(",")

cmd_nvim = []
cmd_type = []
counts_stop_command = 0
counts_exec_command = 0
counts_success_command = 0

search = False

with open(temp_path, "rb") as f:
    keys = []
    for line in f:
        if not line.strip():
            continue
        record = orjson.loads(line)
        get_type = record.get("type")
        get_key = record.get("key")
        get_mode = record.get("mode")
        get_bool_exec = record.get("isExec")
        get_bool_ok = record.get("isSuccess")

        if get_type == "key":
            if search:
                if get_mode == "c":
                    if not any(get_key == n for n in exec_maps):
                        continue
                    elif not any(get_key == n for n in stop_maps):
                        search = False
                        keys = []
                    else:
                        keys.append(record["key"])
                else:
                    search = False
                    cmd_type.append("".join(keys))
                    keys = []
            else:
                if get_key == ":" and get_mode == "n":
                    search = True
        elif get_type == "cmd":
            cmd_nvim.append(record["cmd"])
            if get_bool_exec:
                counts_stop_command += 1
            else:
                counts_exec_command += 1
                if get_bool_ok:
                    counts_success_command += 1

cmd_typo = []
for typed, cmd in zip(cmd_type, cmd_nvim):
    cmd_typo.append(len(typed) - len(cmd))

counts_nvim = Counter(cmd_nvim)
if not counts_nvim:
    print("コマンドの記録がまだありません\n")
    sys.exit()

most_common = []
count = []

for i, (most_common, count) in enumerate(counts_nvim.most_common(top_n), start=1):
    print(f"{i}番目に多いコマンド: {most_common}（{count}回）\n")
if counts_exec_command > 0:
    print(
        f"実行したコマンドの回数：{counts_exec_command},成功率：{counts_success_command / counts_exec_command}\n"
    )
if counts_exec_command + counts_stop_command > 0:
    print(
        f"途中で止めたコマンドの回数：{counts_stop_command},途中でやめた率：{counts_stop_command / (counts_exec_command + counts_stop_command)}\n"
    )
if cmd_typo:
    print(f"平均的な余分type数：{sum(cmd_typo) / len(cmd_typo)}\n")
