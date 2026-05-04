---
name: laz
description: >-
  Use this skill when the user says "laz" or "修到通过" — iteratively fix code until it passes
  all quality gates.   V3.4: recipes layer — user intent matching triggers multi-step workflows. 
  laz is no longer just a fixer; it can deploy, init, and orchestrate any
  computer operation through learnable, reusable compound recipes.
---

# Laz V3.4: 操作码驱动 + 元学习 + Recipes 工作流

## 协议文件

| 文件 | 层 | 用途 |
|------|-----|------|
| `protocol/patterns.yaml` | 记忆 | 缺陷模式（sig→defect→opcode） |
| `protocol/opcodes.yaml` | 技能 | 原子修复操作库 |
| `protocol/recipes.yaml` | ★编排 | 多步工作流配方（意图匹配→逐步执行→验证） |
| `protocol/stats.yaml` | 数据 | 触发统计（本地，不提交） |
| `protocol/meta.yaml` | ★元学习 | 工具策略(含效果追踪) + 诊断捷径 + 修复后检查 |

## 项目缓存

执行时自动检测项目根目录下是否有 `.laz-cache.yaml`：

```yaml
# 如果存在 → 加载
- 跳过 known_issues 中标记为 deferred 的问题
- 使用缓存的项目检测结果（跳过 Phase 0 扫描）
- 使用缓存的 build/test 命令

# 如果不存在 → 本次执行结束后自动生成
```

模板：`protocol/.laz-cache.template.yaml`

---

## 流程

### 入口：意图匹配 (V3.4)

```
用户输入 → for r in recipes.yaml (按 tries/hits 降序):
             if re.search(r.trigger, user_input) → matched = r
           → if matched:
               按 r.steps 逐步执行
               每步用 expect 字段验证
               失败时按 on_fail 决策 (skip/abort/pattern)
               成功后 r.tries++, r.hits++
               更新 meta.yaml.tooling
             else:
               → 进入默认 laz 流程 (R04)
```

### Phase -1: 环境

扫描构建配置文件 → 安装缺失依赖。

### Phase 0: 基线

```
1. 检查项目根目录是否有 .laz-cache.yaml
   ├── 有 → 跳过项目检测，复用缓存的 build/test 命令
   └── 无 → 扫描 pom.xml/package.json/Cargo.toml 等
2. 跳过 .laz-cache.known_issues 中标记 deferred 的测试
3. 运行 build/lint/test 命令链
4. 收集错误列表 [{file, line, msg}]
5. 代码清洁度基线 + 冗余度基线
6. 结束后：如无 .laz-cache.yaml，本次自动生成
```

### Phase 1-N: 修复循环 (max 5 rounds)

```
🎯 目标锚定: 复述用户原始目标

对每个错误 err:
  1. 工具选择: 查 meta.yaml.tooling
     ├── 有匹配策略 → 选 tries/hits 比率最高的工具 + args
     ├── 无匹配策略 → 根据项目类型选择默认工具
     └── 工具不可用 → 使用 fallback 策略

  2. 诊断捷径: 查 meta.yaml.diagnosis 是否有已知快速路径

  3. 模式匹配: for p in patterns.yaml (按 stats.trig 降序):
        if re.search(p.s, err.msg) → matched = p; break

  4. 修复执行:
        op = opcodes[p.f]
        按 op.action 的原子步骤执行修复
        立即验证
        stats[p.id].trig += 1
        meta.yaml.tooling[used_tool].tries += 1
        如果修复成功 → meta.yaml.tooling[used_tool].hits += 1

  5. 修复后检查: 查 meta.yaml.repair[p.f].post_check

  6. 未匹配 → 标记 NOVEL → Round 结束生成候选模式

LAYER 顺序: 0(契约) → 1(语法) → 2(类型) → 3(测试)
```

### Phase N+1: 盲区扫描

非阻塞检查: 常量漂移、拼写错误、未使用符号、空值保护、依赖漏洞。

### 自我进化

```
每轮结束后:
  1. stats.yaml 更新触发计数和成功率
  2. meta.yaml.tooling[used].tries+=1; hits+=1(if success)
  3. .laz-cache.yaml 更新 known_issues 和 last_run
  4. 若有 NOVEL 错误 → 生成候选 pattern → 追加到 patterns.yaml
  5. 若发现新诊断捷径或工具组合 → 追加到 meta.yaml
  6. 若发现新可用工具 → 追加到 meta.yaml.discovery
  7. 若执行了未注册的新工作流且成功 → 生成候选 recipe → 追加到 recipes.yaml
```

---

## 核心原则

1. **契约优先**: 构造函数设置所有属性默认值
2. **常量单一源**: 维度/阈值集中定义
3. **降级安全**: 管道每步处理上游 None
4. **目标锚定**: 每轮回看原始目标
5. **最小修复**: 只修错误，不重构

## 收敛保护

| 条件 | 动作 |
|------|------|
| 同错误重复2轮 | STUCK，跳过 |
| 新增错误 > 原剩余 50% | 回滚本轮 |
| 总轮次 > 5 | 停止 |
| LAYER 0 未修复 | 禁止进入 1/2/3 |
| .laz-cache 标记 deferred | 跳过不报 |

## 完成报告模板

```
═══════════════════════════════════════
  🚀 SHIP READY — 代码已就绪
═══════════════════════════════════════
  总轮次: R    总修复: X
  验证: ✅ Build ✅ Lint ✅ Tests

───────────────────────────────────────
  🧬 模式反馈
───────────────────────────────────────
  匹配: [Pxx]    工具: rg/ast-grep/explore
  诊断捷径: [使用的 diagnosis shortcut]
  新增模式: [候选]
  新增捷径: [候选]
  缓存更新: .laz-cache.yaml 已刷新
═══════════════════════════════════════
```
