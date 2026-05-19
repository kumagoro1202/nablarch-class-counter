# nablarch-class-counter

GitHub の [nablarch](https://github.com/nablarch) 組織配下の全リポジトリを対象に、
Java の型宣言数（クラス・インタフェース・enum・アノテーション・record）を集計する軽量ツールです。

## 目的

Nablarch のコードベース規模を再現可能な形で測定し、アーキテクチャ分析や可視化ツールの
ノード数見積もりに利用するためのデータを提供します。

## 前提条件

- `bash` (4.x 以降)
- `git`
- [`gh`](https://cli.github.com/) CLI（`gh auth login` 済み。`read:org` と `repo` スコープ必須）
- `find`, `grep`, `awk`, `xargs` (POSIX標準ツール)

Python・Node などの言語ランタイムは不要です。

## 使い方

```bash
# デフォルト作業ディレクトリ: /tmp/nablarch-classes
bash run.sh

# 明示的に作業ディレクトリを指定する場合
bash run.sh /path/to/workdir
```

スクリプトは以下を実行します。

1. `nablarch` 組織配下の公開リポジトリ一覧を取得する（`gh repo list` 経由）。
2. 各リポジトリを `<workdir>/repos/<name>` にシャロークローンする（並列数 最大4）。
   既存ディレクトリは再利用するため、増分実行が可能。
3. `src/main/java` （プロダクションコード）および `src/test/java` （テストコード）配下の
   型宣言を、行頭アンカーの grep パターンで集計する。
4. `output/` 配下に3種の成果物を生成する。
   - `class-count.csv` — リポジトリ別の生データ
   - `class-count.json` — 同データのJSON配列
   - `REPORT.md` — 人間可読のMarkdownサマリ（リポジトリ別テーブル・Top 10・可視化向け見積もり）

## カウント対象の型

各リポジトリの `src/main/java` 配下について、以下の宣言パターンをカウントします
（正規表現・行頭固定・大文字始まりの識別子）。

| 種別 | パターン (簡略) |
|------|-----------------|
| class | `[修飾子] class Xxx` |
| interface | `[修飾子] interface Xxx` |
| enum | `[修飾子] enum Xxx` |
| annotation | `[修飾子] @interface Xxx` |
| record | `[修飾子] record Xxx` |

`src/test/java` についても同じパターンを適用しますが、`total_test` カラムには
種別ごとの内訳を保持せず、テストクラス総数のみ記録します。

## 初回集計結果（2026-05時点）

| 指標 | 件数 |
|------|------|
| 対象リポジトリ数 (src/main/java を持つもの) | 92 / 118 |
| クラス | 2,249 |
| インタフェース | 265 |
| enum | 70 |
| アノテーション | 96 |
| record | 1 |
| **総計 (main)** | **2,681** |
| Javaファイル数 (main) | 2,396 |
| テストクラス数 | 3,391 |

上位リポジトリ:
1. nablarch-fw-web (218)
2. nablarch-workflow-tool (209)
3. nablarch-testing (196)
4. nablarch-core-jdbc (135)
5. nablarch-fw-web-tag (123)

詳細は [output/REPORT.md](output/REPORT.md) を参照してください。

## CSV スキーマ

```
repo,classes,interfaces,enums,annotations,records,total_main,java_files_main,total_test,java_files_test
```

各カラムの意味は [docs/data-schema.md](docs/data-schema.md) を参照してください。

## 既知の制限事項

- 内部クラス・ネストクラスはカウント対象外（行頭アンカーのトップレベル宣言のみ）。
- 匿名クラスはカウント対象外。
- `src/main/java` を持たないリポジトリは無言でスキップされる。
- 修飾子を複数行に分割している宣言は、若干過小カウントされる可能性がある。

## 再実行

クローン処理は冪等であり、既存リポジトリディレクトリはそのまま再利用されます。
完全な再クローンを行う場合は、作業ディレクトリを削除してください。

```bash
rm -rf /tmp/nablarch-classes
bash run.sh
```

## 将来連携

本ツールが生成する `class-count.csv` / `class-count.json` は、以下のような用途に活用できます。

- Nablarchフレームワークの構造可視化ツール（クラス依存グラフ等）のノード数見積もり
- リポジトリ規模の経時比較
- アーキテクチャ分析レポートのエビデンス

## ライセンス

MIT License — [LICENSE](LICENSE) を参照。
