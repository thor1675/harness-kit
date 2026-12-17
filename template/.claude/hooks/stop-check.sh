#!/usr/bin/env bash
# Claude が返答を終えようとしたときの検品フック（Stop フックは「毎ターンの終わり」に動く）
#  1) progress.md より後に変更されたファイルがあり、かつ progress.md が HARNESS_PROGRESS_STALE_MIN 分（既定 30）以上
#     更新されていなければ、終了を止めて記録を更新させる（毎ターン止めて記録が細切れになるのを防ぐ）
#  2) HARNESS_AUTO_REVIEW=1 なら、差分を Gemini にバックグラウンドでレビューさせる
# jq は使わない（Windows の Git Bash でもそのまま動くように）
input="$(cat)"
[[ "${HARNESS_NO_HOOKS:-0}" == "1" ]] && exit 0     # debate などからの claude -p では動かさない
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0

# 無限ループ防止：このフックで一度止めた後の再停止は通す
printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
[[ -f progress.md ]] || exit 0

# progress.md が最近更新されていれば止めない
stale_min="${HARNESS_PROGRESS_STALE_MIN:-30}"
[[ "$stale_min" =~ ^[0-9]+$ ]] || stale_min=30
mtime="$(stat -c %Y progress.md 2>/dev/null || stat -f %m progress.md 2>/dev/null || echo 0)"
(( $(date +%s) - mtime < stale_min * 60 )) && exit 0

# このフォルダ配下の「変更あり・未追跡」ファイル（パスはこのフォルダからの相対）のうち、
# 記録用ファイル以外で progress.md より新しいものを探す
newer=""
while IFS= read -r -d '' f; do
  case "$f" in progress.md|tasks.json|work/*|.claude/*|.agents/*) continue ;; esac
  [[ -f "$f" && "$f" -nt progress.md ]] && { newer="$f"; break; }
done < <(git ls-files -z -m -o --exclude-standard 2>/dev/null)

[[ -z "$newer" ]] && exit 0

if [[ "${HARNESS_AUTO_REVIEW:-0}" == "1" ]] && command -v ask-gemini >/dev/null; then
  ( { git diff HEAD 2>/dev/null || git diff; } \
      | HARNESS_NO_HOOKS=1 ask-gemini -r review "Claude が今終えた作業の差分です。tasks.json の done_when と照らしてレビューしてください。" \
      >/dev/null 2>&1 & )
fi

# JSON 用にファイル名をエスケープ
esc="${newer//\\/\\\\}"; esc="${esc//\"/\\\"}"
printf '{"decision":"block","reason":"progress.md が %s 分以上更新されておらず、その後に変更されたファイルがあります（例: %s）。自分が今回の作業で変えたものなら、tasks.json の status と progress.md（やったこと・分かったこと・次）を更新してから終了してください。自分の変更でなければ、そのまま終了して構いません。"}\n' "$stale_min" "$esc"
exit 0
