"""一行の文を、今日の日付つきで memo.md の末尾に足す道具。

使い方:
  python3 tools/memo.py 文
  python tools\\memo.py 文   (Windows)
"""

import sys
from datetime import date
from pathlib import Path

# どこから実行しても、tools の一つ上にある memo.md に書く
MEMO = Path(__file__).resolve().parent.parent / "memo.md"


def main():
    # 空白で分かれた文はつなぎ、改行は空白にして必ず一行にする
    text = " ".join(" ".join(sys.argv[1:]).splitlines()).strip()
    if not text:
        sys.exit("文を書いてください。例: python3 tools/memo.py 今日は晴れ")

    line = f"- {date.today().isoformat()} {text}\n"

    # 末尾に改行がないときは、前の行とくっつかないように改行を足す
    if MEMO.exists():
        old = MEMO.read_bytes()
        if old and not old.endswith(b"\n"):
            line = "\n" + line

    with MEMO.open("a", encoding="utf-8") as f:
        f.write(line)
    print("memo.md に足しました:", line.strip())


if __name__ == "__main__":
    main()
