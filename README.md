# 随机交换 · Random Swap

一个 **NeoForge 1.21.1** 小模组：每隔一段时间（默认 3 分钟），把所有在线玩家的**位置**和**物品**同时打乱重排。

交换前 10 秒，屏幕正中央会跳大字倒计时（`⚡ 10` → `⚡ 1`，每秒一声音调升高的「滴」）；归零瞬间所有人被传送到别人的位置，同时每人背包（含护甲、副手）里的物品全部混进一个大池子重新洗牌——每件物品可能回到自己身上，也可能落到别人手里。交换完成后，聊天栏会逐条告诉你「谁和谁换了位置」。

> 关键词：Minecraft、NeoForge、1.21.1、随机交换、位置互换、背包交换、整活模组

---

## 目录

- [功能特性](#功能特性)
- [游戏内效果](#游戏内效果)
- [安装](#安装)
- [使用](#使用)
- [配置](#配置)
- [规则细节](#规则细节)
- [工作原理](#工作原理)
- [从源码构建](#从源码构建)
- [兼容性](#兼容性)
- [常见问题](#常见问题)
- [项目结构](#项目结构)
- [更新日志](#更新日志)
- [许可证](#许可证)
- [English](#english)

---

## 功能特性

- **定时随机交换**：默认每 180 秒（3 分钟）触发一次，间隔可配置。
- **位置互换**：同一维度内所有玩家的位置整体洗牌，每个人被丢到另一名玩家的位置上。
- **物品互换**：主背包 36 格 + 护甲 4 格 + 副手 1 格，共 **41 格**里所有非空物品全部收集成池子，打乱后按原格子写回。
- **屏幕中央倒计时**：最后 10 秒每秒跳一次大字「⚡ N 秒后随机交换」，最后 3 秒变红，并伴随音调逐秒升高的「滴」声。
- **动作栏倒计时**：其余时间，经验条上方的动作栏每秒显示 `⏳ 随机交换 m:ss`。
- **聊天栏战报**：交换后逐条发送「⚡ 随机交换：位置 A ↔ B」（两人）或「A → B → C → A」（多人绕圈），以及「物品易主 N 件」。
- **游戏内开关**：`/Compass` 一条命令开关（大小写都行），也可以按 `K` 键；管理员可用 `/randomswap` 系列命令强制触发、改间隔、重读配置。
- **配置持久化**：开关状态、间隔等写回 `config/randomswap.properties`，重启后保持。
- **安全兜底**：传送后短暂清零摔落距离，避免「换到半空的人身上再摔下来」；人数不足时暂停计时而不是空转。
- **纯服务端逻辑**：所有结算在服务端完成，客户端不装也能正常交换（装客户端只是为了按 `K` 快捷开关）。

## 游戏内效果

一次完整的交换过程长这样：

1. 打开开关（`/Compass`）后开始计时，动作栏每秒显示 `⏳ 随机交换 2:59`。
2. 还剩 10 秒时，屏幕正中央出现大字：

   ```
   ⚡ 10
   秒后随机交换
   ```

   之后每秒刷新一次，`3`、`2`、`1` 变成红色；每秒响一声「滴」，音调越来越高。
3. 归零瞬间：
   - 所有参与者被传送到别人的位置（带末影人传送音效）；
   - 所有人的物品池化打乱后写回各自格子；
   - 屏幕弹出「随机交换！」标题；
   - 聊天栏逐条出现战报：

     ```
     ⚡ 随机交换：位置 A ↔ B
     ⚡ 随机交换：物品易主 41 件
     ```

4. 倒计时重新从 3 分钟开始。

## 安装

### 需要的环境

| 项目 | 版本 |
| --- | --- |
| Minecraft | 1.21.1 |
| NeoForge | 21.1.x（本模组声明 `[21.1.0, 21.2)`） |
| Java | 21 |

### 安装步骤

1. 从 Releases 下载 `randomswap-1.21.1-1.0.0.jar`（或自行[从源码构建](#从源码构建)）。
2. 把 jar 放进游戏的 `mods` 文件夹：
   - **单人**：`.minecraft/mods/`
   - **服务器**：服务端的 `mods/`（服务端必须安装；客户端可不装）
3. 启动游戏/服务器。
4. 进游戏执行 `/Compass` 打开开关——之后每 3 分钟交换一次。

> 不需要任何前置模组，也不依赖 Fabric API 之类的东西。

## 使用

### 玩家命令

| 命令 | 作用 |
| --- | --- |
| `/Compass` | 切换开/关（最常用）；大小写都收，`/compass` 也行 |
| `/Compass on` | 强制打开 |
| `/Compass off` | 强制关闭 |
| `/Compass toggle` | 同 `/Compass` |
| `/Compass status` | 查看开关状态、剩余时间、在线参与人数 |

`/Compass` 默认**谁都能用**（不需要 OP）。想让只有 OP 能拨，把配置 `switch_requires_op` 改成 `true` 并 `/randomswap reload`。

### 按键

默认 `K` 键 = 执行一次 `/Compass`（等价于开关）。按键可以在「选项 → 控制 → 按键绑定 → 随机交换」里改。

> `K` 只是发一条聊天命令给服务端，因此**需要客户端装本模组**才有效；纯服务端玩家用 `/Compass` 即可。

### 管理员命令

需要 OP（权限等级 2）：

| 命令 | 作用 |
| --- | --- |
| `/randomswap status` | 状态、配置、倒计时、在线人数、累计统计 |
| `/randomswap now` | 立刻强制交换一次，并把倒计时归零 |
| `/randomswap on` / `off` | 打开 / 关闭 |
| `/randomswap toggle` | 翻转开关 |
| `/randomswap reload` | 重读 `config/randomswap.properties` |
| `/randomswap interval <秒>` | 修改间隔（最小 5 秒）并写回配置 |

## 配置

配置文件：`config/randomswap.properties`（首次启动自动生成，带中文注释）。

```properties
enabled=true
interval_seconds=180
swap_positions=true
item_half_percent=100
cross_dimension=false
announce=true
min_players=2
switch_requires_op=false
warn_seconds=10
show_countdown=true
countdown_sound=true
```

| 配置项 | 默认 | 说明 |
| --- | --- | --- |
| `enabled` | `false` | 总开关（首次生成时为 `false`，之后以文件里实际值为准）；`/Compass` 会改它并写回 |
| `interval_seconds` | `180` | 多少秒交换一次；最小 5 秒 |
| `swap_positions` | `true` | 是否交换位置；关掉就只换物品 |
| `item_half_percent` | `100` | 每人按自己**非空**物品数的这个比例抽取参与重排（100 = 全部，50 = 一半） |
| `cross_dimension` | `false` | `false` 只在同一维度内互换位置；`true` 允许跨维度 |
| `announce` | `true` | 是否发标题、音效和聊天战报 |
| `min_players` | `2` | 至少几名在线玩家才开始计时；不足时暂停 |
| `switch_requires_op` | `false` | `/Compass` 是否只允许 OP 使用 |
| `warn_seconds` | `10` | 交换前多少秒开始屏幕正中大字倒计时；`0` 关闭提醒 |
| `show_countdown` | `true` | 动作栏 m:ss 倒计时 + 中间大字倒计时总开关 |
| `countdown_sound` | `true` | 倒计时每秒「滴」一声，音调逐秒升高；`false` 静音 |

改完保存，游戏里执行 `/randomswap reload` 立即生效（无需重启）。

## 规则细节

### 位置

- 只统计**在线、非旁观、非死亡**的玩家。
- 默认只在**同一维度内**互换：主世界的人只会被丢到主世界别人的位置；这样不会把玩家扔进没去过的维度卡在虚空里（`cross_dimension=true` 可放开）。
- 位置列表整体洗牌后「第 i 名玩家去第 i 个位置」；如果洗牌结果让所有人都原地不动，会重洗，最多 8 次后强制错开一位。
- 传送使用原版 `teleportTo`，会正常处理坐骑、跨维度等情况；传送后短暂清零摔落距离，防止「换到半空的人身上再摔下来」受伤。

### 物品

- 参与范围：主背包 36 格（快捷栏 9 + 背包 27）+ **护甲 4 格**（头盔 / 胸甲 / 护腿 / 靴子）+ **副手 1 格**，共 41 格。
- **只取非空格子**：空格子不参与、也不占名额；背包装得越满，参与换的物品越多。
- 所有人的非空物品放进同一个池子，打乱后按原格子顺序写回：
  - 每件物品**可能回到自己身上**，也可能随机落到别人身上；
  - 护甲和副手同样参与——你的钻石胸甲可能跑到队友的胸甲槽，也可能队友的头盔落到你的副手格。
- 护甲/副手换完之后，服务端会自动把新装备同步给周围玩家（原版每 tick 的装备变更检测），不需要额外网络包。
- 末影箱、已装备以外的额外容器不参与。

### 倒计时

- 开启状态下，动作栏每秒刷新 `⏳ 随机交换 m:ss`（经验条正上方）。
- 进入最后 `warn_seconds`（默认 10）秒，屏幕正中央每秒跳一次大字「⚡ N」+ 副标题「秒后随机交换」，`3、2、1` 变红；每秒一声「滴」，音调从低到高，最后一秒最尖。
- 倒计时只统计参与玩家；人数不足时动作栏显示灰字「⏸ 随机交换暂停」。

## 工作原理

```
ServerTickEvent.Post（服务端每 tick）
  ├── 累计 ticks；人数不足 → 清零并提示暂停
  ├── 动作栏倒计时（每 20 tick 一次）
  ├── 中央大字倒计时 + 滴声（最后 warn_seconds 秒，每 20 tick 一次）
  └── ticks >= interval → performSwap()
        ├── swapPositions()：按维度分组 → 快照位置 → 洗牌 → teleportTo 写回
        └── swapItems()：收集 41 格非空物品 → 池化洗牌 → 按原格子写回
```

设计上的几个取舍：

- **先快照、后写回**：位置和物品都是同一时刻、同一批玩家的快照，不会出现「A 拿到 B 的物品，B 却拿到 A 原来的位置」这种半截状态。
- **池化打乱**：物品不是「两人互换」也不是「自己 1/2 格互换」，而是所有人混池重排，所以每个人可能拿到任何人的东西，也可能拿回自己的。
- **不跨维度**：默认避免把玩家丢进未探索的维度；需要时用 `cross_dimension` 打开。
- **服务端 authoritative**：开关、配置、计时全部在服务端，客户端只负责显示和发命令，避免不同步。
- **倒计时用标题层**：屏幕正中的大字用原版标题（`ClientboundSetTitleTextPacket` / `Subtitle` / `TitlesAnimation`）每秒重发，动画 `0/25/5` 让大字停留约 1 秒，看起来连续跳秒，且不挡聊天栏。

源码入口：

| 文件 | 职责 |
| --- | --- |
| `RandomSwapMod.java` | `@Mod` 入口、事件注册、`/randomswap` 命令 |
| `RandomSwapper.java` | 计时循环、位置交换、物品交换、倒计时与战报 |
| `RandomSwapConfig.java` | 配置读写、默认值、描述 |
| `RandomSwapClient.java` | 客户端按键 `K` |
| `CycleText.java` | 把「谁去了谁的位置」翻译成 `A ↔ B` / `A → B → C → A` |
| `SlotPicker.java` | 按比例计算每人取几件物品（边界处理） |
| `SwapTimer.java` | 计算「提前多少 tick 开始提醒」 |

## 从源码构建

### 需要

- JDK 21（`javac --release 21`）
- 一份 Minecraft 1.21.1 + NeoForge 21.1.268 的 `.minecraft/libraries`（启动器装好 NeoForge 后就有）
- 本模组**不使用 Gradle**，用纯 `javac` + 手工打 jar，方便在没有构建工具的机器上直接编译

### Windows（PowerShell）

```powershell
# 只编译打包
.\build.ps1 -Libraries "C:\Users\你\.minecraft\libraries" -Java "C:\Program Files\Java\jdk-21\bin\javac.exe"

# 编译并直接装进某个版本的 mods 目录（不会猜路径，必须显式给）
.\build.ps1 -ModsDir "C:\Users\你\.minecraft\versions\1.21.1-NeoForge\mods"
```

产物：`build/randomswap-1.21.1-1.0.0.jar`。

参数都可以省略，脚本会依次尝试：

- `-Java` → 环境变量 `JAVA_HOME\bin\javac.exe` → PATH 里的 `javac`
- `-Libraries` → 环境变量 `MC_LIBRARIES` → `%APPDATA%\.minecraft\libraries`

### Linux / macOS

```bash
JAVA_HOME=/path/to/jdk-21 MC_LIBRARIES="$HOME/.minecraft/libraries" ./build.sh
```

产物同样是 `build/randomswap-1.21.1-1.0.0.jar`。

### 依赖的 compile classpath

`build.ps1` / `build.sh` 里列出的 jar（都在 `.minecraft/libraries` 下）：

```
net/neoforged/neoforge/21.1.268/neoforge-21.1.268-client.jar
net/minecraft/client/1.21.1-20240808.144430/client-1.21.1-20240808.144430-srg.jar
net/neoforged/neoforge/21.1.268/neoforge-21.1.268-universal.jar
net/neoforged/fancymodloader/loader/4.0.45/loader-4.0.45.jar
net/neoforged/bus/8.0.2/bus-8.0.2.jar
net/fabricmc/sponge-mixin/0.16.4+mixin.0.8.7/sponge-mixin-0.16.4+mixin.0.8.7.jar
org/slf4j/slf4j-api/2.0.16/slf4j-api-2.0.16.jar
net/neoforged/mergetool/2.0.0/mergetool-2.0.0-api.jar
com/mojang/authlib/6.0.54/authlib-6.0.54.jar
com/mojang/brigadier/1.3.10/brigadier-1.3.10.jar
com/mojang/datafixerupper/8.0.16/datafixerupper-8.0.16.jar
io/netty/netty-buffer/4.1.97.Final/netty-buffer-4.1.97.Final.jar
io/netty/netty-common/4.1.97.Final/netty-common-4.1.97.Final.jar
org/lwjgl/lwjgl/3.3.3/lwjgl-3.3.3.jar
org/lwjgl/lwjgl-glfw/3.3.3/lwjgl-glfw-3.3.3.jar
```

版本号跟你的 NeoForge 安装保持一致即可；换 NeoForge 小版本时改这些路径。

> 想用 Gradle 也可以自己加 `build.gradle` + NeoGradle，源码本身不依赖任何构建工具特有的东西。

## 兼容性

- Minecraft **1.21.1**（`[1.21.1,1.21.2)`）
- NeoForge **21.1.x**（`[21.1.0,21.2)`）
- Java **21**
- 服务端必须安装；客户端可选（只为按 `K` 和看见完整标题效果，纯服务端也能玩）
- 与大多数只操作背包/位置的模组无冲突；如果有其他模组也在 `ServerTickEvent` 里改背包，可能出现互相覆盖，属预期外的组合

## 常见问题

**Q：单人游戏里为什么没反应？**
A：默认 `min_players=2`，单人时计时会暂停（动作栏会提示）。想立刻看效果用 `/randomswap now`，或把 `min_players` 改成 1。

**Q：开了 `/Compass` 但一直不换？**
A：检查是否在线人数不足、`enabled` 是否为 `true`、`/Compass status` 里是否显示暂停。

**Q：物品会丢吗？**
A：不会。物品是「快照 → 池化洗牌 → 按原格子写回」，格子数量不变，只是内容重排。

**Q：护甲和副手也会被换？**
A：会，这是 1.0.0 的设计：主背包 36 + 护甲 4 + 副手 1，共 41 格全部参与。

**Q：会不会被传送到虚空/摔死？**
A：默认不跨维度；传送后短暂清零摔落距离。但如果目标位置本身是别人搭在半空的落脚点，仍可能掉落——这是位置互换的固有风险。

**Q：开关状态重启后会保留吗？**
A：会。`/Compass` 会把 `enabled` 写回配置文件。

**Q：能只换物品不换位置吗？**
A：可以，`swap_positions=false`。

**Q：`K` 键没反应？**
A：客户端没装本模组，或按键被其他模组占用；用 `/Compass` 或到按键设置里改绑。

## 项目结构

```
randomswap/
├── build.ps1                  # Windows 构建脚本（javac + 手工打 jar）
├── build.sh                   # Linux / macOS 构建脚本
├── README.md                  # 本文档
├── CHANGELOG.md
├── LICENSE
└── src/main/
    ├── java/com/randomswap/
    │   ├── RandomSwapMod.java        # 模组入口、事件、/randomswap 命令
    │   ├── RandomSwapper.java        # 交换与倒计时主逻辑
    │   ├── RandomSwapConfig.java     # 配置
    │   ├── RandomSwapClient.java     # 客户端按键 K
    │   ├── CycleText.java            # 轮换描述 A ↔ B / A → B → C → A
    │   ├── SlotPicker.java           # 按比例取件数（含边界）
    │   └── SwapTimer.java            # 提醒时机计算
    └── resources/
        ├── META-INF/neoforge.mods.toml
        └── assets/randomswap/lang/   # zh_cn / en_us 按键名
```

## 更新日志

见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

[MIT](LICENSE) © Random Swap contributors

---

## English

**Random Swap** is a small NeoForge 1.21.1 mod that, every N seconds (default 180), swaps all online players' positions within their dimension and shuffles every non-empty item across 41 slots (main inventory 36 + armor 4 + offhand 1). Items are pooled, shuffled and written back — each item may return to its owner or land on someone else.

Features: `/Compass` toggle command (plus optional `K` keybind), centered 10-second countdown with rising-pitch beeps, action-bar `m:ss` timer, chat log of who swapped with whom, persistent config.

Build without Gradle: `./build.ps1` (Windows, JDK 21) or `./build.sh` (Unix) — see [从源码构建](#从源码构建). Requires Minecraft 1.21.1, NeoForge 21.1.x, Java 21. Server-side install is enough; the client jar only adds the `K` keybind.

MIT licensed.