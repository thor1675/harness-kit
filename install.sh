#!/usr/bin/env bash
# install.sh — harness-kit をこのマシンに入れる（Windows の Git Bash と 共有 GPU サーバー〔Linux〕の両方で動く）
#   ./install.sh [--env windows|server|linux]
#   --env を省くと自動判定：Git Bash → windows、nvidia-smi がある Linux → server、それ以外の Linux → linux
# 再実行しても、自分で足した役割や既存の設定ファイルは消さない（キット同梱のファイルだけ更新する）
#  - ~/.local/bin に ask-gemini / debate / harness-new
#  - ~/.harness に roles と template
#  - ~/.claude/agents/gemini.md（サブエージェント）
#  - ~/.claude/CLAUDE.md と ~/.gemini/GEMINI.md に、共通ルールを「目印つきブロック」で追記（既存の内容は残す）
#  - ~/.claude/settings.json の permissions.allow に ask-gemini / debate を追加（確認なしで呼べるように）
#  - ~/.gemini/antigravity-cli/settings.json の permissions.allow に global/gemini/agy-allow.txt の読み取り系ルールを追加
set -euo pipefail
KIT="$(cd "$(dirname "$0")" && pwd)"
H="${HARNESS_HOME:-$HOME/.harness}"
BIN="$HOME/.local/bin"
TS="$(date +%Y%m%d%H%M%S)"
BEGIN="<!-- harness-kit:begin -->"; END="<!-- harness-kit:end -->"

# 環境の判定
env=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --env) env="${2:-}"; shift 2 ;;
    --env=*) env="${1#--env=}"; shift ;;
    *) echo "usage: ./install.sh [--env windows|server|linux]" >&2; exit 2 ;;
  esac
done
if [[ -z "$env" ]]; then
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) env=windows ;;
    Linux) if command -v nvidia-smi >/dev/null; then env=server; else env=linux; fi ;;
    *) env=linux ;;
  esac
fi
case "$env" in windows|server|linux) ;; *) echo "--env は windows / server / linux のどれか" >&2; exit 2 ;; esac
echo "環境: $env（違う場合は ./install.sh --env <windows|server|linux> で入れ直す）"
[[ "$(id -u 2>/dev/null || echo 1000)" == "0" ]] && { echo "root では入れないでください（一般ユーザーで実行）" >&2; exit 1; }

# Python（JSON の編集に使う）
PY=""
for c in python3 python; do
  command -v "$c" >/dev/null && "$c" -c "import sys" >/dev/null 2>&1 && { PY="$c"; break; }
done

# 目印つきブロックを追記（既にあれば中身だけ差し替え）。変更時のみバックアップ
upsert_block() { # upsert_block <dst> <src>...
  local dst="$1" tmp; shift; tmp="$(mktemp)"
  mkdir -p "$(dirname "$dst")"; touch "$dst"
  awk -v b="$BEGIN" -v e="$END" '$0==b{skip=1;next} $0==e{skip=0;next} !skip' "$dst" > "$tmp"
  { cat "$tmp"; [[ -s "$tmp" && -n "$(tail -c1 "$tmp")" ]] && echo; echo "$BEGIN"; cat "$@"; echo "$END"; } > "$tmp.new"
  if cmp -s "$tmp.new" "$dst"; then echo "  変更なし: $dst"
  else
    [[ -s "$dst" ]] && cp "$dst" "$dst.bak.$TS" && echo "  バックアップ: $dst.bak.$TS"
    mv "$tmp.new" "$dst"; echo "  更新: $dst"
  fi
  rm -f "$tmp" "$tmp.new"
}

# JSON ファイルの permissions.allow に項目を足す（既にあれば何もしない）。変更時のみバックアップ
merge_allow() { # merge_allow <json> <rule>...
  local dst="$1"; shift
  (( $# )) || { echo "  追加なし: $dst"; return; }
  if [[ -z "$PY" ]]; then
    echo "  !! Python がないので $dst を編集できません。permissions.allow に手で追加してください: $*"; return
  fi
  mkdir -p "$(dirname "$dst")"
  PYTHONUTF8=1 "$PY" - "$dst" "$TS" "$@" <<'EOF'
import json, os, shutil, sys
dst, ts, rules = sys.argv[1], sys.argv[2], sys.argv[3:]
data = {}
if os.path.exists(dst) and os.path.getsize(dst) > 0:
    with open(dst, encoding="utf-8") as f:
        data = json.load(f)
allow = data.setdefault("permissions", {}).setdefault("allow", [])
added = [r for r in rules if r not in allow]
if not added:
    print(f"  変更なし: {dst}")
    sys.exit(0)
if os.path.exists(dst):
    shutil.copy2(dst, f"{dst}.bak.{ts}")
    print(f"  バックアップ: {dst}.bak.{ts}")
allow.extend(added)
tmp = dst + ".tmp"
with open(tmp, "w", encoding="utf-8", newline="\n") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
os.replace(tmp, dst)
print(f"  更新: {dst}（追加: {', '.join(added)}）")
EOF
}

echo "[1/5] コマンド"
mkdir -p "$BIN"
for f in ask-gemini debate harness-new; do install -m 755 "$KIT/bin/$f" "$BIN/$f"; echo "  配置: $BIN/$f"; done

echo "[2/5] 役割とテンプレート（同名ファイルは更新、自分で足したファイルは残す）"
mkdir -p "$H/logs" "$H/roles" "$H/template"
cp -r "$KIT/roles/." "$H/roles/"
cp -r "$KIT/template/." "$H/template/"
echo "  配置: $H/roles, $H/template"

echo "[3/5] Claude Code"
mkdir -p "$HOME/.claude/agents"
a="$HOME/.claude/agents/gemini.md"
[[ -e "$a" ]] && ! cmp -s "$a" "$KIT/global/claude/agents/gemini.md" && cp "$a" "$a.bak.$TS" && echo "  バックアップ: $a.bak.$TS"
cp "$KIT/global/claude/agents/gemini.md" "$a"; echo "  配置: $a"
# 共通ルール → 環境別ルール → 手元だけのメモ（~/.harness/local.md。リポジトリには入れない。サーバー名などはここに書く）
parts=("$KIT/global/claude/CLAUDE.md")
[[ -f "$KIT/global/claude/env-$env.md" ]] && parts+=("$KIT/global/claude/env-$env.md")
[[ -f "$H/local.md" ]] && parts+=("$H/local.md") && echo "  手元メモを追加: $H/local.md"
upsert_block "$HOME/.claude/CLAUDE.md" "${parts[@]}"
merge_allow "$HOME/.claude/settings.json" "Bash(ask-gemini:*)" "Bash(debate:*)"

echo "[4/5] Gemini（Antigravity CLI）の共通ルール"
upsert_block "$HOME/.gemini/GEMINI.md" "$KIT/global/gemini/GEMINI.md"

echo "[5/5] Gemini（Antigravity CLI）の読み取り権限"
rules=()
if [[ -f "$KIT/global/gemini/agy-allow.txt" ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"; line="$(printf '%s' "$line" | tr -d '[:space:]')"
    [[ -z "$line" ]] && continue
    case "$line" in write_file*|command*|unsandboxed*|execute_url*) echo "  !! 書き込み・実行系は足しません: $line"; continue ;; esac
    rules+=("$line")
  done < "$KIT/global/gemini/agy-allow.txt"
fi
merge_allow "$HOME/.gemini/antigravity-cli/settings.json" ${rules[@]+"${rules[@]}"}

echo
echo "=== 動作チェック ==="
agy_found=0
if command -v agy >/dev/null; then agy_found=1
elif [[ "$env" == windows && -n "${LOCALAPPDATA:-}" && -x "$(cygpath -u "$LOCALAPPDATA")/agy/bin/agy.exe" ]]; then
  agy_found=1; echo "  ..  agy は入っているが、この端末の PATH には未反映（端末を開き直すと反映。ask-gemini は既定の場所から直接呼ぶので動く）"
fi
for c in claude git pdftoppm; do
  if command -v "$c" >/dev/null; then echo "  OK  $c"; else echo "  --  $c が見つかりません"; fi
done
(( agy_found )) && echo "  OK  agy" || echo "  !!  agy（Antigravity CLI）がありません。README の「セットアップ」の手順で入れる"
[[ -n "$PY" ]] && echo "  OK  $PY" || echo "  !!  Python がありません（tasks.json をフックで読めない・設定の自動追記ができない）"
command -v pdftoppm >/dev/null || echo "  !!  pdftoppm がないと PDF のページ画像を作れません（PDF 本体だけを渡す）。Linux: poppler-utils、Windows: TeX か poppler を入れる"
if [[ "$env" == server ]]; then
  command -v tmux >/dev/null && echo "  OK  tmux" || echo "  --  tmux がありません（SSH 切断対策。管理者に相談）"
fi
case ":$PATH:" in *":$BIN:"*) ;; *)
  if [[ "$env" == windows ]]; then echo "  !! $BIN が PATH にありません。~/.bashrc に export PATH=\"\$HOME/.local/bin:\$PATH\" を追加して Git Bash と Claude Code を開き直す"
  else echo "  !! $BIN が PATH にありません。~/.bashrc に export PATH=\"\$HOME/.local/bin:\$PATH\" を追加してください"; fi ;;
esac
echo
echo "完了。次: README の「初回の疎通確認」→ harness-new <プロジェクトのフォルダ>"
