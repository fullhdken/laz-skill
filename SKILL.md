---
name: laz
description: >-
  Use this skill when the user says "laz" or "修到通过" — iteratively fix code until it passes
  all quality gates. V3.0: opcode-driven execution with compressed protocol files, self-evolving
  pattern catalog, stats-driven priority ranking.
---

# Laz V3.0: 操作码驱动的修复循环

## 概述

laz 通过操作码（opcode）体系执行"修复→验证"循环：错误信息匹配压缩模式签名 → 查表获取原子修复操作码 → 执行 → 验证。模式库和统计数据独立存储，每次执行自动进化。

## 协议文件

| 文件 | 用途 | AI 操作 |
|------|------|---------|
| `protocol/patterns.yaml` | 压缩缺陷模式（sig→defect→opcode） | 按 `s` 正则字段匹配错误 → 查 `f` 操作码 |
| `protocol/opcodes.yaml` | 原子修复操作库 | 按操作码名查表 → 执行 `action` 步骤 |
| `protocol/stats.yaml` | 统计数据 | 每轮更新触发计数；按 `trig` 排序得热点 |

## 流程

### Phase -1: 环境

扫描构建配置文件 → 匹配 `protocol/opcodes.yaml` 环境表 → 安装缺失依赖。

### Phase 0: 基线

```
1. 项目检测: 扫描 pom.xml/package.json/Cargo.toml 等
2. 运行 build/lint/test 命令链
3. 收集错误列表 [{file, line, msg}]
4. 代码清洁度基线: import规范、包结构、注释对齐
5. 代码冗余度基线: 重复代码、死代码、配置漂移
```

### Phase 1-N: 修复循环 (max 5 rounds)

```
🎯 目标锚定: 复述用户原始目标

对每个错误 err:
  1. for p in patterns.yaml:
       if re.search(p.s, err.msg) → matched = p; break
  2. if matched:
       op = opcodes[p.f]
       按 op.action 的原子步骤执行修复
       立即验证
       stats[p.id].trig += 1
     else:
       标记 NOVEL → Round 结束后生成候选模式

LAYER 顺序: 0(契约) → 1(语法) → 2(类型) → 3(测试)
```

### Phase N+1: 盲区扫描

非阻塞检查: 常量漂移、拼写错误、未使用符号、空值保护、依赖漏洞。

### 自我进化

```
每轮结束后:
  1. stats.yaml 更新触发计数和成功率
  2. 若有 NOVEL 错误:
     - 提取 signature (正则) + 缺陷码 + 修复步骤
     - 生成候选 pattern → 追加到 patterns.yaml
     - 若需新操作 → 追加到 opcodes.yaml
  3. 统计驱动: 下轮优先检查 stats.trig 高的模式
```

## 核心原则

1. **契约优先**: 构造函数设置所有属性默认值，`init` 只覆盖
2. **常量单一源**: 维度/阈值集中定义，测试 import 引用
3. **降级安全**: 管道每步处理上游 None
4. **目标锚定**: 每轮回看原始目标
5. **最小修复**: 只修错误，不重构

## 收敛保护

| 条件 | 动作 |
|------|------|
| 同文件行+同错误重复2轮 | 标记 STUCK，跳过 |
| 新增错误 > 原剩余 50% | 回滚本轮（锚定失败） |
| 总轮次 > 5 | 停止，汇报 |
| LAYER 0 未修复 | 禁止进入 LAYER 1/2/3 |

## 完成报告模板

```
═══════════════════════════════════════
  🚀 SHIP READY — 代码已就绪
═══════════════════════════════════════
  总轮次: R    总修复: X
  验证: ✅ Build ✅ Lint ✅ Tests (N/N)

───────────────────────────────────────
  🧬 模式反馈
───────────────────────────────────────
  匹配: [Pxx, ...]
  建议新增: [候选模式]
  输入 "接受" 追加到 protocol/patterns.yaml
═══════════════════════════════════════
```
