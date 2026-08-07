# CVTE System-Software Commit Standard

## Contents

- Core format
- First-keyword decision table
- Second keywords
- Keyword-specific rules
- Examples
- Common mistakes
- Source pages

## Core Format

Use an English concise description on the first line, followed by one blank line and the three required sections:

```text
[first-keyword][second-keyword1][second-keyword2] Concise English summary

[what] Detailed description of what changed
[why] Root cause, requirement, or reason for the change
[how] Implementation method and important design decisions
```

The description must accurately express the modification intent, use understandable engineering language, and avoid ambiguity.

Primary keywords should be lowercase. Secondary identifiers may retain uppercase. Multiple secondary keywords are allowed in any order.

Prefer one issue per commit. Multiple configuration files may be committed together when they belong to one coherent configuration operation and are all described clearly.

## First-Keyword Decision Table

| Keyword | Use for | Do not use for |
|---|---|---|
| `bugfix` | Defects, incorrect logic/parameters, compile failures, stability or performance corrections, system parameter corrections, static-analysis findings, corrective vendor patches | New requirements or deliberate behavior changes |
| `feature` | New functions, requirement changes, functional enhancement, common/default behavior, refactors, cleanup, structural changes, new common UI/language/resources | A clearly identified defect correction |
| `config` | Customer-specific headers, IDs, PQ/sound/QMAP/overscan/gamma/DLC values, customer translation entries, remote/key-panel/logo/panel configuration under an existing framework | System/default/common parameters; scripts or parsing logic; changes affecting common behavior |
| `merge` | Cherry-picking/merging an identifiable existing buglist or branch commit | Vendor imports; manual compare-and-reimplementation; any action merely described as "merge" |
| `revert` | Undoing a previously committed change | A new customer request that restores old behavior |

If classification remains unclear after applying the whitelist, use `feature` and explain the intent.

### Bugfix versus Feature

- Use `bugfix` when existing behavior is wrong, risky, incomplete because of an oversight, or must receive focused defect review.
- Use `feature` when the requested behavior itself changes or a function is deliberately added or expanded.
- Improving another person's already-submitted feature to correct a problem is generally `bugfix`.

### Config versus Feature/Bugfix

“Common file” does not necessarily mean “common configuration.” Adding a customer-specific ID to a shared declaration file may still be `config`. Changing default/global settings or common processing behavior is usually `feature`, or `bugfix` when correcting an error.

## Second Keywords

| Keyword pattern | Meaning |
|---|---|
| `[JIRA#PROJECT-123]` | JIRA issue. Mandatory for Gerrit submissions under the documented policy. |
| `[BSP#HARDWARE]` | Board, panel/TCON, or constant-current hardware identifier. |
| `[customer]` | Customer that raised the issue, requirement, or order. Use the repository's established `cvt`/`cvte` convention for internal work. |
| `[module]` | Module abbreviation such as EDID, MHL, or CEC. |
| `[common]` | Public defect or requirement that may need merging to other branches. |
| `[continue]` | Continuing modification of the same issue or function. |
| `[partm/n]` | Repository `m` of `n` in a multi-repository change. Keep the common part of the subject consistent. |
| `[stepx]` | Step `x` of a large feature submitted over time. |
| `[BUGIDxxx]` | Formal buglist identifier for a merge. |
| `[branch@version]` or `[@version]` | Source branch/version for a merge. |
| `[base@commit]` | Reverted base/version/commit. |
| `[apk]` | APK update; describe which APK and what changed. |

For production or prototype `config` changes, include customer and the applicable OCS number; include MODEL_ID when it identifies the affected configuration.

## Keyword-Specific Rules

### bugfix

Include the affected customer or `cvt`/`cvte` for a public issue plus a JIRA/Redmine/customer bug identifier when one exists. Explain the visible defect, root cause, and exact fix.

Compile failures belong to `bugfix` because the correction can change logic and requires defect-level review.

### feature

Include customer and module. `why` may be `none` for a direct customer requirement only when no meaningful rationale exists. `how` must explain where and why the implementation changed so reviewers can judge correctness later.

### config

Include customer, OCS, and MODEL_ID as applicable. `what`, `why`, or `how` may be `none` only when the modified identifier fully describes a trivial configuration selection. List every affected customer/configuration when several are intentionally changed together.

### merge

Use `[BUGIDxxx]` for a formal buglist or `[branch@version]`/`[@version]` otherwise. Keep the original summary and `what/why/how` unchanged whenever possible. If the original message is unusable, reconstruct it from the code and coordinate with the original author when appropriate.

Do not classify vendor code imports as `merge`; decide between `bugfix` and `feature` from the imported behavior.

### revert

Use only for an actual revert of a previous commit. Include the reverted version or commit. Preserve the original message where helpful, but make `why` explain the reason for reverting. `how` may be `none`.

## Examples

### bugfix

```text
[bugfix][JIRA#STQD-775][cvte][common] Fix HDMI hot-plug state recovery

[what] 修复待机唤醒后 HDMI 热插拔状态无法恢复的问题。
[why] 唤醒路径未重新同步接收器状态，导致缓存状态与硬件状态不一致。
[how] 在唤醒完成后重新读取端口状态，并复用现有事件分发流程更新输入源。
```

### feature

```text
[feature][TCL][CEC][step1] Add configurable CEC power synchronization

[what] 增加可配置的 CEC 开关机同步策略。
[why] 客户要求不同输入源使用不同的电源联动行为。
[how] 增加策略枚举和配置入口，并在 CEC 电源事件处理前选择对应策略。
```

### config

```text
[config][TCL][OCS-12345][MODEL_TV_A] Update PQ parameters for panel A

[what] 更新 MODEL_TV_A 使用的亮度、色温和 Gamma 参数。
[why] 根据样机评审结果调整画质表现。
[how] 更新对应 PQ 参数表，不修改公共算法和默认配置。
```

### merge

```text
[merge][BUGID12345][base@v1.2.3] Fix audio mute state after source switch

[what] 保持原提交的修改描述。
[why] 保持原提交的问题原因。
[how] 保持原提交的实现方式。
```

### revert

```text
[revert][base@a37a52108] Restore previous XML flash size behavior

[what] 还原提交 a37a52108 对 XML flash size 的修改。
[why] 该修改导致旧机型升级后分区大小不兼容。
[how] 使用 git revert 还原原提交，未引入其他功能改动。
```

## Common Mistakes

- Writing vague subjects such as `fix bug`, `update code`, or `modify config`.
- Choosing a keyword from the Git command used instead of the change intent.
- Repeating the same sentence in `what`, `why`, and `how`.
- Omitting the root cause for a defect or the implementation rationale for a feature.
- Using `config` for default/global/system behavior.
- Using `merge` for a vendor import or manually reconstructed change.
- Using `revert` for a new requirement that disables a previously enabled feature.
- Omitting affected customers/configurations when several files are changed together.

## Source Pages

Extracted on 2026-08-07 from the authenticated CVTE knowledge base:

- Main standard: `https://kb.cvte.com/pages/viewpage.action?pageId=164017333`
- bugfix: `https://kb.cvte.com/pages/viewpage.action?pageId=164017334`
- config: `https://kb.cvte.com/pages/viewpage.action?pageId=164017335`
- feature: `https://kb.cvte.com/pages/viewpage.action?pageId=164017336`
- merge: `https://kb.cvte.com/pages/viewpage.action?pageId=164017337`
- revert: `https://kb.cvte.com/pages/viewpage.action?pageId=164017338`
