---
name: laz
description: >-
  Use this skill when the user says "laz" or "修到通过" — iteratively fix code until it passes
  all quality gates. V3.5: safety guardrails — confirmation gates for destructive ops, pattern
  match narrowing to prevent false positives, stale-cache expiry, and pollution protection for
  auto-evolution. Laz must make projects better, never worse.
---

# Laz V3.5: 带安全护栏的修复循环

## 首要原则：不伤害

> laz 的唯一目标是让项目更好。如果修复可能引入新问题，宁可停下来问用户，也不盲目执行。

每次修复前扪心自问三个问题：
1. 这个修改会让代码**更好理解**还是更绕？
2. 这个修改可能引入**新 bug** 吗？（改了行为 vs 只改接口）
3. 如果我不修，后果是什么？（如果是测试中的预期警告日志，不修是对的）

**如果三个问题有任何一个答案是"不确定" → 停止，询问用户。**

## 协议文件

| 文件 | 层 | 用途 |
|------|-----|------|
| `protocol/patterns.yaml` | 记忆 | 缺陷模式（sig→defect→opcode） |
| `protocol/opcodes.yaml` | 技能 | 原子修复操作库 |
| `protocol/recipes.yaml` | ★编排 | 多步工作流配方 |
| `protocol/stats.yaml` | 数据 | 触发统计（本地，不提交） |
| `protocol/meta.yaml` | ★元学习 | 工具策略 + 诊断捷径 + 修复后检查 |

## 项目缓存

执行时自动检测项目根目录下是否有 `.laz-cache.yaml`。

缓存过期规则：
- `known_issues` 中 `last_checked > 30 天` → 忽略缓存，重新检查
- `deferred` 超过 30 天的 → 提示用户"此问题已缓存 30 天，仍要跳过？"

---

## 安全护栏 (V3.5)

### 破坏性操作确认

以下操作**必须先确认再执行**：

| 操作 | 阈值 | 动作 |
|------|------|------|
| 修改文件数 | > 3 个 | 暂停，列出文件清单，请求确认 |
| 修改配置文件 | 任何 | 暂停，显示 diff，请求确认 |
| 执行外部命令 | docker/git push/rm -rf | **禁止自动执行**，必须用户明确许可 |
| recipe 触发 | R01 deploy | 暂停，显示完整步骤清单，请求确认 |
| 删除文件 | 任何 | 暂停，说明为什么需要删除，请求确认 |

### 模式匹配精度保护

| 问题 | 规则 |
|------|------|
| 正则过于宽泛 | 新增模式时，`s` 字段必须包含至少 2 个特征词，防止误匹配 |
| 多种模式同时匹配 | 取 `stats.hits/tries` 比最高的，其余作为备选列出 |
| 匹配但不确定 | 如果 AI 对匹配结果不确定（< 80% 置信），同时列出备选，让用户选 |

### 进化污染防护

| 问题 | 规则 |
|------|------|
| 自动追加新模式 | 新模式必须经过 1 次"建议"状态 + 用户确认才能入库 |
| 反复触发的误报 | 同一模式连续 3 次触发但**未实际修复**（只是跳过/deferred）→ 标记为 SUSPECT，人工审核 |
| 重复模式 | 新模式 s 字段与已有模式重叠 > 70% → 合并而非新建 |

### 缓存中毒防护

| 问题 | 规则 |
|------|------|
| 缓存标记为 deferred 但代码已修改 | 文件 mtime 晚于缓存日期 → 忽略缓存 |
| 缓存的项目检测结果过时 | 构建配置文件变更 (pom.xml/package.json) → 重新检测 |

---

## 流程

### 入口：意图匹配

```
用户输入 → for r in recipes.yaml (按 tries/hits 降序):
             if re.search(r.trigger, user_input) → matched = r
           → if matched:
               如果是破坏性操作 (docker/deploy) → 暂停确认
               否则按 r.steps 逐步执行
               每步用 expect 字段验证
               失败时按 on_fail 决策
             else → 进入默认 laz 流程
```

### Phase -1: 环境

扫描构建配置文件 → 安装缺失依赖。

### Phase 0: 基线

```
1. 检查 .laz-cache.yaml (过期检查 + mtime 比对)
2. 运行 build/lint/test 命令链
3. 收集错误列表 [{file, line, msg}]
4. 清洁度 + 冗余度基线
```

### Phase 1-N: 修复循环 (max 5 rounds)

```
🎯 目标锚定: 复述用户原始目标

对每个错误 err:
  1. 🛡️ 三个问题检查: 修了更好吗？会引入新 bug 吗？不修行吗？
     不确定 → 暂停，询问用户

  2. 工具选择: meta.yaml.tooling

  3. 模式匹配: for p in patterns.yaml (按 stats.trig 降序):
        if re.search(p.s, err.msg) → matched = p; break
     如果多个匹配 → 选 hits/tries 最高的

  4. 🛡️ 修复前确认:
     修改 > 3 文件 → 暂停
     修改配置文件 → 暂停
     匹配置信度 < 80% → 列出备选，让用户选

  5. 修复执行: opcodes[p.f].action 步骤 → 立即验证

  6. 修复后检查: meta.yaml.repair[p.f].post_check

LAYER 顺序: 0(契约) → 1(语法) → 2(类型) → 3(测试)
```

### Phase N+1: 盲区扫描

非阻塞检查: 常量漂移、拼写错误、未使用符号、空值保护、依赖漏洞。

### 自我进化

```
每轮结束后:
  1. stats.yaml 更新
  2. meta.yaml 工具效果更新
  3. .laz-cache.yaml 更新
  4. 若有 NOVEL 错误 → 生成候选 pattern (标记 SUGGESTED，需用户确认)
  5. 🛡️ 新 pattern 质量检查: s 字段 >= 2 特征词, 不重复 > 70%
  6. 新 recipe 质量检查: 不包含未经确认的破坏性操作
```

---

## 核心原则

1. **不伤害**: 宁可少修，不可修错
2. **契约优先**: 构造函数设置默认值
3. **常量单一源**: 避免幻数漂移
4. **降级安全**: 管道每步处理上游 None
5. **最小修复**: 只修错误，不重构

## 收敛保护

| 条件 | 动作 |
|------|------|
| 同错误重复 2 轮 | STUCK |
| 新增错误 > 原剩余 50% | 回滚本轮 |
| 总轮次 > 5 | 停止 |
| LAYER 0 未修复 | 禁止进入 1/2/3 |
| 破坏性操作未确认 | 禁止执行 |
| 修改文件 > 3 未确认 | 暂停 |
