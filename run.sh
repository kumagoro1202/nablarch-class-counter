#!/bin/bash
# Nablarchクラス数集計ツール
# GitHubのnablarch組織配下の全リポジトリを対象に、Java型宣言数を集計する。
# 出力: output/配下に CSV / JSON / Markdownレポート を生成。

set -euo pipefail

WORKDIR="${1:-/tmp/nablarch-classes}"
REPOS_DIR="$WORKDIR/repos"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/output"
mkdir -p "$REPOS_DIR" "$OUT_DIR"

# 依存ツールチェック
if ! command -v gh >/dev/null 2>&1; then
  echo "ERROR: gh CLI が必要です。" >&2
  exit 1
fi
if ! gh auth status >/dev/null 2>&1; then
  echo "ERROR: gh 認証が未設定です。先に 'gh auth login' を実行してください。" >&2
  exit 1
fi

echo "[1/4] nablarch組織のリポジトリ一覧を取得中..."
gh repo list nablarch --limit 200 --json name --jq '.[].name' \
  > "$WORKDIR/repos.txt"
REPO_COUNT=$(wc -l < "$WORKDIR/repos.txt")
echo "  対象リポジトリ数: $REPO_COUNT"

echo "[2/4] リポジトリをシャロークローン中 (並列=4, 既存ディレクトリはスキップ)..."
cat "$WORKDIR/repos.txt" | xargs -I{} -P 4 bash -c '
  target="'"$REPOS_DIR"'/{}"
  if [ ! -d "$target" ]; then
    gh repo clone "nablarch/{}" "$target" -- --depth 1 --quiet 2>/dev/null || true
  fi
'

echo "[3/4] クラス数を集計中..."
CSV="$OUT_DIR/class-count.csv"
echo "repo,classes,interfaces,enums,annotations,records,total_main,java_files_main,total_test,java_files_test" \
  > "$CSV"

# 正規表現パターン (行頭・修飾子・大文字始まりの識別子)
PAT_CLASS='^[[:space:]]*(public[[:space:]]+|protected[[:space:]]+|private[[:space:]]+)?(static[[:space:]]+)?(final[[:space:]]+|abstract[[:space:]]+)?class[[:space:]]+[A-Z]'
PAT_IFACE='^[[:space:]]*(public[[:space:]]+|protected[[:space:]]+|private[[:space:]]+)?(static[[:space:]]+)?interface[[:space:]]+[A-Z]'
PAT_ENUM='^[[:space:]]*(public[[:space:]]+|protected[[:space:]]+|private[[:space:]]+)?(static[[:space:]]+)?enum[[:space:]]+[A-Z]'
PAT_ANNO='^[[:space:]]*(public[[:space:]]+|protected[[:space:]]+|private[[:space:]]+)?@interface[[:space:]]+[A-Z]'
PAT_RECORD='^[[:space:]]*(public[[:space:]]+|protected[[:space:]]+|private[[:space:]]+)?(static[[:space:]]+)?record[[:space:]]+[A-Z]'

# 指定ディレクトリ配下の.javaファイルからパターンに一致する行数をカウント
count_in_dir() {
  local dir="$1" pat="$2" n
  if [ -d "$dir" ]; then
    # set -e 下でも grep の no-match (exit 1) を許容する
    n=$(grep -rE "$pat" "$dir" --include='*.java' 2>/dev/null | wc -l || true)
    echo "${n:-0}"
  else
    echo 0
  fi
}

# 指定ディレクトリ配下の.javaファイル数をカウント
count_files() {
  local dir="$1" n
  if [ -d "$dir" ]; then
    n=$(find "$dir" -name '*.java' 2>/dev/null | wc -l || true)
    echo "${n:-0}"
  else
    echo 0
  fi
}

for repo_dir in "$REPOS_DIR"/*/; do
  [ -d "$repo_dir" ] || continue
  repo=$(basename "$repo_dir")
  src="$repo_dir/src/main/java"
  tst="$repo_dir/src/test/java"

  [ -d "$src" ] || continue

  classes=$(count_in_dir "$src" "$PAT_CLASS")
  interfaces=$(count_in_dir "$src" "$PAT_IFACE")
  enums=$(count_in_dir "$src" "$PAT_ENUM")
  annos=$(count_in_dir "$src" "$PAT_ANNO")
  records=$(count_in_dir "$src" "$PAT_RECORD")
  total=$((classes + interfaces + enums + annos + records))
  files=$(count_files "$src")

  tst_classes=$(count_in_dir "$tst" "$PAT_CLASS")
  tst_files=$(count_files "$tst")

  echo "$repo,$classes,$interfaces,$enums,$annos,$records,$total,$files,$tst_classes,$tst_files" \
    >> "$CSV"
done

echo "[4/4] JSONおよびMarkdownレポートを生成中..."

# CSV -> JSON (awk)
JSON="$OUT_DIR/class-count.json"
awk -F',' '
  NR==1 {
    for (i=1; i<=NF; i++) headers[i]=$i
    print "["
    next
  }
  {
    if (NR > 2) print ","
    printf "  {"
    for (i=1; i<=NF; i++) {
      if (i > 1) printf ", "
      if (i == 1) {
        printf "\"%s\": \"%s\"", headers[i], $i
      } else {
        printf "\"%s\": %s", headers[i], $i
      }
    }
    printf "}"
  }
  END { print ""; print "]" }
' "$CSV" > "$JSON"

# CSV -> Markdownレポート
REPORT="$OUT_DIR/REPORT.md"
{
  echo "# Nablarchクラス数集計レポート"
  echo ""
  echo "\`run.sh\` により nablarch GitHub organization に対して生成されました。"
  echo ""
  echo "## サマリ"
  echo ""
  awk -F',' '
    NR>1 {
      repos++
      c+=$2; i+=$3; e+=$4; a+=$5; r+=$6; t+=$7; f+=$8; tt+=$9; tf+=$10
    }
    END {
      printf "- src/main/java を持つリポジトリ数: %d\n", repos
      printf "- クラス合計: %d\n", c
      printf "- インタフェース合計: %d\n", i
      printf "- enum合計: %d\n", e
      printf "- アノテーション合計: %d\n", a
      printf "- record合計: %d\n", r
      printf "- 総計 (main): %d\n", t
      printf "- Javaファイル数 (main): %d\n", f
      printf "- テストクラス数: %d\n", tt
      printf "- Javaファイル数 (test): %d\n", tf
    }
  ' "$CSV"
  echo ""
  echo "## リポジトリ別内訳"
  echo ""
  echo "| Repository | Classes | Interfaces | Enums | Annotations | Records | Total (main) | Java files (main) | Test classes | Java files (test) |"
  echo "|------------|--------:|-----------:|------:|------------:|--------:|-------------:|------------------:|-------------:|------------------:|"
  awk -F',' 'NR>1 {
    printf "| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n", $1,$2,$3,$4,$5,$6,$7,$8,$9,$10
  }' "$CSV" | sort -t'|' -k8 -n -r
  echo ""
  echo "## total_main 上位10リポジトリ"
  echo ""
  echo "| Rank | Repository | total_main |"
  echo "|-----:|------------|----------:|"
  awk -F',' 'NR>1 {print $7","$1}' "$CSV" | sort -t',' -k1 -n -r | head -10 | awk -F',' '{ printf "| %d | %s | %s |\n", NR, $2, $1 }'
  echo ""
  echo "## 可視化向けノード数の見積もり"
  echo ""
  awk -F',' '
    NR>1 { total_main += $7; classes += $2; interfaces += $3 }
    END {
      printf "- 全種別 (classes + interfaces + enums + annotations + records, mainのみ): **%d ノード**\n", total_main
      printf "- クラスのみ (main): **%d ノード**\n", classes
      printf "- クラス + インタフェース (main): **%d ノード**\n", classes + interfaces
    }
  ' "$CSV"
  echo ""
  echo "_注: ネストクラス・匿名クラスは行単位の正規表現ではカウントしません。_"
} > "$REPORT"

echo "完了。"
echo "  CSV:    $CSV"
echo "  JSON:   $JSON"
echo "  REPORT: $REPORT"
