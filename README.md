# わたしの頁と、小さな猫の道具

相棒（Claude Code）に言葉で頼んで作った、一枚の頁と、Mac で動く小さな道具です。

頁はここで見られます：https://kehorikawa.github.io/my-page/

## フォルダとファイル

```
my-page/
├── README.md              この説明
├── index.html             わたしの頁（神戸の天気、覚え書き、歩く猫）
├── AGENTS.md              相棒（Claude）への決まり
├── .claude/settings.json  消す・送るの前に確認を出す設定
├── .gitignore             公開しない物の一覧
└── tools/
    ├── memo.py            メモを一行足す
    ├── neko/              水の猫（メニューバー）
    ├── pomodoro/          作業25分・休み5分の窓
    └── yotei/             予定の猫（画面の右下）
```

`neko`・`pomodoro`・`yotei` の中は、どれも同じ形です。

- `main.swift`：道具の中身
- `.sh` のファイル：動かす・止める・確かめる

## 道具

| 道具 | すること |
|---|---|
| 水の猫 | 1時間ごとに「水を飲もう」、21:00〜23:00 は10分ごとに「そろそろパソコンとスマホを閉じる時間だよ」と知らせる |
| 作業と休みの窓 | 25分の作業と5分の休みを数える。休みには猫が伸びをする |
| 予定の猫 | 次の予定の名前と、始まるまでの時間を出す。Mac のカレンダーに入れた Google の予定を読む（読むだけ） |
| memo.py | `memo.md` に、今日の日付つきで一行足す |

## 動かし方

要る物：macOS 14 以降と、開発の土台（`xcode-select --install`）。`memo.py` には Python 3。

`my-page` の中で打ちます。

| | 動かす | 止める |
|---|---|---|
| 水の猫 | `sh tools/neko/neko.sh start` | `sh tools/neko/neko.sh stop` |
| 作業と休みの窓 | `sh tools/pomodoro/pomodoro.sh start` | `sh tools/pomodoro/pomodoro.sh stop` |
| 予定の猫 | `sh tools/yotei/yotei.sh start` | `sh tools/yotei/yotei.sh stop` |

- `start` を `check` にすると、ちゃんと動くかを確かめます。
- はじめて動かす時は、組み立てに少し時間がかかります。その時にできる `tools/cache`（約200MB）は、後で消しても動きます。
- Mac を再起動すると止まります。また `start` してください。

メモを足す：

```
python3 tools/memo.py "ここに文を書く"
```

## 天気について

頁の天気は [Open-Meteo](https://open-meteo.com/) から、頁を開くたびに取っています。
