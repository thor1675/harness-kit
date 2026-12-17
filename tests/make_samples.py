"""疎通確認用の画像と PDF を作る（中身は毎回ランダムなので、Gemini が見ずに当てることはできない）

使い方: python tests/make_samples.py <出力フォルダ>
出力:   sample.png, sample.pdf, answer.txt（正解。Gemini には渡さない）
"""
import random
import string
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages

out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
out.mkdir(parents=True, exist_ok=True)
rng = random.Random()

# 画像：左に図形、右に合言葉
shape = rng.choice(["circle", "triangle", "square"])
color = rng.choice(["red", "green", "blue", "orange", "purple"])
word = "".join(rng.choices(string.ascii_uppercase, k=5)) + "-" + str(rng.randint(10, 99))

fig, ax = plt.subplots(figsize=(6, 3))
ax.set_xlim(0, 10)
ax.set_ylim(0, 5)
ax.axis("off")
if shape == "circle":
    ax.add_patch(plt.Circle((2.5, 2.5), 1.5, color=color))
elif shape == "triangle":
    ax.add_patch(plt.Polygon([(1, 1), (4, 1), (2.5, 4)], color=color))
else:
    ax.add_patch(plt.Rectangle((1, 1), 3, 3, color=color))
ax.text(5.5, 2.3, word, fontsize=28, family="monospace")
fig.savefig(out / "sample.png", dpi=100)
plt.close(fig)

# PDF：1ページ目は表紙、2ページ目は棒グラフ（凡例に注釈がわざと重なっている）
labels = ["A", "B", "C"]
values = [rng.randint(1, 9) for _ in labels]
tallest = labels[values.index(max(values))]
with PdfPages(out / "sample.pdf") as pdf:
    fig = plt.figure(figsize=(6, 4))
    fig.text(0.5, 0.5, "Harness smoke test", ha="center", fontsize=24)
    pdf.savefig(fig)
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(6, 4))
    ax.bar(labels, values, color=["tab:blue", "tab:orange", "tab:green"], label="score")
    ax.legend(loc="upper right")
    ax.set_ylim(0, 10)
    ax.text(2.15, 9.2, "NOTE OVERLAP", fontsize=14, color="red",
            bbox=dict(facecolor="yellow", alpha=0.9))
    ax.set_title("Scores")
    pdf.savefig(fig)
    plt.close(fig)

(out / "answer.txt").write_text(
    f"画像: {color} の {shape}、文字列 {word}\n"
    f"PDF 2ページ目: 棒グラフ A={values[0]} B={values[1]} C={values[2]}（最大は {tallest}）、"
    f"右上で黄色の注釈 NOTE OVERLAP が凡例に重なっている\n",
    encoding="utf-8",
)
print(f"作成: {out}（正解は answer.txt）")
