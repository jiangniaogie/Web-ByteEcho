## 目录

- 核心格式
- 第一关键字决策表
- 第二关键字
- 各关键字专用规则
- 示例
- 常见错误
- 来源页面

## 核心格式

第一行使用简洁的英文描述，随后空一行，再依次填写三个必需段落：

```text
[first-keyword][second-keyword1][second-keyword2] Concise English summary

[what] 详细描述修改了什么
[why] 描述根因、需求或变更原因
[how] 描述实现方式和重要设计决策
```

描述必须准确表达修改意图，使用易于理解的工程语言，避免歧义。

第一关键字应使用小写。第二关键字中的标识符可以保留大写。允许使用多个第二关键字，顺序不作要求。

每个 Commit 优先只处理一个问题。多个配置文件属于同一次内聚的配置操作，并且能够逐项说明清楚时，可以合并提交。

## 第一关键字决策表

| 关键字       | 适用场景                                                                           | 不适用场景                            |
| --------- | ------------------------------------------------------------------------------ | -------------------------------- |
| `bugfix`  | 缺陷、错误逻辑或参数、编译失败、稳定性或性能修正、系统参数修正、静态分析问题、纠错性质的供应商补丁                              | 新需求或有意进行的行为变更                    |
| `feature` | 新功能、需求变更、功能增强、公共或默认行为、重构、清理、结构调整、新增公共 UI、语言或资源                                 | 明确的缺陷修正                          |
| `config`  | 客户专用头文件、ID、PQ、音效、QMAP、overscan、gamma、DLC 数值，客户翻译，以及现有框架下的遥控器、按键板、Logo、Panel 配置 | 系统、默认或公共参数；脚本或解析逻辑；影响公共行为的变更     |
| `merge`   | Cherry-pick 或合入可明确识别的现有 buglist 或分支 Commit                                     | 供应商代码导入；手动对比后重新实现；任何仅被描述为“合入”的操作 |
| `revert`  | 撤销以前已经提交的变更                                                                    | 恢复旧行为的新客户需求                      |

应用白名单后仍无法确定分类时，使用 `feature`，并在提交信息中解释变更意图。

### Bugfix 与 Feature 的区别

- 现有行为错误、存在风险、因疏忽而不完整，或需要按缺陷进行重点审查时，使用 `bugfix`。
- 需求本身发生变化，或有意新增、扩展功能时，使用 `feature`。
- 修正他人已经提交的 Feature 中存在的问题，通常使用 `bugfix`。

### Config 与 Feature/Bugfix 的区别

“公共文件”不等同于“公共配置”。在共享声明文件中增加客户专用 ID，仍可能属于 `config`。修改默认或全局设置以及公共处理行为通常属于 `feature`；如果是在纠正错误，则属于 `bugfix`。

## 第二关键字

| 关键字格式                             | 含义                                            |
| --------------------------------- | --------------------------------------------- |
| `[JIRA#PROJECT-123]`              | JIRA 任务。按照文档规定，通过 Gerrit 提交时必须包含。             |
| `[BSP#HARDWARE]`                  | 主板、Panel/TCON 或恒流硬件标识。                        |
| `[customer]`                      | 提出问题、需求或订单的客户。内部工作应遵循仓库已有的 `cvt` 或 `cvte` 约定。 |
| `[module]`                        | 模块缩写，例如 EDID、MHL 或 CEC。                       |
| `[common]`                        | 可能需要合入其他分支的公共缺陷或需求。                           |
| `[continue]`                      | 继续修改同一个问题或功能。                                 |
| `[partm/n]`                       | 多仓库变更中的第 `m` 个仓库，共 `n` 个仓库。标题的公共部分应保持一致。      |
| `[stepx]`                         | 分阶段提交大型 Feature 时的第 `x` 个步骤。                  |
| `[BUGIDxxx]`                      | Merge 使用的正式 buglist 标识。                       |
| `[branch@version]` 或 `[@version]` | Merge 的来源分支或版本。                               |
| `[base@commit]`                   | Revert 对应的基线、版本或 Commit。                      |
| `[apk]`                           | APK 更新；必须说明更新了哪个 APK 以及具体修改内容。                |

生产或试产项目的 `config` 变更应包含客户和适用的 OCS 编号；如果 MODEL_ID 用于识别受影响配置，也应一并包含。

## 各关键字专用规则

### bugfix

包含受影响的客户；公共问题使用 `cvt` 或 `cvte`。存在 JIRA、Redmine 或客户 Bug 标识时一并包含。说明可见缺陷、根因和具体修复方式。

编译失败属于 `bugfix`，因为修正可能改变逻辑，并且需要按缺陷级别进行审查。

### feature

包含客户和模块。只有在直接客户需求确实不存在有意义的原因说明时，`why` 才可以填写 `none`。`how` 必须解释修改位置及采用该实现的原因，使审查者日后仍能判断实现是否正确。

### config

根据实际情况包含客户、OCS 和 MODEL_ID。只有当被修改的标识符已经能够完整说明一项简单配置选择时，`what`、`why` 或 `how` 才可以填写 `none`。有意同时修改多个客户或配置时，必须逐项列出。

### merge

正式 buglist 使用 `[BUGIDxxx]`，其他情况使用 `[branch@version]` 或 `[@version]`。尽可能保持原提交的标题及 `what/why/how` 不变。如果原提交信息无法使用，应根据代码重新整理；适当时与原作者确认。

不要把供应商代码导入归类为 `merge`；应根据导入内容的实际行为，在 `bugfix` 和 `feature` 之间选择。

### revert

仅在实际撤销以前的 Commit 时使用。包含被撤销的版本或 Commit。适当保留原提交信息，但必须在 `why` 中说明撤销原因。`how` 可以填写 `none`。

## 示例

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

## 常见错误

- 使用 `fix bug`、`update code` 或 `modify config` 等含糊标题。
- 根据所执行的 Git 命令选择关键字，而不是根据变更意图选择。
- 在 `what`、`why` 和 `how` 中重复同一句话。
- 修复缺陷时未说明根因，或实现 Feature 时未说明设计理由。
- 将默认、全局或系统行为归类为 `config`。
- 将供应商代码导入或手动重新实现的变更归类为 `merge`。
- 将关闭以前已启用功能的新需求归类为 `revert`。
- 同时修改多个客户或配置文件时，未列出受影响的客户或配置。
