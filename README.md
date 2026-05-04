# Laz — 带安全护栏的代码质量修复技能

OpenCode 技能。说 `laz` 自动运行 fix→verify 循环。V3.5 新增安全护栏——破坏性操作必须确认、模式匹配防误判、进化防污染。

## 核心安全原则

> **不伤害 (Do No Harm)**: 宁可少修，不可修错。修改 >3 文件、修改配置、执行 docker/git push 等破坏性操作，一律先确认。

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
│   ├── recipes.yaml          # ★ 工作流配方（意图匹配→多步执行）
│   ├── stats.yaml            # 本地统计数据 (不提交)
│   ├── stats.yaml.example    # 统计数据模板
│   └── .laz-cache.template.yaml  # 项目缓存模板
├── install.sh                # macOS/Linux 安装脚本
├── install.ps1               # Windows 安装脚本
└── README.md
```

## 核心原理

- **意图匹配**: 用户意图匹配 `recipes.yaml` 中的工作流 → 多步执行 + 每步验证
- **缺陷匹配**: 错误信息正则匹配 `patterns.yaml` → 查 `opcodes.yaml` 原子修复
- **元学习**: `meta.yaml` 追踪工具效果 + 诊断捷径 + 修复后检查
- **自我进化**: 每次执行后自动更新 stats/tries/hits，生成新模式和配方

## 更新

```bash
cd ~/.opencode/skills/laz && git pull
```

## 许可证

MIT
