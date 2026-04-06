# wl

個人用の作業ログ CLI です。  
JSONL でログを保存し、一覧表示、工数集計、レポート出力、エクスポートができます。

## Features

- 作業ログの追加
- 日次・月次・期間の一覧表示
- 日次・月次・期間の工数集計
- 日次・月次・期間のレポート出力
- 条件による絞り込み
- `json` / `csv` / `markdown` 形式でのエクスポート

## Installation

実行ファイルに権限を付けて、PATH の通った場所から使います。

```sh
chmod +x ./src/wl
ln -sf /path/to/wl/src/wl ~/bin/wl
```

## Test

テストは `bats-core` を使います。

```sh
brew install bats-core
bats tests
```

## Configuration

設定ファイルは `~/.config/wl/config` です。

例:

```sh
WORKLOG_FILE="$HOME/var/log/wl.jsonl"
WORKLOG_CATEGORIES="開発,調査,会議"
WORKLOG_DEFAULT_CATEGORY="調査"
```

指定できる項目:

- `WORKLOG_FILE`
  保存する JSONL ファイルのフルパス
- `WORKLOG_CATEGORIES`
  カンマ区切りのカテゴリ一覧
- `WORKLOG_DEFAULT_CATEGORY`
  `wl add` でカテゴリ未指定時に選択される既定カテゴリ名。未指定の場合はカテゴリ一覧の最後

`WORKLOG_FILE` を指定しない場合の既定値は `$HOME/var/log/wl.jsonl` です。

## Usage

```sh
wl add <title> <minutes> [-c|--category 分類] [-r|--remark 備考]

wl list [date]
wl list month [yyyy-mm]
wl list range <from yyyy-mm-dd> <to yyyy-mm-dd>
wl list filter [-c|--category 分類] [-t|--title キーワード] [-f|--from yyyy-mm-dd] [-u|--to yyyy-mm-dd]

wl sum [date]
wl sum month [yyyy-mm]
wl sum range <from yyyy-mm-dd> <to yyyy-mm-dd>

wl report [date]
wl report month [yyyy-mm]
wl report range <from yyyy-mm-dd> <to yyyy-mm-dd>

wl export <json|csv|markdown|md> [date]
wl export month <json|csv|markdown|md> [yyyy-mm]
wl export range <json|csv|markdown|md> <from yyyy-mm-dd> <to yyyy-mm-dd>
```

## Examples

```sh
wl add "API 実装" 30
wl add "要件調査" 45 -c 調査 -r "顧客確認"

wl list
wl list month 2026-04
wl list range 2026-04-01 2026-04-15
wl list filter -c 調査 -t 要件

wl sum
wl sum month 2026-04
wl sum range 2026-04-01 2026-04-15

wl report
wl report month 2026-04

wl export md 2026-04-05
wl export month csv 2026-04
wl export range json 2026-04-01 2026-04-15
```

## Data Format

ログは JSONL で保存します。1 行が 1 レコードです。

例:

```json
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"API 実装","category":"開発","remark":""}
```

主な項目:

- `id`
  `YYYYMMDD-###` 形式の一意 ID
- `date`
  `yyyy-mm-dd`
- `minutes`
  作業時間
- `title`
  作業タイトル
- `category`
  カテゴリ
- `remark`
  補足メモ
