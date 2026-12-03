#!/usr/bin/env bash
# tokenbill 컨테이너의 SQLite DB 를 일관된 사본으로 떠서 날짜별로 보관한다. cron 으로 하루 한 번.
set -euo pipefail

NAME="${TOKENBILL_CONTAINER:-tokenbill}"
DEST="${TOKENBILL_BACKUP_DIR:-$HOME/tokenbill-backups}"
KEEP_DAYS="${TOKENBILL_BACKUP_KEEP:-14}"
STAMP="$(date +%Y%m%d)"

mkdir -p "$DEST"

# 쓰는 중인 파일을 그대로 복사하지 않고 sqlite3 의 backup API 로 사본을 만든다.
docker exec "$NAME" python -c '
import glob, os, sqlite3
os.makedirs("/tmp/bk", exist_ok=True)
for src in glob.glob("/data/*.db"):
    dst = os.path.join("/tmp/bk", os.path.basename(src))
    if os.path.exists(dst):
        os.remove(dst)
    a = sqlite3.connect(src); b = sqlite3.connect(dst)
    a.backup(b); b.close(); a.close()
    print("backup", src)
'

docker cp "$NAME:/tmp/bk/." "$DEST/$STAMP"
docker exec "$NAME" rm -rf /tmp/bk
tar -C "$DEST" -czf "$DEST/$STAMP.tar.gz" "$STAMP" && rm -rf "${DEST:?}/$STAMP"
find "$DEST" -name "*.tar.gz" -mtime +"$KEEP_DAYS" -delete
echo "$(date -Is) ok $DEST/$STAMP.tar.gz"
