# harness-kit — Claude Code × Gemini の自分用ハーネス

ハーネス設計の8部品を、Claude（統括・実装）と Gemini（調査・長文・レビュー・目視確認）の2モデル体制で動かすための一式。
**Windows PC（Git Bash）と Linux の共有 GPU サーバー（研究室のサーバーなど）の両方で、同じ使い方で動く。**

> **Gemini 側は Antigravity CLI（コマンド名 `agy`）を使う。**
> 従来の Gemini CLI（`gemini`）は 2026年6月18日から Google AI Pro / Ultra などの個人アカウントでは動かなくなった（有料 API キーと Code Assist Standard / Enterprise は継続）。
> 出典: https://developers.googleblog.com/en/an-important-update-transitioning-gemini-cli-to-antigravity-cli/

## 8部品とファイルの対応
| 部品 | このキットでの実体 |
|---|---|
| ゴール | `docs/goal.md`（完成条件をチェックできる形で） |
| 情報の地図 | `AGENTS.md`（目次だけ。Claude も Gemini も最初に読む） |
| 作業の分解 | `tasks.json`（各タスクに `done_when`）、`/kickoff` スキル |
| 役割分担 | Claude＝統括・実装 / Gemini＝調査・長文・レビュー・目視確認（`roles/`、`gemini` サブエージェント） |
| 道具 | `ask-gemini`（`-f` で画像・PDF を見せる）、`debate`、Gemini 側スキル `catchup` `review`（`.agents/skills/`） |
| 検品 | `/check` スキル、Stop フック、`ask-gemini -r review`、`ask-gemini -r look` |
| 記録 | `progress.md`、`work/`（brief → research → spec）、`work/gemini/<日時>-<役割>/` に Gemini への依頼文と回答 |
| 安全柵 | `docs/safety.md`、`.claude/settings.json` の allow / deny、agy に毎回 deny ルール（書き込み・コマンド実行など）を渡す |

## セットアップ

### Windows PC
PowerShell で（管理者でなくてよい）：
```powershell
irm https://antigravity.google/cli/install.ps1 | iex    # agy を %LOCALAPPDATA%\agy\bin に入れる
agy                                                       # 1回起動してブラウザでログイン（headless 実行はこの認証を使う）。終わったら /exit
```
Git Bash で：
```bash
git clone https://github.com/<you>/harness-kit.git && cd harness-kit && ./install.sh   # 自動で「windows」と判定される
```
- 前提：Git for Windows（Git Bash）、Claude Code、Python（`python`）。PDF の画像化に pdftoppm（TeX に同梱されているもの）
- jq と tmux は不要（フックは Python で動く）
- インストール後は Claude Code を開き直す（`~/.claude/CLAUDE.md` とサブエージェントを読み直させるため）

### Linux の共有 GPU サーバー（root ではなく一般ユーザーで）
```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash   # agy を ~/.local/bin に入れる
agy        # 1回起動してログイン。SSH 越しならブラウザの URL を手元で開く
git clone https://github.com/<you>/harness-kit.git && cd harness-kit && ./install.sh   # nvidia-smi があるので「server」と判定される
```
- 前提：Claude Code、Python 3、git。PDF の画像化に pdftoppm（`poppler-utils`。なければ PDF 本体だけを渡す）
- sudo は使わない。足りないものは管理者に相談する
- キーチェーンのエラー（`secret keyring is locked`）が出たら `export $(dbus-launch)` を試す（公式のトラブルシューティング）

### 共通：プロジェクトに配置
```bash
harness-new ~/research/<プロジェクト名>    # 既存リポジトリでも可。既存ファイルは上書きせず、飛ばしたものを一覧表示する
```
判定を変えたいときは `./install.sh --env windows|server|linux`。

サーバー名など、公開したくない自分の環境のメモは `~/.harness/local.md` に書く。install.sh が `~/.claude/CLAUDE.md` のブロックの末尾に足す（リポジトリには入らない）。

## 初回の疎通確認（環境ごとに必ずやる）
```bash
ask-gemini "1+1は？"                                              # ① 動くか（未ログインなら authentication required で止まる）
echo "りんごは赤い" | ask-gemini -r read "資料の内容を一言で"          # ② テキスト資料を渡せるか
python tests/make_samples.py /tmp/smoke && cd /tmp/smoke                # 中身がランダムなテスト画像・PDF を作る（正解は answer.txt）
ask-gemini -r look -f sample.png "図形の形と色、書かれている文字列を正確に"   # ③ 画像を本当に見ているか
ask-gemini -r look -f sample.pdf "2ページ目の棒グラフの各棒の値と、レイアウト上の問題"  # ④ PDF（ページ画像）を見ているか
ask-gemini -r research "今日の日付と、今週のAI関連ニュースを1つ出典つきで" # ⑤ Web 調査できるか
```
- 記録は `work/gemini/<日時>-<役割>/`（ハーネス外は `~/.harness/logs/`）。`prompt.md` が送った依頼文、`answer.md` が回答、`stderr.log` が agy の診断メッセージ
- ③④は `answer.txt` と突き合わせる。中身が合わない・「見られなかった」と返る場合は `stderr.log` を確認する
- Windows（agy 1.5.16）では①〜⑤すべて通過を確認済み（2026-11-25）。③はランダムな文字列まで正確、④は棒の値・仕込んだ重なりに加えて、はみ出しと凡例の色の不一致も指摘した
- ページ本文の直接取得までさせたい場合だけ、`global/gemini/agy-allow.txt` に読み取り系ルール（例 `read_url(arxiv.org)`）をドメイン単位で足して `./install.sh` を再実行する（書式は https://antigravity.google/docs/cli/headless/ ）
- `--dangerously-skip-permissions` や `--mode auto` は使わない（Gemini がファイルを書き換え、コマンドを実行できるようになる）

## 毎日の使い方
```bash
cd ~/research/<プロジェクト名>
tmux new -A -s work     # サーバーでは SSH が切れても続くように tmux の中で（Windows では不要）
claude
```
1. 起動すると SessionStart フックが「次にやること」と進行中タスクを自動で読み込む
2. 新しい仕事は `/kickoff` → brief・spec・tasks.json ができる（途中で Gemini が調査と反論を担当）
3. 実装させる → `/check` で done_when を実際に確認
4. 終わるときは `/handoff`。忘れても、progress.md が30分以上更新されておらず、その後に変更されたファイルがあれば Stop フックが1回止めて更新を促す

単発で Gemini を使う（長いテキストは引数ではなく標準入力、画像・PDF は `-f`）：
```bash
ask-gemini -r research "Vision Transformer の少数データ学習の先行研究"
cat papers/*.txt | ask-gemini -r read "手法と評価データを表にして"
ask-gemini -r read -f paper.pdf "図3の読み取りと、本文の主張との食い違い"
ask-gemini -r look -f slides.pdf "文字のはみ出し・重なり・図と本文の食い違い"
ask-gemini -r look -f fig1.png -f fig2.png "2枚の図で軸と凡例の書き方がそろっているか"
git diff HEAD | ask-gemini -r review "done_when: 3 シード平均で精度 93% ± 0.5% を再現する"
cat work/spec.md | ask-gemini -r devil "この実験計画に反論して"
debate -n 2 "データ拡張で精度が上がらない原因の仮説と切り分け実験"
```
Claude に頼むときは「Gemini に見てもらって」「Gemini に調べさせて」でよい（`gemini` サブエージェントか `ask-gemini` を使う）。
Gemini 側から状況を見たいときは、プロジェクトで `agy` を起動して「状況を教えて」（catchup）や「レビューして」（review）。

## Gemini に渡してよいもの
`ask-gemini` は **確認なしで実行できる**（`~/.claude/settings.json` の allow に入る）。その代わり、Claude は次のルールで渡す中身を判断する（`~/.claude/CLAUDE.md` に書き込まれる）：
- 公開情報・自作のコードや図・自分の研究の下書き → Claude の判断で渡してよい
- 実務（仕事・クライアント）のデータ、未公開の共同研究データ、個人情報、秘密情報 → **「Gemini に渡して」と明示したときだけ**渡す。迷ったら Claude が聞く

## 利用上限の目安（サブスクの枠を消費する）
| 操作 | Claude | Gemini |
|---|---|---|
| `ask-gemini` 1回 | 0 | 1（画像・PDF のページ数が多いほど重い） |
| `/kickoff` 1回 | 通常の作業分 | 最大2 |
| `debate -n 2` | 3 | 2（毎回それまでの全文を渡す） |
| 自動レビュー（既定オフ） | 0 | Stop フックが止めるたびに1 |

## 調整するところ
- **自動レビュー**：`export HARNESS_AUTO_REVIEW=1`。枠を食うので最初はオフ
- **Stop フックが止めるまでの時間**：`export HARNESS_PROGRESS_STALE_MIN=30`（分）
- **モデル固定**：`export GEMINI_MODEL=<agy models で出る名前>`
- **PDF のページ画像**：`ASK_GEMINI_PDF_PAGES`（最大ページ数、既定 30、0 で画像化しない）、`ASK_GEMINI_PDF_DPI`（既定 110）
- **従来の Gemini CLI を使う**（API キーや Code Assist ライセンスがある場合）：`export HARNESS_GEMINI_BIN=gemini`
- **役割の追加**：`~/.harness/roles/<名前>.md` を置けば `ask-gemini -r <名前>`（install.sh を再実行しても消えない）
- **権限**：慣れたコマンドを `.claude/settings.json` の allow に足していく（`docs/safety.md` のレベル表も更新）
- **テンプレの改良**：このフォルダの `template/` を直して `./install.sh` を再実行（使っている環境すべてで）

## 育て方（ここが一番効く）
同じ失敗が2回起きたら、プロンプトで叱るのではなく**ハーネスに足す**：
- 知らなかった → `docs/` に書いて `AGENTS.md` の表から辿れるようにする
- 確認しなかった → `done_when` を具体化する／`/check` に手順を足す
- やってはいけないことをした → `.claude/settings.json` の deny に足す

## 仕組みと注意
- **Gemini の作業場所**：`ask-gemini` は呼び出しごとに作業フォルダを作り、添付をそこへコピーして、そこを agy のワークスペースにして実行する。agy は作業フォルダの外を読めない
- **Gemini による書き換え**：agy の `--mode` に「承認制」の値は無い（accept-edits / auto / plan のみ）。そこで `ask-gemini` はその回だけの設定（`--settings`）で `write_file(*)` `command(*)` などの deny を渡す。deny はどのモードより優先され、agy 1.5.16 で書き込みとコマンドが拒否されることを確認済み。`--dangerously-skip-permissions` を足すと、この前提は崩れる
- **Web 調査**：`-r research` は Gemini の Google 検索で動く（agy 1.5.16 で確認）。ページ本文の直接取得（`read_url`）は許可していないので、要点の裏取りは Claude 側で出典 URL を開いて行う
- **対話で agy を使うとき**：既定は auto モード（編集と「安全とみなされた」コマンドを自動承認）。勝手に書き換えさせたくなければ Shift+Tab か `/config` の Agent Mode で切り替える
- **外部送信**：`ask-gemini` に渡した差分・論文・画像・資料は Google に送られる
- **deny は完全ではない**：書かれたとおりの一致なので言い換えは通る。root では動かさない
- **インストールが触る場所**：`~/.claude/CLAUDE.md` と `~/.gemini/GEMINI.md` には目印（`harness-kit:begin/end`）つきのブロックを追記するだけで、既存の内容は残す。`~/.claude/settings.json` と `~/.gemini/antigravity-cli/settings.json` は `permissions.allow` に項目を足すだけ。どれも変更時はバックアップ（`.bak.<日時>`）を作る
- **Windows 固有**：Claude Code のフックと Bash は Git Bash で動く。引数の長さ上限（約3万字）を避けるため、8KB を超える資料はファイルにして渡す
- CLI の仕様は変わる。動かないときは `claude --help`、`agy --help` と公式ドキュメントで確認する
- `examples/cifar-baseline/` は記入例。数値や条件は仮なので自分で書き換える
