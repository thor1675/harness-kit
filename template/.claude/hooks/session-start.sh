#!/usr/bin/env bash
# セッション開始時に「次にやること」と進行中タスクを Claude の文脈に入れる
# （SessionStart フックの標準出力は文脈に追加される）
# tasks.json は jq があれば jq、なければ Python で読む（Windows の Git Bash でも動くように）
[[ "${HARNESS_NO_HOOKS:-0}" == "1" ]] && exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0

echo "=== harness: 現在の状況 ==="
if [[ -f progress.md ]]; then
  # 「## 次にやること」「## 未解決」から次の見出しまで
  awk '/^## 次にやること/{f=1;print;next} /^## /{f=0} f' progress.md
  awk '/^## 未解決/{f=1;print;next} /^## /{f=0} f' progress.md
fi

if [[ -f tasks.json ]]; then
  if command -v jq >/dev/null; then
    echo "## 進行中・レビュー待ち・ブロック中のタスク"
    jq -r '.tasks[] | select(.status=="in_progress" or .status=="review" or .status=="blocked")
           | "- [\(.status)] \(.id) \(.title)（done_when: \(.done_when)）"' tasks.json
    echo "## todo 件数: $(jq '[.tasks[] | select(.status=="todo")] | length' tasks.json)"
  else
    PY=""
    for c in python3 python; do
      command -v "$c" >/dev/null && "$c" -c "import sys" >/dev/null 2>&1 && { PY="$c"; break; }
    done
    if [[ -n "$PY" ]]; then
      PYTHONUTF8=1 PYTHONIOENCODING=utf-8 "$PY" - <<'EOF'
import json
try:
    tasks = json.load(open("tasks.json", encoding="utf-8")).get("tasks", [])
except Exception as e:
    print(f"## tasks.json を読めませんでした: {e}")
    raise SystemExit(0)
print("## 進行中・レビュー待ち・ブロック中のタスク")
for t in tasks:
    if t.get("status") in ("in_progress", "review", "blocked"):
        print(f"- [{t.get('status')}] {t.get('id')} {t.get('title')}（done_when: {t.get('done_when')}）")
print(f"## todo 件数: {sum(1 for t in tasks if t.get('status') == 'todo')}")
EOF
    else
      echo "## tasks.json は jq も Python もないため読めませんでした。直接開いてください"
    fi
  fi
fi
echo "（詳細は AGENTS.md の地図から辿ること）"
exit 0
