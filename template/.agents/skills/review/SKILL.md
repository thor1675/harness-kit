---
name: review
description: 直近の変更を tasks.json の done_when と照らしてレビューする。「レビューして」で使う。
---
1. tasks.json から status が in_progress / review のタスクと done_when を読む
2. progress.md の直近のエントリを読む
3. `git diff HEAD` の出力を読む（実行できなければ、そう報告する）
4. done_when を満たしているかをタスクごとに判定し、「直すべき問題（重要度順）」「好みの問題」「確認できなかったこと」に分けて返す

ファイルは編集しない。
