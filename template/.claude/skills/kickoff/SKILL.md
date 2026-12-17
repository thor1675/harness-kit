---
name: kickoff
description: 新しい仕事や実験を始めるとき、brief → (Gemini調査) → 反論 → spec → tasks.json の順で計画を立てる。「計画して」「段取りを組んで」「新しく始める」で使う。
---
# kickoff：仕事を始める前の段取り

1. `docs/goal.md` を読み、今回の仕事がゴールのどこに効くかを1行で確認する。関係が薄ければ私に確認する
2. `work/brief.md` を埋める（不明点は「分かっていないこと」に書く）
3. 最新情報や先行研究が要るなら `cat work/brief.md | ask-gemini -r research -o work/research.md "この依頼書の調査項目を調べて"` で調査結果を保存する
4. 方針の案を3〜5行で作り、`ask-gemini -r devil "<方針案>"` で反論を1回もらう
5. 反論を踏まえて `work/spec.md` を書く。完成条件は判定できる形にし、「採用しなかった案と理由」に反論への回答を書く
6. `tasks.json` に分解して追記する（1タスク＝1回の作業、各タスクに done_when と owner）
7. `progress.md` の「次にやること」を更新し、計画を私に3〜5行で見せて承認を待つ

Gemini の呼び出しはこのスキル1回につき最大2回（調査1・反論1）。
