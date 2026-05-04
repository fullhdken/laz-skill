# Laz — 操作码驱动的代码质量修复技能

OpenCode 技能。说 `laz` 自动运行 fix→verify 循环，直到 build/lint/test 全部通过。

## 安装

```bash
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/fullhdken/laz-skill/main/install.sh | bash

# Windows (PowerShell)
iwr -Uri https://raw.githubusercontent.com/fullhdken/laz-skill/main/install.ps1 | iex
```

或手动：

```bash
git clone https://github.com/fullhdken/laz-skill.git ~/.opencode/skills/laz
cp ~/.opencode/skills/laz/protocol/stats.yaml.example ~/.opencode/skills/laz/protocol/stats.yaml
```

## 使用

在 OpenCode 中输入：

```
laz                     # 全面检查
laz 只修测试             # 只跑测试
laz 最多3轮              # 限制轮次
laz 检查后端              # 指定目标
```

## 文件结构

```
laz/
├── SKILL.md                  # 流程骨架 (AI 读的指令)
├── protocol/
│   ├── patterns.yaml         # 缺陷模式库 (压缩格式, 正则签名)
│   ├── opcodes.yaml          # 原子修复操作码
│   ├── meta.yaml             # ★ 元学习: 工具策略、诊断捷径、修复后检查
│   ├── stats.yaml            # 本地统计数据 (不提交)
│   ├── stats.yaml.example    # 统计数据模板
│   └── .laz-cache.template.yaml  # 项目缓存模板
├── install.sh                # macOS/Linux 安装脚本
├── install.ps1               # Windows 安装脚本
└── README.md
```

## 核心原理

收到错误 → `re.search(patterns[].s, err.msg)` 正则匹配 → 查 `opcodes[p.f]` 原子修复 → 执行 → 验证。模式库每次执行自动进化。

## 更新

```bash
cd ~/.opencode/skills/laz && git pull
```

## 许可证

MIT
