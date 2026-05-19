# 出力データスキーマ仕様

`run.sh` が生成する3つの出力ファイル (`output/` 配下) のデータスキーマを定義します。

将来的に Nablarch クラス可視化ツール等の外部システムから参照される可能性があるため、
本仕様はバージョニング対象とします。

---

## class-count.csv

リポジトリ単位の集計結果を持つ CSV ファイル。

### 列定義

| カラム名 | 型 | 説明 |
|----------|-----|------|
| `repo` | string | リポジトリ名（nablarch 組織配下のリポジトリ短縮名） |
| `classes` | integer | `src/main/java` 配下の `class` 宣言数 |
| `interfaces` | integer | `src/main/java` 配下の `interface` 宣言数 |
| `enums` | integer | `src/main/java` 配下の `enum` 宣言数 |
| `annotations` | integer | `src/main/java` 配下の `@interface` 宣言数 |
| `records` | integer | `src/main/java` 配下の `record` 宣言数 |
| `total_main` | integer | 上記5種の総和（main側の総型宣言数） |
| `java_files_main` | integer | `src/main/java` 配下の `.java` ファイル数 |
| `total_test` | integer | `src/test/java` 配下の `class` 宣言数（テストクラス数） |
| `java_files_test` | integer | `src/test/java` 配下の `.java` ファイル数 |

### 例

```csv
repo,classes,interfaces,enums,annotations,records,total_main,java_files_main,total_test,java_files_test
nablarch-fw-web,188,18,5,7,0,218,171,229,165
nablarch-core-jdbc,109,22,1,3,0,135,104,153,82
```

### 注意事項

- `src/main/java` を持たないリポジトリは行に含まれない。
- ヘッダー行 (NR==1) は固定。下流ツールはヘッダーで列順を判定すること。
- 数値カラムはすべて非負整数。

---

## class-count.json

`class-count.csv` と同内容を JSON 配列形式で表現したファイル。

### 構造

```json
[
  {
    "repo": "nablarch-fw-web",
    "classes": 188,
    "interfaces": 18,
    "enums": 5,
    "annotations": 7,
    "records": 0,
    "total_main": 218,
    "java_files_main": 171,
    "total_test": 229,
    "java_files_test": 165
  },
  ...
]
```

### フィールド定義

CSV と同じ。フィールド名は CSV のカラム名と一致する。
`repo` のみ文字列、それ以外はすべて数値（integer）。

### 注意事項

- 配列の順序は CSV の出力順（リポジトリディレクトリ名の昇順）に従う。
- 全リポジトリが `src/main/java` を持つわけではない（集計対象外のリポジトリはJSONに現れない）。

---

## REPORT.md

人間可読の Markdown サマリレポート。以下のセクションで構成される。

| セクション | 内容 |
|------------|------|
| サマリ | 集計対象リポジトリ数・各種別の総和・Javaファイル数 |
| リポジトリ別内訳 | 全リポジトリの集計データを `total_main` 降順で並べたテーブル |
| total_main 上位10リポジトリ | Top 10 ランキング |
| 可視化向けノード数の見積もり | クラス可視化ツール等向けのノード数推定 |

### 注意事項

- Markdown の構造は再現可能だが、文言・小数表示の桁などは将来変更の可能性がある。
- 機械処理目的では `class-count.csv` または `class-count.json` を利用すること。

---

## 将来連携の想定

本ツールが生成するデータは、以下のような外部ツールから参照される想定。

- Nablarch クラス可視化ツール（依存グラフ・ノードクラスタリング）
- アーキテクチャ規模の経時推移分析
- リポジトリ規模の他フレームワーク比較

外部ツールから参照する場合は `class-count.json` を一次データとして用いることを推奨する。
CSV はシェル・表計算ソフトとの相性が良いが、エスケープ規則がシンプルなため
リポジトリ名にカンマが含まれる将来の異常系では破綻する可能性がある（現状の nablarch 組織では
そのようなリポジトリは存在しない）。
