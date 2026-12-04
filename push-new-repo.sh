#!/bin/bash
# 一键把本项目发布为新的 GitHub 仓库（不影响原仓库 Nianxier/perler-beads）
# 用法: ./push-new-repo.sh [仓库名]   默认仓库名: perler-beads-v2
set -e

REPO_NAME="${1:-perler-beads-v2}"

# ---------- 获取 Token（优先 CodeBuddy 连接器，其次环境变量） ----------
if [ -z "$GITHUB_TOKEN" ]; then
  SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
  # shellcheck disable=SC1091
  source "$SCRIPT_DIR/../.codebuddy/skills/github-connector/scripts/get_token.sh" github 2>/dev/null || \
  source "/root/.codebuddy/skills/github-connector/scripts/get_token.sh" github || {
    echo "✗ 无法获取 GitHub Token。请在 CodeBuddy 设置 → 连接器 中授权 GitHub，或先 export GITHUB_TOKEN=ghp_xxx"
    exit 1
  }
fi

API="https://api.github.com"
AUTH="Authorization: Bearer $GITHUB_TOKEN"

# ---------- 确认账号 ----------
USER_LOGIN=$(curl -s -H "$AUTH" "$API/user" | grep -o '"login"[[:space:]]*:[[:space:]]*"[^"]*' | head -1 | sed 's/.*"//')
[ -z "$USER_LOGIN" ] && { echo "✗ Token 无效"; exit 1; }
echo "✓ 账号: $USER_LOGIN"

# ---------- 创建新仓库 ----------
echo "==> 创建仓库 $USER_LOGIN/$REPO_NAME ..."
CODE=$(curl -s -o /tmp/repo_resp.json -w "%{http_code}" -X POST -H "$AUTH" -H "Content-Type: application/json" \
  "$API/user/repos" \
  -d "{\"name\":\"$REPO_NAME\",\"description\":\"拼豆图纸编辑器 v2：修复色卡 Bug + 分享链接/参考底图/对称绘制/采购清单\",\"private\":false,\"has_wiki\":false}")
case "$CODE" in
  201) echo "✓ 仓库创建成功" ;;
  422) echo "ℹ 仓库已存在，直接推送" ;;
  *) echo "✗ 创建失败 (HTTP $CODE):"; cat /tmp/repo_resp.json; exit 1 ;;
esac

# ---------- 推送 ----------
cd "$(cd "$(dirname "$0")" && pwd)"
git remote remove origin 2>/dev/null || true
git remote add origin "https://oauth2:${GITHUB_TOKEN}@github.com/${USER_LOGIN}/${REPO_NAME}.git"
git push -u origin main
echo "✓ 已推送 main 分支"

# ---------- 查看部署 ----------
echo ""
echo "=============================================="
echo "仓库地址:  https://github.com/${USER_LOGIN}/${REPO_NAME}"
echo "部署进度:  https://github.com/${USER_LOGIN}/${REPO_NAME}/actions"
echo "上线地址:  https://${USER_LOGIN}.github.io/${REPO_NAME}/  (Actions 跑完后约 1 分钟可访问)"
echo "=============================================="
