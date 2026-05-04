#!/usr/bin/env bash
# Laz Skill Installer (macOS/Linux)
set -e

REPO="https://github.com/fullhdken/laz-skill.git"
TARGET="${HOME}/.opencode/skills/laz"

if [ -d "$TARGET/.git" ]; then
    echo "[laz] 已安装，正在更新..."
    cd "$TARGET"
    git pull --ff-only
else
    echo "[laz] 首次安装..."
    git clone "$REPO" "$TARGET"
fi

# 首次运行：从模板生成本地 stats.yaml
if [ ! -f "$TARGET/protocol/stats.yaml" ]; then
    cp "$TARGET/protocol/stats.yaml.example" "$TARGET/protocol/stats.yaml"
    echo "[laz] 已创建本地统计数据文件"
fi

echo "[laz] 完成。在 OpenCode 中输入 'laz' 即可使用。"
