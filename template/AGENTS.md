# AGENTS.md — このプロジェクトの地図

> Claude Code（CLAUDE.md から読み込み）と Gemini（Antigravity CLI が標準で読む）の**両方が最初に読む共通の正本**。
> ここは目次。詳細は docs/ に置き、ここには長く書かない（100行以内を保つ）。

## 1. ゴール
- 何を達成するか・完成条件 → `docs/goal.md`（**作業前に必ず読む**）

## 2. 正本の場所（どれが最新の真実か）
| 種類 | 場所 |
|---|---|
| ゴール・完成条件 | `docs/goal.md` |
| 構成・設計判断 | `docs/architecture.md` |
| 書き方のルール | `docs/conventions.md` |
| 権限・やってはいけないこと | `docs/safety.md` |
| タスク一覧と状態 | `tasks.json` |
| 進捗ログ・次にやること | `progress.md` |
| 引き継ぎ資料 | `work/`（brief → research → spec）、Gemini の回答は `work/gemini/` |

## 3. 役割分担
- **Claude（統括・実装）**：計画、タスク分解、コード実装、実行、最終判断、記録の更新
- **Gemini（調査・長文・レビュー）**：Web検索での最新情報、論文・大量ファイルの通読、PDF/画像の読み取り、別モデル視点の反論とレビュー
- 仕事の引き継ぎは**ファイルで行う**（`work/` に書いて、相手はそれを読む）。議論させたいときだけ `debate` を使い、結論は spec か progress に書き写す

## 4. 作業の流れ
1. `progress.md` の「次にやること」と `tasks.json` を読む
2. 新しい仕事なら `work/brief.md` を書く → 調査が要れば Gemini に `work/research.md` を作らせる → `work/spec.md` に完成条件つきの仕様
3. `tasks.json` に分解（1タスク＝1回の作業で終わる大きさ、各タスクに `done_when`）
4. 実装 → **検品**（`done_when` を実際に確認。重要な変更は Gemini レビュー）
5. `tasks.json` の status と `progress.md` を更新して終わる

## 5. 共通ルール
- 推測で埋めない。分からないことは `progress.md` の「未解決」に書く
- 失敗したら「もっと頑張る」ではなく、足りない情報・道具・確認手段を特定して docs に足す
- 秘密情報（.env、APIキー、社外秘の実務データ）は読まない・出力しない
