#!/usr/bin/env bash
# yifan-harness-skill 入口安装、核对与卸载（macOS / Linux，兼容 macOS 默认 Bash 3.2）。
#
# 用法：
#   bash ./scripts/install.sh
#   bash ./scripts/install.sh --check
#   bash ./scripts/install.sh --target-dir "$HOME/.agents/skills/yifan-harness-skill"
#   bash ./scripts/install.sh --uninstall
#
# 做的事：把入口目录镜像到宿主扫描根；把入口 SKILL.md 里的 <GROUP_ROOT> 换成仓库实际路径并转为
# POSIX 斜杠；检查旧入口目录（yifan-harness、academic-superpowers）残留。只复制入口，不动技能本体。
#
# --check 只读核对，不写文件：一致返回 0，漂移返回 1，仓库入口缺失返回 2。
# 它识别四类漂移：入口未安装、未做占位符替换（入口来自链接或直接复制）、仓库已改或搬家、旧入口目录残留。

set -euo pipefail

TARGET_DIR="${HOME}/.agents/skills/yifan-harness-skill"
MODE="install"

usage() {
  cat <<'EOF'
用法：
  bash ./scripts/install.sh [选项]

选项：
  -t, --target-dir <目录>   改安装位置，默认 ~/.agents/skills/yifan-harness-skill
  --check                   只读核对入口与仓库是否一致（一致 0 / 漂移 1 / 仓库入口缺失 2）
  --uninstall               卸载入口
  -h, --help                显示帮助
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -t|--target-dir)
      if [ "$#" -lt 2 ] || [ -z "$2" ]; then
        echo "[FAIL] --target-dir 需要提供目录参数"
        exit 2
      fi
      TARGET_DIR="$2"
      shift 2
      ;;
    --target-dir=*)
      TARGET_DIR="${1#*=}"
      if [ -z "$TARGET_DIR" ]; then
        echo "[FAIL] --target-dir 不能为空"
        exit 2
      fi
      shift
      ;;
    --check)
      if [ "$MODE" = "uninstall" ]; then
        echo "[FAIL] --check 与 --uninstall 不能同时使用"
        exit 2
      fi
      MODE="check"
      shift
      ;;
    --uninstall)
      if [ "$MODE" = "check" ]; then
        echo "[FAIL] --check 与 --uninstall 不能同时使用"
        exit 2
      fi
      MODE="uninstall"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[FAIL] 未知参数: $1"
      usage
      exit 2
      ;;
  esac
done

# 规范化任意路径（目标尚不存在时向上追溯到最近已存在祖先目录）
resolve_path() {
  local raw="$1"
  # 展开前导 ~
  case "$raw" in
    "~") raw="$HOME" ;;
    "~/"*) raw="${HOME}/${raw#~/}" ;;
  esac
  # 去掉末尾多余斜杠（根目录除外）
  while [ "$raw" != "/" ] && [ "${raw%/}" != "$raw" ]; do
    raw="${raw%/}"
  done
  if [ -d "$raw" ]; then
    (cd "$raw" && pwd -P)
    return 0
  fi
  local cur="$raw"
  local suffix=""
  while [ ! -d "$cur" ]; do
    local base parent
    base="$(basename "$cur")"
    parent="$(dirname "$cur")"
    if [ "$parent" = "$cur" ]; then
      break
    fi
    if [ -z "$suffix" ]; then
      suffix="$base"
    else
      suffix="${base}/${suffix}"
    fi
    cur="$parent"
  done
  local resolved_base
  resolved_base="$(cd "$cur" && pwd -P)"
  if [ "$resolved_base" = "/" ]; then
    echo "/${suffix}"
  elif [ -z "$suffix" ]; then
    echo "$resolved_base"
  else
    echo "${resolved_base}/${suffix}"
  fi
}

render_entry_skill() {
  local src_file="$1"
  local dst_file="$2"
  local repo_path="$3"
  YHS_REPO_ROOT="$repo_path" awk '
    BEGIN { pat = "<GROUP_ROOT>"; rep = ENVIRON["YHS_REPO_ROOT"]; plen = length(pat) }
    {
      line = $0
      sub(/\r$/, "", line)
      out = ""
      while ((idx = index(line, pat)) > 0) {
        out = out substr(line, 1, idx - 1) rep
        rest = substr(line, idx + plen)
        tail = ""
        j = 1
        n = length(rest)
        while (j <= n) {
          ch = substr(rest, j, 1)
          if (ch == "`" || ch == " " || ch == "\t" || ch == "\"" || ch == "\047") break
          if (ch == "\\") ch = "/"
          tail = tail ch
          j++
        }
        out = out tail
        line = substr(rest, j)
      }
      print out line
    }
  ' "$src_file" > "$dst_file"
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"
SRC_ENTRY="${REPO_ROOT}/skills/yifan-harness-skill"
SKILLS_DIR="${REPO_ROOT}/skills"

RESOLVED_TARGET="$(resolve_path "$TARGET_DIR")"
RESOLVED_SOURCE="$(resolve_path "$SRC_ENTRY")"
SCAN_ROOT="$(dirname "$RESOLVED_TARGET")"

LEGACY_DIRS=(
  "${SCAN_ROOT}/yifan-harness"
  "${SCAN_ROOT}/academic-superpowers"
  "${SCAN_ROOT}/academic-superpower"
)

TMP_DIR=""
cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

if [ "$MODE" = "check" ]; then
  if [ ! -f "${SRC_ENTRY}/SKILL.md" ]; then
    echo "[FAIL] 仓库入口缺失: ${SRC_ENTRY}"
    exit 2
  fi

  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/yhs.XXXXXX")"
  PROBLEMS=()
  PROBLEM_COUNT=0

  add_problem() {
    PROBLEMS+=("$1")
    PROBLEM_COUNT=$((PROBLEM_COUNT + 1))
  }

  if [ ! -d "$RESOLVED_TARGET" ]; then
    add_problem "入口未安装: ${RESOLVED_TARGET}"
  else
    while IFS= read -r src_file; do
      rel="${src_file#${SRC_ENTRY}/}"
      dst_file="${RESOLVED_TARGET}/${rel}"
      if [ ! -f "$dst_file" ]; then
        add_problem "缺文件: ${rel}"
        continue
      fi
      if [ "$rel" = "SKILL.md" ]; then
        expect_file="${TMP_DIR}/SKILL.md.expect"
        render_entry_skill "$src_file" "$expect_file" "$REPO_ROOT"
        if cmp -s "$expect_file" "$dst_file"; then
          continue
        fi
        if grep -Fq "<GROUP_ROOT>" "$dst_file"; then
          add_problem "未做路径替换: ${rel}（入口来自链接或直接复制，需跑一次安装）"
        elif ! grep -Fq "${REPO_ROOT}/skills" "$dst_file"; then
          add_problem "入口指向其他仓库路径: ${rel}（仓库改名或搬家，需重跑安装）"
        else
          add_problem "与仓库源不一致: ${rel}（仓库已改，需重跑安装）"
        fi
      else
        if ! cmp -s "$src_file" "$dst_file"; then
          add_problem "与仓库源不一致: ${rel}（仓库已改，需重跑安装）"
        fi
      fi
    done < <(find "$SRC_ENTRY" -type f ! -name '.DS_Store' | sort)

    while IFS= read -r dst_file; do
      rel="${dst_file#${RESOLVED_TARGET}/}"
      if [ ! -f "${SRC_ENTRY}/${rel}" ]; then
        add_problem "入口多出文件: ${rel}"
      fi
    done < <(find "$RESOLVED_TARGET" -type f ! -name '.DS_Store' | sort)
  fi

  for d in "${LEGACY_DIRS[@]}"; do
    if [ -e "$d" ]; then
      add_problem "旧入口目录仍在: ${d}"
    fi
  done

  if [ "$PROBLEM_COUNT" -eq 0 ]; then
    echo "[ok] 入口与仓库一致: ${RESOLVED_TARGET}"
    echo "[ok] 组根: ${SKILLS_DIR}"
    exit 0
  fi

  for p in "${PROBLEMS[@]}"; do
    echo "[drift] ${p}"
  done
  echo "[drift] 共 ${PROBLEM_COUNT} 项；按每行括号内的说明处理。"
  exit 1
fi

if [ "$MODE" = "uninstall" ]; then
  if [ "$RESOLVED_TARGET" = "/" ] || [ "$RESOLVED_TARGET" = "$HOME" ]; then
    echo "[FAIL] 拒绝删除高危路径: ${RESOLVED_TARGET}"
    exit 2
  fi
  if [ -e "$RESOLVED_TARGET" ]; then
    rm -rf "$RESOLVED_TARGET"
    echo "[removed] ${RESOLVED_TARGET}"
  else
    echo "[skip] 未安装: ${RESOLVED_TARGET}"
  fi
  for d in "${LEGACY_DIRS[@]}"; do
    if [ -e "$d" ]; then
      echo "[warn] 旧入口目录仍在: ${d}"
      echo "       确认不再需要后删除它，避免与新入口同时被宿主扫描。"
    fi
  done
  exit 0
fi

# ---- 安装模式 ----
if [ ! -f "${SRC_ENTRY}/SKILL.md" ]; then
  echo "[FAIL] 未找到入口技能: ${SRC_ENTRY}"
  exit 2
fi

SKILL_NAMES=()
SKILL_COUNT=0
while IFS= read -r sdir; do
  if [ ! -f "${sdir}/SKILL.md" ]; then
    echo "[FAIL] 技能缺 SKILL.md: ${sdir}/SKILL.md"
    exit 2
  fi
  SKILL_NAMES+=("$(basename "$sdir")")
  SKILL_COUNT=$((SKILL_COUNT + 1))
done < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d | sort)

if [ "$SKILL_COUNT" -lt 2 ]; then
  echo "[FAIL] skills/ 下技能不足: ${SKILLS_DIR}"
  exit 2
fi

if [ "$RESOLVED_TARGET" = "/" ] || [ "$RESOLVED_TARGET" = "$HOME" ]; then
  echo "[FAIL] 拒绝写入高危路径: ${RESOLVED_TARGET}"
  exit 2
fi

case "$RESOLVED_TARGET" in
  "$RESOLVED_SOURCE"|"$RESOLVED_SOURCE"/*)
    echo "[FAIL] 安装目标不能落在入口源目录内: ${RESOLVED_TARGET}"
    exit 2
    ;;
esac

if [ -e "$RESOLVED_TARGET" ]; then
  rm -rf "$RESOLVED_TARGET"
fi
mkdir -p "$RESOLVED_TARGET"

while IFS= read -r src_file; do
  rel="${src_file#${SRC_ENTRY}/}"
  dst_file="${RESOLVED_TARGET}/${rel}"
  mkdir -p "$(dirname "$dst_file")"
  if [ "$rel" = "SKILL.md" ]; then
    if ! grep -Fq "<GROUP_ROOT>" "$src_file"; then
      echo "[warn] 入口里没有 <GROUP_ROOT> 占位符，路径未写入"
      cp "$src_file" "$dst_file"
    else
      render_entry_skill "$src_file" "$dst_file" "$REPO_ROOT"
    fi
  else
    cp "$src_file" "$dst_file"
  fi
done < <(find "$SRC_ENTRY" -type f ! -name '.DS_Store' | sort)

ENTRY_FILE="${RESOLVED_TARGET}/SKILL.md"
if grep -Fq "<GROUP_ROOT>" "$ENTRY_FILE"; then
  echo "[FAIL] 占位符替换失败: ${ENTRY_FILE}"
  exit 1
fi
if ! grep -Fq "${REPO_ROOT}/skills" "$ENTRY_FILE"; then
  echo "[FAIL] 入口未指向技能目录: ${REPO_ROOT}/skills"
  exit 1
fi

JOINED_SKILLS=""
for name in "${SKILL_NAMES[@]}"; do
  if [ -z "$JOINED_SKILLS" ]; then
    JOINED_SKILLS="$name"
  else
    JOINED_SKILLS="${JOINED_SKILLS}, ${name}"
  fi
done

echo "[ok] 入口: ${RESOLVED_TARGET}"
echo "[ok] 组根: ${SKILLS_DIR}"
echo "[ok] 技能: ${JOINED_SKILLS}"
for d in "${LEGACY_DIRS[@]}"; do
  if [ -e "$d" ]; then
    echo "[warn] 旧入口目录仍在: ${d}"
    echo "       它会与新入口同时被宿主扫描；确认后删除。"
  fi
done
echo "下一步：重开宿主会话，确认技能列表出现 yifan-harness-skill。"
exit 0
