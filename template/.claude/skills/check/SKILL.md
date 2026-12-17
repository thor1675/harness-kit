---
name: check
description: タスクを done にする前の検品。done_when を実際に確かめ、必要なら Gemini レビューを通す。「検品して」「確認して」「終わった？」で使う。
---
# check：検品

1. 対象タスクの `done_when` を tasks.json から読む
2. 条件を**実際に確かめる**（テスト実行、スクリプト実行、出力ファイルを開く、数値を再計算する）。「たぶん大丈夫」で済ませない
3. 変更が大きい・研究の結論に関わるときは `git diff HEAD | ask-gemini -r review "done_when: <条件>"` を通す
4. 判定：
   - 満たした → status を `done`
   - 満たさない → status を `in_progress` のまま、足りないことを notes に書く
   - 確かめる手段がない → status を `review` にして、確認方法を私に聞く
5. 結果を progress.md に1〜3行で残す
