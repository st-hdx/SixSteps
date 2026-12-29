#!/bin/bash
# .xcresult に残った XCTAttachment のスクリーンショットを取り出す。
#
#   tools/extract_shots.sh <result.xcresult> <出力ディレクトリ>
#
# XCUITest の中で撮った絵は xcresult の中にしか残らない。
# ファイル名の末尾に付く "_1_<UUID>" は落として、attach() に渡した名前に戻す。
set -e
RESULT="$1"
OUT="${2:-Screenshots/raw}"
PY=/usr/local/bin/python3.12

mkdir -p "$OUT"
REF=$(xcrun xcresulttool get --path "$RESULT" --format json | "$PY" -c \
  "import json,sys;print(json.load(sys.stdin)['actions']['_values'][0]['actionResult']['testsRef']['id']['_value'])")

xcrun xcresulttool get --path "$RESULT" --id "$REF" --format json | "$PY" -c "
import json,sys
d=json.load(sys.stdin)
def walk(n):
    for k in ('subtests','subtestGroups'):
        for v in n.get(k,{}).get('_values',[]):
            yield from walk(v)
    if n.get('summaryRef'): yield n['summaryRef']['id']['_value']
ids=[]
for v in d.get('summaries',{}).get('_values',[]):
    for t in v.get('testableSummaries',{}).get('_values',[]):
        for g in t.get('tests',{}).get('_values',[]): ids += list(walk(g))
print('\n'.join(ids))
" | while read -r ID; do
  xcrun xcresulttool get --path "$RESULT" --id "$ID" --format json > /tmp/_shot_summary.json
  "$PY" -c "
import json
d=json.load(open('/tmp/_shot_summary.json'))
def walk(n):
    if isinstance(n,dict):
        if n.get('_type',{}).get('_name')=='ActionTestAttachment':
            print(n['filename']['_value'], n['payloadRef']['id']['_value'])
        for v in n.values(): walk(v)
    elif isinstance(n,list):
        for v in n: walk(v)
walk(d)
" | while read -r NAME ID2; do
    CLEAN=$(echo "$NAME" | sed 's/_1_[A-F0-9-]*\.png$/.png/')
    xcrun xcresulttool export --path "$RESULT" --id "$ID2" --output-path "$OUT/$CLEAN" --type file >/dev/null
  done
done
rm -f /tmp/_shot_summary.json
ls -1 "$OUT"
