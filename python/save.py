import os
import sys
import zipfile
from datetime import datetime

backup_path = sys.argv[1]
zip_path = sys.argv[2]

now = datetime.now()
timestamp = now.strftime("%Y%m%d_%H%M%S")

with zipfile.ZipFile(zip_path, "a", compression=zipfile.ZIP_DEFLATED) as zf:
    zf.write(backup_path, timestamp + ".jsonl")

os.remove(backup_path)


print("zip化完了:", zip_path)
