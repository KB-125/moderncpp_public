# Vim × VSCode C++ 全键盘沉浸式工作流

> 从“忘记所有 Vim 快捷键”到“只键盘完成编辑、导航、构建、调试”
>
> **适用环境**：Windows 11 / VSCode 1.150 / VSCodeVim 1.33.1 / clice 1.2.0 / CMake Tools / cpptools  
> **资料核对日期**：2026-12-11  
> **主要依据**：知乎 Blackbird《VSCode 配置使用 Vim 插件/快捷键的最佳实践》＋ VSCodeVim 官方 README/Wiki ＋ Vim 官方 `vimtutor`/帮助文档 ＋ VSCode 官方快捷键文档 ＋ CMake Tools/clice 文档

---

## 目录

- [0. 先读这一页](#0-先读这一页)
- [1. 环境与配置](#1-环境与配置)
- [2. Vim 心智模型](#2-vim-心智模型)
- [3. Stage 0：生存](#3-stage-0生存)
- [4. Stage 1：移动与编辑](#4-stage-1移动与编辑)
- [5. Stage 2：文本对象与可视化](#5-stage-2文本对象与可视化)
- [6. Stage 3：搜索、替换、重复](#6-stage-3搜索替换重复)
- [7. Stage 4：窗口、缓冲区、VSCode 导航](#7-stage-4窗口缓冲区vscode-导航)
- [8. Stage 5：C++ 全键盘工作流](#8-stage-5c-全键盘工作流)
- [9. 14 天训练计划](#9-14-天训练计划)
- [10. 冲突与常见问题](#10-冲突与常见问题)
- [11. 速查表](#11-速查表)
- [12. 参考资料](#12-参考资料)
- [附录 A：本机环境核对](#附录-a本机环境核对)

---

## 0. 先读这一页

### 0.1 这份文档解决什么问题

你要的不是“背完 Vim 的所有快捷键”，而是建立一套**可持续的全键盘工作流**：

```text
打开文件 → 定位代码 → 结构化编辑 → 搜索/替换 → 构建 → 看错误 → 调试 → 回到编辑
```

Vim 负责“编辑动作的快”，VSCode 负责“工程能力的全”。两者结合的关键不是插件本身，而是：

1. **Normal 模式是指挥模式**，Insert 模式只负责连续打字。
2. **Vim 命令 = 动词 + 名词**：`d`（删除）+ `w`（一个词）= `dw`。
3. **重复是效率之源**：`.`、`;`、`n`、`@a`、`&` 把一次操作放大到很多地方。

MIT 的 Missing Semester 课对 Vim 的总结很准确：Vim 的界面本身就是一门可组合的语言，按键是有名字的命令，命令可以组合；它刻意避开鼠标，甚至避开方向键，因为移动成本太高。[^mit]

### 0.2 学习路线图

| 阶段 | 建议时间 | 目标 | 关键命令 |
|---|---|---|---|
| Stage 0 生存 | 第 1 天 | 能打开、编辑、保存、退出 | `i` `a` `o` `Esc` `:w` `:q` `x` `dd` `yy` `p` `u` |
| Stage 1 移动编辑 | 第 2–3 天 | 不用方向键和鼠标完成大部分编辑 | `w` `b` `e` `0` `$` `gg` `G` `f` `t` `d` `c` `y` |
| Stage 2 文本对象 | 第 4 天 | 按“结构”而不是按“字符”编辑 | `iw` `aw` `i(` `a(` `ci(` `ciw` `viw` |
| Stage 3 搜索重复 | 第 5 天 | 搜索、替换、宏、标记 | `/` `*` `n` `:s` `qa` `@a` `ma` |
| Stage 4 窗口导航 | 第 6 天 | VSCode 全键盘导航 | `Ctrl+P` `Ctrl+Shift+P` `Ctrl+\` `F8` |
| Stage 5 C++ 工作流 | 第 7 天起 | 编辑—构建—调试闭环 | `F7` `F5` `F9` `gd` `gh` `rn` `ff` |

**如果今天只记 10 组**：`i` 进入插入，`Esc` 回 Normal，`:w` 保存，`hjkl` 移动，`w/b` 跳词，`dd` 删行，`yy` 复制行，`p` 粘贴，`u` 撤销，`ciw` 改当前词。

**怎么读这份文档**：

- 第一次：读 0 → 1 → 2，然后按第 3 章开始的 Stage 0–5 顺序练。
- 已经会一点 Vim：直接看第 4–8 章，卡住时查第 10 章，最后把第 11 章打印出来。
- 只想马上开始：先按 1.3/1.4 确认配置，再用 0.2 的 10 组命令在真实文件里练 20 分钟。

> **重要提醒**：VSCodeVim 是 Vim 的**模拟层**，不是完整的 Vim/Neovim。它的核心编辑、文本对象、宏、标记、替换等常用功能可用，但 `:help`、`:g`、`:vimgrep` 等 Ex/quickfix 工作流不要假定完整支持。遇到差异时，以你安装版本的官方 README 和实际测试为准。[^vimreadme]

### 0.3 关于知乎原文

本文整理自知乎作者 Blackbird 的文章《VSCode 配置使用 Vim 插件/快捷键的最佳实践》（编辑于 2025-02-13）。文章开头提到作者目前更推荐 Zed，认为其对 Vim 的支持更好；本文仍聚焦 **VSCode + VSCodeVim**，因为你的现有工程链和配置都在 VSCode 里。[^zhihu]

文章的核心配置只有两块：

- `settings.json`：VSCodeVim 的行为、leader、模式内键位映射；
- `keybindings.json`：补全列表的 `j/k/Space/,`、Normal 模式的 `u`、按语言运行程序的 `Ctrl+R`。

**资料边界**：文章配置按原文整理；Vim 键位语义来自 Vim 官方 `vimtutor`/帮助文档；VSCodeVim 的具体行为来自其官方 README/Wiki/源码；VSCode 原生快捷键来自官方快捷键 PDF/文档；CMake Tools、clice 的操作来自各自官方文档。第 9 章的 14 天计划是本文给出的练习建议，不是官方课程。

下文会先逐字整理这两块，再解释每一项的作用和坑，最后把它们放进完整的 C++ 工作流。

---

## 1. 环境与配置

### 1.1 你需要什么

**必需：**

- VSCode（你当前是 1.150.0）
- VSCodeVim 扩展（你当前是 1.33.1）
- 一个 C++ 工具链（MSVC / MinGW / Clang 均可）
- CMake（如果你用 CMake 工程）

**强烈建议：**

- Git Bash 或 Windows Terminal（方便运行 `vimtutor`、`cmake`、`git`）
- CMake Tools 扩展（你已安装 1.25.10）
- clice 扩展（你已安装 1.2.0）
- cpptools 扩展（你已安装 1.35.6，主要保留调试适配器）
- PowerToys（把 CapsLock 映射为 Esc，强烈推荐）

**可选：**

- im-select（让 VSCodeVim 在退出 Insert 模式时自动切回英文输入法）
- Vim 本体（`vimtutor` 需要；你本机已有 Vim 9.1）

> 你机器上同时装了 `vscode-clangd` 和 `clice`。既然选 clice 作为 C++ LSP，建议**卸载或禁用 clangd 扩展**，并删掉 `clangd.arguments`，只保留 cpptools 的调试器；clice 检测到 clangd/cpptools 同时存在时也会提示关闭它们的语言功能，但主动清理更干净。

### 1.2 安装 VSCodeVim

在 VSCode 扩展面板搜索 `Vim`，安装 **VSCodeVim**（扩展 ID：`vscodevim.vim`）。也可以命令行：

```bash
code --install-extension vscodevim.vim
```

安装后重载窗口。打开一个文本文件，左下角/状态栏应能看到 `-- NORMAL --`、`-- INSERT --` 等模式提示；按 `i` 进入插入模式，按 `Esc` 回到 Normal 模式。

> 如果你同时安装了其他 Vim 模拟扩展（例如 VSCode Neovim），请只保留一个，避免键位冲突。你的机器上目前只有 `vscodevim.vim`。

**两个文件的分工**：

| 文件 | 管什么 | 典型内容 |
|---|---|---|
| `settings.json` | VSCodeVim 的行为、模式内键位 | `vim.*`、`vim.normalModeKeyBindingsNonRecursive` |
| `keybindings.json` | VSCode 命令的键位、`when` 条件 | `selectNextSuggestion`、`cmake.build`、`vim.mode == 'Normal'` |

### 1.3 文章 `settings.json` 配置（完整整理）

打开方式：`Ctrl+Shift+P` → **Preferences: Open User Settings (JSON)**。  
`settings.json` 是 JSONC（允许 `//` 注释和尾逗号），但如果你把配置合并进已有对象，注意不要产生重复的顶层键。

下面是文章中的 Vim 配置块（已按可读性展开；语义与原文一致）：

```jsonc
// [[Vim]]
"vim.easymotion": true,
"vim.incsearch": true,
"vim.useSystemClipboard": true,
"vim.useCtrlKeys": true,
"vim.hlsearch": true,

"vim.insertModeKeyBindings": [
  {
    "before": ["j", "j"],
    "after": ["<Esc>"]
  }
],

"vim.normalModeKeyBindingsNonRecursive": [
  {
    // 空格 + d = 删除整行
    "before": ["<leader>", "d"],
    "after": ["d", "d"]
  },
  {
    // Ctrl+N 清除搜索高亮
    "before": ["<C-n>"],
    "commands": [":nohl"]
  },
  {
    // K 插入换行（VSCode 原生命令）
    "before": ["K"],
    "commands": ["lineBreakInsert"],
    "silent": true
  },
  {
    // g + d：在右侧新视图打开定义（竖直分屏）
    "before": ["g", "d"],
    "commands": ["editor.action.revealDefinitionAside"]
  },
  {
    // g + i：在右侧新视图打开实现
    "before": ["g", "i"],
    "commands": [
      "workbench.action.splitEditor",
      "editor.action.goToImplementation"
    ]
  },
  {
    // g + t：在右侧新视图打开类型定义
    "before": ["g", "t"],
    "commands": [
      "workbench.action.splitEditor",
      "editor.action.goToTypeDefinition"
    ]
  },
  {
    // r + n：重命名符号
    "before": ["r", "n"],
    "commands": ["editor.action.rename"]
  },
  {
    // f + f：格式化当前文档
    "before": ["f", "f"],
    "commands": ["editor.action.formatDocument"]
  },
  {
    // s + n：在右侧新视图打开当前标签页
    "before": ["s", "n"],
    "after": ["<C-w>", "v"]
  },
  {
    // s + c：关闭当前标签页/编辑器
    "before": ["s", "c"],
    "after": ["<C-w>", "c"]
  },
  {
    // s + h：切换到左侧标签页
    "before": ["s", "h"],
    "after": ["g", "T"]
  },
  {
    // s + l：切换到右侧标签页
    "before": ["s", "l"],
    "after": ["g", "t"]
  },
  {
    // s + s：在编辑器组/视图之间切换
    "before": ["s", "s"],
    "commands": ["workbench.action.navigateEditorGroups"]
  },
  {
    // z + z：进入/退出禅模式
    "before": ["z", "z"],
    "commands": ["workbench.action.toggleZenMode"]
  }
],

"vim.leader": "<space>",

"vim.handleKeys": {
  "<C-a>": false,
  "<C-f>": false,
  "<C-c>": false,
  "<C-b>": false,
  "<C-0>": false
}
```

> **原文有一个细节**：文章末尾 `handleKeys` 对象和数组带了尾逗号。VSCode 的 JSONC 通常能接受，但如果你遇到解析错误，删掉最后一项后的逗号即可。
>
> **粘贴注意**：这段是“键值对列表”，要合并进已有 `settings.json` 的顶层对象；粘贴时别忘记给上一项补逗号，也不要再套一层 `{}`。

### 1.4 文章 `keybindings.json` 配置（完整整理）

打开方式：`Ctrl+Shift+P` → **Preferences: Open Keyboard Shortcuts (JSON)**。

```jsonc
// Place your key bindings in this file to override the defaults
[
  {
    // 补全列表：j 选下一个建议
    "key": "j",
    "command": "selectNextSuggestion",
    "when": "suggestWidgetMultipleSuggestions && suggestWidgetVisible && textInputFocus"
  },
  {
    // 补全列表：k 选上一个建议
    "key": "k",
    "command": "selectPrevSuggestion",
    "when": "suggestWidgetMultipleSuggestions && suggestWidgetVisible && textInputFocus"
  },
  {
    // Normal 模式下用 VSCode 原生 undo
    "key": "u",
    "command": "undo",
    "when": "vim.mode == 'Normal' && editorTextFocus"
  },
  {
    // 补全列表：空格接受建议
    "key": "space",
    "command": "acceptSelectedSuggestion",
    "when": "suggestWidgetVisible && editorTextFocus"
  },
  {
    // 补全列表：逗号隐藏建议
    "key": ",",
    "command": "hideSuggestWidget",
    "when": "suggestWidgetVisible && editorTextFocus"
  },
  {
    // Rust：Ctrl+R 运行
    "key": "ctrl+r",
    "command": "rust-analyzer.run",
    "when": "editorLangId == rust"
  },
  {
    // Python：Ctrl+R 在专用终端运行
    "key": "ctrl+r",
    "command": "python.execInDedicatedTerminal",
    "when": "editorLangId == python"
  },
  {
    // C++：文章用 xmake；如果你用 CMake，改成 cmake.build（见 1.4）
    "key": "ctrl+r",
    "command": "xmake.onBuildRun",
    "when": "editorLangId == cpp"
  }
]
```

> 如果你已经有 `keybindings.json`，把这些对象**追加**到现有数组里，保留你自己的绑定；不要直接覆盖整个文件。

**C++ / CMake 适配**：文章原文用 xmake，你的机器上实际使用 CMake Tools。把最后一条替换为：

```jsonc
  {
    // C++：Ctrl+R 构建当前 CMake 工程
    "key": "ctrl+r",
    "command": "cmake.build",
    "when": "editorLangId == cpp && vim.mode == 'Normal'"
  }
```

同时建议显式移除 VSCode 默认的 `Ctrl+R`（Open Recent），否则在某些焦点/语言下可能被默认绑定抢走：

```jsonc
  {
    "key": "ctrl+r",
    "command": "-workbench.action.openRecent"
  }
```

> `when` 里的 `&& vim.mode == 'Normal'` 是我建议加的：文章的 `Ctrl+R` 没有限制模式，Insert 模式下也可能触发构建。限制在 Normal 模式后，Insert 模式的 `Ctrl+R` 仍然是 Vim 的“粘贴寄存器”，更符合 Vim 习惯。

### 1.5 配置逐项解释

#### `settings.json`

| 配置 | 作用 | 你需要注意什么 |
|---|---|---|
| `"vim.easymotion": true` | 启用 EasyMotion 跳转 | 文章开启了它，但没写用法；leader 是空格，所以入口是 `Space Space ...`。见第 6 章。 |
| `"vim.incsearch": true` | 输入搜索词时即时预览匹配 | VSCodeVim 默认就是 `true`，这里显式写出。 |
| `"vim.useSystemClipboard": true` | 默认寄存器与系统剪贴板互通 | 普通 `y`/`p` 会直接读写系统剪贴板；方便，但会覆盖你在浏览器里复制的内容。 |
| `"vim.useCtrlKeys": true` | Vim 接管 Ctrl 组合键 | 这是 VSCodeVim 的默认行为；如果 VSCode 的 `Ctrl+F` 等失效，用 `vim.handleKeys` 把指定键交还 VSCode。 |
| `"vim.hlsearch": true` | 搜索后高亮所有匹配 | 高亮会一直保留；文章用 `Ctrl+N` 映射 `:nohl` 清除。 |
| `"vim.insertModeKeyBindings"` | Insert 模式键位 | 文章只加了 `jj` → `Esc`。 |
| `"vim.normalModeKeyBindingsNonRecursive"` | Normal 模式键位，且不递归展开 | `after` 是“继续按 Vim 键”，`commands` 是“执行 VSCode 命令”，`silent: true` 不显示状态栏消息；`NonRecursive` 防止映射互相套娃。 |
| `"vim.leader": "<space>"` | 把 leader 设为空格 | 所有 `<leader>` 映射都变成“空格 + 某键”；单独按空格不再向右移动。 |
| `"vim.handleKeys"` | 把指定 Ctrl 键交还 VSCode | `false` 表示“这个键由 VSCode 处理，不要给 Vim”。文章交还了 `Ctrl+A/F/C/B/0`。 |

> VSCodeVim 的 Vim 设置加载顺序是：`:set` → `vim.*` 用户/工作区设置 → VSCode 设置 → VSCodeVim 默认值。所以临时用 `:set` 可以覆盖 `settings.json`。[^vimreadme]

#### `keybindings.json`

| 键 | 命令 | 生效条件 | 说明 |
|---|---|---|---|
| `j` | `selectNextSuggestion` | 补全列表可见、有多个建议、编辑器有焦点 | 在补全列表里用 Vim 的 `j` 选下一个。 |
| `k` | `selectPrevSuggestion` | 同上 | 选上一个。 |
| `u` | `undo` | `vim.mode == 'Normal'` 且编辑器有焦点 | 把 Normal 模式的 `u` 显式交给 VSCode 的 undo；Visual 模式的 `u`（转小写）不受影响。 |
| `Space` | `acceptSelectedSuggestion` | 补全列表可见、编辑器有焦点 | 空格接受建议；注意这会让“想输入空格但补全正开着”时变成接受建议。 |
| `,` | `hideSuggestWidget` | 补全列表可见、编辑器有焦点 | 逗号隐藏补全；同样会占用“输入逗号”的场景。 |
| `Ctrl+R` | 按语言运行 | `editorLangId == rust/python/cpp` | 文章用语言级 `when` 分流；C++ 原为 xmake，本文改为 `cmake.build`。 |

> **想绑定别的 VSCode 命令？** 按 `Ctrl+K Ctrl+S` 打开 Keyboard Shortcuts 编辑器，搜索命令；右键条目通常可以复制命令 ID，也可以直接按 `Enter` 重新录制键位。扩展命令 ID 还能在扩展的 `package.json` → `contributes.commands` 里查。

> **`gh` 不在上面的 JSON 里**：文章正文列出的 `gh`（显示光标处函数/类型/宏信息）是 **VSCodeVim 内置**的 hover 快捷键，README 的 “VSCodeVim tricks” 明确列出。你不需要为它写映射。[^vimreadme]

> **这套补全键的代价**：当补全列表可见时，`j/k` 不再插入字符，而是移动选择；`Space`/`,` 也不再插入空格/逗号。文章认为这样手不离开主键区更顺；如果你经常输入 `j`/`k` 开头的标识符，觉得输入被劫持，可以把 `when` 限制得更严，或删掉 `j/k` 两条。

### 1.6 CapsLock、`jj`、输入法

#### 把 CapsLock 映射为 Esc（推荐）

Vim 里 `Esc` 的使用频率极高。MIT 的 Vim 课也建议把 CapsLock 重映射为 Escape，或给 `Esc` 做一个容易按的替代序列。[^mit]

Windows 上用微软官方的 **PowerToys**：

1. 安装 PowerToys（Microsoft Store 或 GitHub）。
2. 打开 **Keyboard Manager** → **Remap a key**。
3. 左侧选 `Caps Lock`，右侧选 `Esc`，点击确定。
4. 如果 VSCodeVim 不认这个系统级交换，按 VSCodeVim FAQ 的建议，在 `settings.json` 加 `"keyboard.dispatch": "keyCode"`，然后重启 VSCode。[^vimfaq]

> 文章里举例的是“CapsLock → Backspace、PrtSc → 截图”。对 Vim 用户，更常见的选择是 **CapsLock → Esc**；你可以在 PowerToys 里按自己的习惯选。

#### `jj` → Esc（文章已配置）

文章在 Insert 模式把 `jj` 映射为 `Esc`：

```jsonc
"vim.insertModeKeyBindings": [
  { "before": ["j", "j"], "after": ["<Esc>"] }
]
```

优点是手不用离开主键区；缺点是：

- 在字符串/注释里真的想输入 `jj` 时会被转义；
- 需要连续快速按两次 `j`，慢速输入可能只插入两个 `j`；
- 与 CapsLock → Esc 二选一即可，不必都开。

#### 中文输入法默认英文（Windows）

Vim 的 Normal 模式命令都是 ASCII 键；如果输入法处于中文状态，按键可能被输入法吞掉。最省事的做法：

- Windows 设置 → 时间和语言 → 语言和区域 → 微软拼音 → 常规 → **默认输入模式：英文**。
- 写中文注释时再手动切回中文。

进阶：VSCodeVim 支持 `vim.autoSwitchInputMethod`，配合 `im-select` 在退出 Insert 模式时自动切回英文。README 给出的 Windows 配置是[^vimreadme]：

```jsonc
"vim.autoSwitchInputMethod.enable": true,
"vim.autoSwitchInputMethod.defaultIM": "1033",
"vim.autoSwitchInputMethod.obtainIMCmd": "D:\\bin\\im-select.exe",
"vim.autoSwitchInputMethod.switchIMCmd": "D:\\bin\\im-select.exe {im}"
```

`1033` 是 en-US 的 LCID；`im-select.exe` 的路径按你的实际安装位置改。这个方案不是必需的，先把系统默认输入模式设为英文就够用。

> 文章还给了一个 Linux/Rime 的配置：把 `ascii_mode` 的 `reset` 设为 `1`，让 Rime 启动时默认英文。你用 Windows 可以忽略；需要时看原文即可。

**跨平台备注（来自原文）**：macOS 如果发现长按按键不重复，文章给出的命令是：

```bash
defaults write com.microsoft.VSCode ApplePressAndHoldEnabled -bool false
```

Linux/Rime 用户则是在 `luna_pinyin_simp.schema.yaml`（或对应方案的 `*.custom.yaml`）里把 `switches` 下的 `ascii_mode` 的 `reset` 改为 `1`。Windows 用上面的“默认输入模式：英文”即可，不需要这些命令。

### 1.7 配置验证清单

改完配置后，按 `Ctrl+Shift+P` → **Developer: Reload Window**，然后逐项验证：

- [ ] 状态栏显示 `-- NORMAL --`，按 `i` 变 `-- INSERT --`，按 `Esc` 回 Normal。
- [ ] Insert 模式按 `jj` 能回到 Normal。
- [ ] Normal 模式按 `Space d` 删除当前行。
- [ ] 搜索 `/foo` 后高亮保留，按 `Ctrl+N` 清除高亮。
- [ ] 在 C++ 文件里把光标放到函数名上，按 `gh` 出现 hover。
- [ ] 按 `gd` 在右侧打开定义（需要语言服务支持）。
- [ ] 按 `Alt+O` 在头文件/源文件之间切换（`clice.switchSourceHeader`）。
- [ ] 按 `Ctrl+.` 能看到 clice 提供的重构/code action。
- [ ] 按 `ff` 格式化当前文档（clice 使用 clang-format；没有 `.clang-format` 时按 LLVM 风格）。
- [ ] 按 `Ctrl+R` 触发 CMake 构建（需要 CMake 工程已配置）。
- [ ] 按 `Ctrl+B` 开关侧边栏，按 `Ctrl+0` 聚焦侧边栏。
- [ ] 补全列表出现时，`j/k` 能选建议，`Space` 接受，`,` 隐藏。

如果某一项不生效，先看第 10 章的“冲突与排查”。

---

## 2. Vim 心智模型

### 2.1 模式：先搞清楚“现在在哪个模式”

VSCodeVim 支持的模式（官方 README 列出）包括：[^vimreadme]

| 模式 | 进入方式 | 用途 |
|---|---|---|
| Normal | `Esc` | 移动、删除、复制、跳转；默认模式 |
| Insert | `i` `a` `o` `O` 等 | 连续输入文本 |
| Visual | `v` | 按字符选择 |
| Visual Line | `V` | 按行选择 |
| Visual Block | `Ctrl+V` | 按矩形块选择 |
| Replace | `R` | 覆盖输入 |
| Command-line | `:` | 执行 Ex 命令（`:w`、`:s`、`:nohl` 等） |
| Operator-pending | 输入操作符后 | 等待 motion/text object，例如 `d` 后等 `w` |
| Search-in-progress | `/` 或 `?` 后 | 输入搜索模式 |

```text
                 i / a / o / O
   Normal  ───────────────────▶  Insert
      ▲                            │
      │            Esc             │
      └────────────────────────────┘

                 v / V / Ctrl+V
   Normal  ───────────────────▶  Visual / Visual Line / Visual Block
      ▲                            │
      │            Esc             │
      └────────────────────────────┘

                 : / / / ?
   Normal  ───────────────────▶  Command-line / Search
      ▲                            │
      │        Enter 或 Esc        │
      └────────────────────────────┘
```

**最重要的一条**：不确定自己在什么模式时，按 `Esc` 回 Normal。Vim 的绝大多数“怪行为”都是因为在错误的模式里按了键。

### 2.2 Vim 的语法：动词 + 名词

Vim 的命令不是一堆孤立快捷键，而是一门小语言：

```text
[count] operator [count] motion / text-object
```

- **operator（动词）**：`d` 删除、`c` 修改、`y` 复制、`>` 缩进、`<` 反缩进、`g~` 切换大小写、`gu` 转小写、`gU` 转大写。
- **motion（名词/动作）**：`w` 下一个词、`b` 上一个词、`e` 词尾、`$` 行尾、`0` 行首、`gg` 文件头、`G` 文件尾、`f{char}` 行内查找。
- **text object（名词/结构）**：`iw` 一个词内部、`i(` 括号内部、`i"` 引号内部、`ip` 一段、`ia` 一个函数参数。

例子：

| 命令 | 含义 |
|---|---|
| `dw` | 删除到下一个词开头 |
| `d$` | 删除到行尾 |
| `ciw` | 修改光标所在的整个词 |
| `ci(` | 修改当前括号内部 |
| `yi"` | 复制当前双引号内部 |
| `daa` | 删除当前函数参数（含分隔符） |
| `3dd` | 删除 3 行 |
| `2yy` | 复制 2 行 |
| `>j` | 当前行和下一行缩进 |

> MIT 课程把 Vim 的 motion 称为“名词”，把编辑命令称为“动词”，并强调命令可以组合。这正是 Vim 效率的来源。[^mit]

### 2.3 三个高频循环

**循环一：移动 → 操作 → 重复**

```text
/foo       搜索 foo
ciwbar     把当前词改成 bar
n          下一个匹配
.          重复上一次修改
```

**循环二：跳转 → 查看 → 返回**

```text
gd         打开定义（文章配置为右侧分屏）
Ctrl+O     回到跳转前的位置
Ctrl+I     再前进
```

**循环三：选中 → 结构编辑 → 重复**

```text
vaf        逐层扩大选择（VSCodeVim 特性）
gcc        注释选中的行
j          下一行
.          重复
```

### 2.4 Vim 与 VSCode 的概念映射

不必强行一一对应，但知道大致关系有助于理解：

| Vim 概念 | VSCode 里大致对应 | 说明 |
|---|---|---|
| buffer（缓冲区） | 打开的文件/文档 | VSCode 的编辑器标签页背后是文档 |
| window（窗口） | editor group（编辑器组/分屏） | `:sp`、`:vsp`、`Ctrl+W` 对应 VSCode 分屏 |
| tab page（标签页） | 编辑器组布局/工作区 | VSCode 的“标签页”更接近 Vim 的 buffer 列表；不要死抠 |
| `:e file` | `Ctrl+P` 打开文件 | VSCode 的 Quick Open 更快 |
| `:bd` | 关闭编辑器 | VSCode 里更常用 `Ctrl+W` |
| `:ls` | 打开的编辑器列表 | VSCode 用 `Ctrl+Tab` 或编辑器标签页 |
| `:s` | 当前文件替换 | VSCode 的 `Ctrl+H` 也可以 |
| `:g`/`:vimgrep` | 跨文件搜索/替换 | 优先用 VSCode 的 `Ctrl+Shift+F/H` |

**万能逃生键**：不知道 VSCode 里怎么做一个操作时，按 `Ctrl+Shift+P` 打开命令面板，输入命令名（英文），回车执行。找到命令后，还可以在 Keyboard Shortcuts 编辑器里给它绑定顺手的键。

### 2.5 手指与键盘

- 双手放在主键区，`h j k l` 代替方向键。
- `Esc` 用 CapsLock 或 `jj` 替代，减少左手大幅移动。
- 能不用鼠标就不用；需要点击时，先问自己“命令面板里叫什么”。
- 不要一开始追求“手速”；先求**动作正确**，速度会随着肌肉记忆自然上来。
- 每 45–60 分钟起身活动一下；全键盘不等于不累。

---

## 3. Stage 0：生存

**目标**：不查资料也能完成“打开文件 → 改几个字 → 保存 → 退出”。

### 3.1 先做官方 `vimtutor`

Vim 自带一个 25–30 分钟的交互式教程。官方教程的设计理念就是“在做中学”，不要只读不练。[^vimtutor]

在 Git Bash / Windows Terminal 里运行：

```bash
vimtutor          # 跟随系统语言
vimtutor zh       # 中文教程（第一章）
vimtutor -c 2     # 第二章（目前只有英文）
```

你本机是 Vim 9.1，`vimtutor` 已安装。把第一章完整做一遍，再回来读下面的表。

### 3.2 生存命令表

| 命令 | 作用 | 记忆 |
|---|---|---|
| `i` | 在光标前进入 Insert | insert |
| `a` | 在光标后进入 Insert | append |
| `A` | 跳到行尾并进入 Insert | append at end |
| `o` | 在当前行下方新开一行并进入 Insert | open below |
| `O` | 在当前行上方新开一行并进入 Insert | open above |
| `Esc` | 回 Normal | 最常用的键 |
| `:w` | 保存 | write |
| `:q` | 退出 | quit |
| `:wq` | 保存并退出 | write & quit |
| `:q!` | 不保存强制退出 | quit! |
| `x` | 删除光标处字符 | 相当于 `dl` |
| `dd` | 删除整行 | delete line |
| `yy` | 复制整行 | yank line |
| `p` | 粘贴到光标后/下方 | paste |
| `P` | 粘贴到光标前/上方 | paste before |
| `u` | 撤销 | undo |
| `Ctrl+R` | 重做（Vim 原生） | redo；文章把 Ctrl+R 改成运行，见第 10 章 |

### 3.3 第一次练习

新建一个 `practice.cpp`，输入下面内容（可以用 Insert 模式正常打字）：

```cpp
#include <iostream>

int main() {
    int value = 42;
    std::cout << value << '\n';
    return 0;
}
```

然后练习：

1. 用 `j/k/h/l` 移动，不用方向键。
2. 用 `x` 删除几个字符，再用 `u` 撤销。
3. 用 `dd` 删除一行，再用 `p` 粘贴回来。
4. 用 `A` 在行尾加分号，按 `Esc`。
5. `:w` 保存，`:q` 退出。

**过关标准**：不看笔记完成以上动作；知道自己在 Normal 还是 Insert。

---

## 4. Stage 1：移动与编辑

**目标**：用“动词 + 名词”完成大部分日常编辑，不再一个字符一个字符地挪。

### 4.1 移动（motion）

| 命令 | 作用 | 备注 |
|---|---|---|
| `h` `j` `k` `l` | 左、下、上、右 | 手放在主键区 |
| `w` | 下一个词开头 | word |
| `W` | 下一个空白分隔的词开头 | WORD |
| `b` | 上一个词开头 | back |
| `B` | 上一个空白分隔的词开头 | |
| `e` | 当前/下一个词尾 | end |
| `E` | 当前/下一个 WORD 词尾 | |
| `0` | 行首（第 0 列） | |
| `^` | 行首第一个非空白字符 | 对缩进代码很有用 |
| `$` | 行尾 | |
| `gg` | 文件第一行 | |
| `G` | 文件最后一行 | |
| `{n}G` | 跳到第 n 行 | 例如 `42G` |
| `%` | 跳到匹配的括号 | `()`、`[]`、`{}` |
| `f{char}` | 行内向右找字符 | find |
| `F{char}` | 行内向左找字符 | |
| `t{char}` | 行内向右找到字符前 | till |
| `T{char}` | 行内向左找到字符前 | |
| `;` | 重复上一次 `f/F/t/T` | |
| `,` | 反向重复 | |
| `Ctrl+D` | 向下半页 | VSCodeVim 默认由 Vim 处理；见第 10 章 |
| `Ctrl+U` | 向上半页 | |
| `Ctrl+E` | 向下滚一行 | |
| `Ctrl+Y` | 向上滚一行 | |
| `zz` | 当前行居中 | **文章把 `zz` 改成 Zen 模式**；可用 `z.`/`zt`/`zb` 替代（以实际测试为准） |
| `zt` | 当前行置顶 | |
| `zb` | 当前行置底 | |
| `H` `M` `L` | 屏幕顶部/中间/底部 | |

**记忆法**：`d` = delete，`c` = change，`y` = yank，`p` = paste，`w` = word，`b` = back，`e` = end，`f` = find，`t` = till，`i` = inner，`a` = around，`g` = go；`0`/`$` 是行首/行尾，`gg`/`G` 是文件头/尾。`j` 像向下箭头，`k` 在上，`h` 在左，`l` 在右。

### 4.2 计数（count）

在动作前加数字：

| 命令 | 含义 |
|---|---|
| `3w` | 向前 3 个词 |
| `5j` | 向下 5 行 |
| `2dd` | 删除 2 行 |
| `3yy` | 复制 3 行 |
| `d2w` | 删除 2 个词（`2` 也可以放在操作符后） |
| `2p` | 粘贴 2 次 |

### 4.3 操作符（operator）

| 操作符 | 作用 | 例子 |
|---|---|---|
| `d` | 删除 | `dw`、`d$`、`dd` |
| `c` | 修改（删除后进入 Insert） | `cw`、`ciw`、`ci(` |
| `y` | 复制 | `yw`、`yy`、`yi(` |
| `>` | 缩进 | `>>`、`>j` |
| `<` | 反缩进 | `<<`、`<j` |
| `g~` | 切换大小写 | `g~iw` |
| `gu` | 转小写 | `guiw` |
| `gU` | 转大写 | `gUiw` |
| `gq` | 重排文本/注释 | 可视选区后 `gq`；`gqap` 通常可用 |
| `J` | 合并下一行（带空格） | |
| `gJ` | 合并下一行（不带空格） | |

### 4.4 行内编辑快捷方式

| 命令 | 作用 |
|---|---|
| `D` | 删除到行尾（= `d$`） |
| `C` | 修改到行尾（= `c$`） |
| `Y` | 复制整行（Vim 原生；VSCodeVim 常用 `yy`） |
| `x` | 删除光标处字符 |
| `s` | 删除光标处字符并进入 Insert（= `cl`） |
| `r{char}` | 用单个字符替换光标处字符，仍留在 Normal |
| `R` | 进入 Replace 模式，连续覆盖 |
| `~` | 切换光标处字符大小写 |
| `p` / `P` | 粘贴到后/前 |

### 4.5 在 C++ 里练习

打开一个真实的 C++ 文件，只允许用本阶段的命令，完成这些操作：

1. 用 `w/b/e` 在标识符之间移动。
2. 用 `0/^/$` 在行首行尾之间移动。
3. 用 `f(`、`t,`、`;` 在函数参数之间跳。
4. 用 `%` 在 `()`、`{}` 之间跳。
5. 用 `dw`、`d$`、`dd` 删除。
6. 用 `cw`、`c$`、`cc` 修改。
7. 用 `yy`/`p` 复制粘贴一行。
8. 用 `3dd`、`2yy`、`d2w` 练习计数。
9. 用 `u` 撤销，用 `:redo` 重做（因为文章把 `Ctrl+R` 改成了运行）。

**过关标准**：连续 10 分钟不碰方向键和鼠标，完成至少 20 次小编辑。

### 4.6 常见错误

- 在 Insert 模式里按 `dd`，结果输入了 `dd`。先按 `Esc`。
- 想删除一个词，按了一串 `x`。用 `dw` 或 `diw`。
- 想改一个词，先 `dw` 再 `i` 重打。用 `ciw` 一步完成。
- 想复制一行，按 `Ctrl+C`。Vim 里用 `yy`；`Ctrl+C` 在文章配置里交给了 VSCode 复制。
- 想撤销，按 `Ctrl+Z`。Vim 里用 `u`；`Ctrl+Z` 是 VSCode 的撤销，也能用，但会混合两套撤销栈。

---

## 5. Stage 2：文本对象与可视化

**目标**：从“按字符/词编辑”升级到“按代码结构编辑”。

### 5.1 文本对象（text object）

文本对象必须和操作符一起用：`d`、`c`、`y`、`v` 等。

| 文本对象 | 选择范围 | 例子 |
|---|---|---|
| `iw` | 当前词内部（不含空白） | `ciw` 改词 |
| `aw` | 当前词 + 周围空白 | `daw` 删词和空格 |
| `iW` / `aW` | 当前 WORD（空白分隔） | |
| `i"` / `a"` | 双引号内部 / 含引号 | `ci"`、`da"` |
| `i'` / `a'` | 单引号内部 / 含引号 | `ci'` |
| `` i` `` / `` a` `` | 反引号内部 / 含反引号 | |
| `i(` / `a(` | 圆括号内部 / 含括号 | `ci(`、`da(` |
| `i[` / `a[` | 方括号内部 / 含括号 | `ci[` |
| `i{` / `a{` | 花括号内部 / 含括号 | `ci{` |
| `i<` / `a<` | 尖括号内部 / 含括号 | C++ 模板/头文件时可用 |
| `it` / `at` | 标签内部 / 含标签 | HTML/XML |
| `ip` / `ap` | 段落内部 / 含段落 | 注释块、文本块 |
| `ia` / `aa` | 函数参数内部 / 含分隔符 | VSCodeVim 的 argument object |
| `ii` / `ai` / `aI` | 当前缩进层级 | VSCodeVim 的 indent object |
| `ie` / `ae` | 整个 buffer 内部 / 含首尾空行 | VSCodeVim 的 textobj-entire |

**inner vs around**：

- `i` = inner，通常**不含**分隔符/空白；
- `a` = around，通常**包含**分隔符/空白。

例如：

```cpp
foo("hello", 42);
```

| 光标位置 | 命令 | 结果 |
|---|---|---|
| `hello` 内 | `ci"` | 改 `hello`，引号保留 |
| `hello` 内 | `da"` | 删除 `"hello"`（含引号） |
| `42` 上 | `cia` | 改 `42`，逗号保留 |
| `42` 上 | `daa` | 删除 `42,`（含分隔符） |
| `(` 内 | `ci(` | 改整个参数列表 |
| `(` 内 | `da(` | 删除括号及内部 |

> argument object 的默认分隔符是 `(`、`[` 和 `,`，可以在 `vim.argumentObjectOpeningDelimiters` 等设置里改。[^vimreadme]

### 5.2 可视模式

| 命令 | 作用 |
|---|---|
| `v` | 进入 Visual（按字符） |
| `V` | 进入 Visual Line（按行） |
| `Ctrl+V` | 进入 Visual Block（矩形块） |
| `o` | 在选区两端之间切换 |
| `gv` | 重新选中上一次可视选区 |
| `d` / `c` / `y` | 删除/修改/复制选区 |
| `>` / `<` | 缩进/反缩进选区 |
| `J` | 合并选中的行 |
| `gJ` | 合并选中行（不加空格） |
| `gU` / `gu` / `g~` | 选区转大写/小写/切换大小写 |
| `S{char}` | 用 surround 包裹选区（VSCodeVim 的 vim-surround） |
| `gc` | 注释/取消注释选区（VSCodeVim 的 commentary） |
| `:` | 对选区执行 Ex 命令（自动变成 `:'<,'>`） |

**Visual Block 的典型用途**：

- 给多行同时加 `//`：`Ctrl+V` 选中列 → `I//` → `Esc`。
- 给多行同时加后缀：`Ctrl+V` 选中列 → `A` → 输入 → `Esc`。
- 删除一列：`Ctrl+V` 选中 → `d`。
- 修改一列：`Ctrl+V` 选中 → `c` → 输入 → `Esc`。

### 5.3 VSCodeVim 的 surround / commentary

**surround**（默认开启 `vim.surround: true`）：[^vimreadme]

| 命令 | 作用 | 例子 |
|---|---|---|
| `ys{motion}{char}` | 给 motion 范围加包围 | `ysiw"` → `"word"` |
| `ds{char}` | 删除包围 | `ds"` → `word` |
| `cs{old}{new}` | 替换包围 | `cs"'` → `'word'` |
| `S{char}` | 可视模式下包裹选区 | 选中后 `S"` |

**commentary**：[^vimreadme]

| 命令 | 作用 |
|---|---|
| `gcc` | 注释/取消注释当前行 |
| `gc{motion}` | 注释 motion 范围，例如 `gc2j` |
| `gc` | 可视模式下注释选区 |
| `gC` | 块注释/取消块注释 |
| `gCi)` | 注释括号内部（块注释） |

### 5.4 VSCodeVim 特有的好用动作

| 命令 | 作用 | 说明 |
|---|---|---|
| `af` | 在 Visual 模式下逐层扩大选择 | README 的例子：`blah (foo [bar 'baz'])`，按 `vaf` 依次选 `baz`、`[bar 'baz']`、`(foo [bar 'baz'])` |
| `gb` | 在下一个匹配词上加光标（多光标） | 比 `Ctrl+D` 更稳；多光标是实验性功能 |
| `gh` | 显示 hover（类型、错误信息） | 文章正文列出的 `gh` 就是它 |
| `gq` | 重排文本/注释 | 对文档注释很好用 |
| `gd` | 跳转定义 | VSCodeVim 默认行为；文章改成侧边打开 |

### 5.5 在 C++ 里练习

用下面这段代码做练习（可以复制到 `practice.cpp`）：

```cpp
#include <iostream>
#include <string>
#include <vector>

struct Student {
    std::string name;
    int score;
};

double average(const std::vector<Student>& students) {
    int sum = 0;
    for (const auto& s : students) {
        sum += s.score;
    }
    return static_cast<double>(sum) / students.size();
}

int main() {
    std::vector<Student> students = {
        {"Alice", 90},
        {"Bob", 85},
        {"Carol", 95},
    };
    std::cout << average(students) << '\n';
}
```

练习清单：

1. 把 `sum` 改成 `total`：光标放在 `sum` 上，`ciwtotal<Esc>`。
2. 把 `average(students)` 的参数改掉：光标在括号内，`ci(`。
3. 把 `"Alice"` 改成 `"Alicia"`：`ci"`。
4. 把 `90` 改成 `92`：`ciw` 或 `r2`（如果只改一个字符）。
5. 给 `sum += s.score;` 加注释：`gcc`。
6. 给整个 `for` 循环加注释：光标在循环内，`gcip` 或 `V` 选中后 `gc`。
7. 把 `int score;` 用 `ysiw"` 包成 `"score"`？这不符合 C++ 语义，但可以练习 surround；练完 `u` 撤销。
8. 用 `vaf` 在 `average(students)` 上逐层扩大选择，观察选区变化。
9. 用 `Ctrl+V` 选中三行 `{"Alice", 90},` 的开头列，`I//` 加注释，再 `u` 撤销。
10. 用 `cia` 修改 `average(students)` 里的 `students` 参数。

**过关标准**：看到一段代码，能条件反射地选出“用哪个 text object”，而不是先想要按多少次 `h/l`。

---

## 6. Stage 3：搜索、替换、重复

**目标**：让“一次编辑”变成“批量编辑”。

### 6.1 搜索

| 命令 | 作用 |
|---|---|
| `/pattern` | 向下搜索 |
| `?pattern` | 向上搜索 |
| `n` | 下一个匹配 |
| `N` | 上一个匹配 |
| `*` | 搜索光标所在词（向下） |
| `#` | 搜索光标所在词（向上） |
| `:nohl` | 清除搜索高亮 |
| `Ctrl+N` | 文章配置的“清除高亮” |
| `vim.hlsearch` | 是否高亮所有匹配（文章为 true） |
| `vim.incsearch` | 是否边输入边预览（文章为 true） |

**在 C++ 里**：

- 把光标放在函数名上按 `*`，可以直接跳到下一次调用/声明。
- 按 `n` 连续跳，按 `N` 反向。
- 用 `gd`/`gh` 结合搜索，比在文件树里翻快得多。

### 6.2 替换（substitute）

| 命令 | 作用 |
|---|---|
| `:s/old/new/` | 当前行第一个匹配替换 |
| `:s/old/new/g` | 当前行全部替换 |
| `:%s/old/new/g` | 整个文件替换 |
| `:%s/old/new/gc` | 整个文件替换，每次确认 |
| `:'<,'>s/old/new/g` | 可视选区替换（在 Visual 模式按 `:` 会自动加范围） |
| `:%s/\<word\>/new/g` | 只替换完整单词 |
| `&` | 重复上一次 `:s`（当前行） |
| `@:` | 重复上一次 Ex 命令 |

例子：

```vim
:%s/\<sum\>/total/g
:%s/"Alice"/"Alicia"/g
```

**VSCodeVim 的替换设置**：

- `vim.inccommand` 默认 `replace`，输入替换命令时会预览效果。
- `vim.gdefault` 默认 `false`，所以 `:s/old/new/` 只替换第一个；要全部替换必须加 `g`。
- `vim.ignorecase` 默认 `true`，`vim.smartcase` 默认 `true`：搜索默认忽略大小写，但模式里出现大写字母时区分大小写。

> **跨文件替换**：VSCodeVim 的 Ex 命令是子集，不要假定 `:g`、`:vimgrep`、`:copen` 都能用。跨文件替换优先用 VSCode 原生 `Ctrl+Shift+H`（Replace in Files），它更稳、更快。[^vscodekeys]

### 6.3 重复

| 命令 | 作用 |
|---|---|
| `.` | 重复上一次修改（最重要的 Vim 键之一） |
| `;` | 重复上一次 `f/F/t/T` |
| `,` | 反向重复 |
| `n` / `N` | 重复搜索 |
| `@:` | 重复上一次 Ex 命令 |
| `&` | 重复上一次 `:s` |
| `@@` | 重复上一次宏 |

**`.` 的威力**：

```text
ciwtotal<Esc>   把当前词改成 total
n               下一个 sum
.               重复修改
n               再下一个
.               再重复
```

这比写一个循环还快，而且不用离开 Normal 模式。

### 6.4 标记（marks）

| 命令 | 作用 |
|---|---|
| `ma` | 在当前位置设置标记 `a` |
| `` `a `` | 跳到标记 `a` 的精确位置 |
| `'a` | 跳到标记 `a` 所在行的第一个非空白字符 |
| `mA` | 设置全局标记 `A`（可跨文件） |
| `''` | 跳回上一次跳转的位置 |
| `'.` | 跳到上一次修改的位置 |
| `` `. `` | 跳到上一次修改的精确位置 |
| `'<` / `'>` | 上一次可视选区的开始/结束 |
| `:marks` | 查看所有标记 |

**用途**：在长文件里标记“等会儿要回来的地方”；`ma` 设置，`` `a `` 跳回。比滚轮可靠。

### 6.5 跳转列表与改动列表

| 命令 | 作用 |
|---|---|
| `Ctrl+O` | 跳到上一个跳转位置（jump list 后退） |
| `Ctrl+I` | 跳到下一个跳转位置（jump list 前进） |
| `:jumps` | 查看跳转列表 |
| `g;` | 跳到上一次修改的位置（change list 后退） |
| `g,` | 跳到下一次修改的位置（change list 前进） |

**典型用法**：

```text
gd          打开定义
Ctrl+O      回到刚才的位置
```

或者：

```text
ciwfoo      改一个词
g;          回到修改前
```

### 6.6 宏（macro）

| 命令 | 作用 |
|---|---|
| `qa` | 开始录制宏到寄存器 `a` |
| `q` | 停止录制 |
| `@a` | 播放宏 `a` |
| `@@` | 重复上一次播放 |
| `5@a` | 播放 5 次 |
| `qA` | 追加录制到宏 `a` |
| `:normal @a` | 对范围执行宏（VSCodeVim 支持 `:normal`） |

**例子：给多行加后缀**

```text
qa         开始录制
A;<Esc>    行尾加分号
j          下一行
q          停止
3@a        再执行 3 次
```

**例子：注释多行**

```text
qa
0i// <Esc>
j
q
@a
```

**注意**：录制宏时尽量使用“可重复”的动作（`0`、`f`、`w`、`A`），避免依赖当前列位置；否则换一行就错位。

### 6.7 寄存器（registers）

| 寄存器 | 作用 |
|---|---|
| `"` | 默认寄存器（最近一次删除/复制） |
| `"0` | 最近一次 yank 的内容 |
| `"1`–`"9` | 删除历史（带行号的删除） |
| `"a`–`"z` | 命名寄存器 |
| `"_` | 黑洞寄存器（删除不覆盖默认寄存器） |
| `"+` | 系统剪贴板 |
| `"*` | 系统剪贴板（X11 选择区；Windows 上通常与 `+` 类似） |
| `:reg` | 查看寄存器内容 |

例子：

```text
"ayy       把当前行复制到寄存器 a
"ap        粘贴寄存器 a
"_dd       删除当前行，但不覆盖默认寄存器
"+y        复制到系统剪贴板
"0p        粘贴最近一次 yank（不受删除影响）
```

> 文章开启了 `"vim.useSystemClipboard": true`，所以普通 `y`/`p` 已经和系统剪贴板互通；`"a` 等命名寄存器仍然可用。

### 6.8 VSCodeVim 的 Ex 命令边界

VSCodeVim 实现了常用 Ex 命令，例如 `:s`、`:normal`、`:sort`、`:marks`、`:reg`、`:jumps`、`:redo`、`:undo`、`:bd`、`:e`、`:sp`、`:vsp`、`:only` 等。[^vimsource]

但不要假定它和 Vim 完全一样：

- `:help` 不保证可用；查帮助用 [vimhelp.org](https://vimhelp.org/) 或本机 Vim 的 `:help`。
- `:g`、`:vimgrep`、`:copen` 等全局/quickfix 工作流不是它的强项；跨文件搜索替换用 VSCode 原生功能。
- `.vimrc` 支持是实验性的，而且**只支持 remap**，不支持完整 Vimscript/插件。本文使用 `settings.json`，不要混用一整套 `.vimrc`。[^vimreadme]

### 6.9 EasyMotion（文章已启用）

文章把 `"vim.easymotion": true` 打开了，但正文没有展开用法。EasyMotion 适合**长距离跳转**：按下入口后，屏幕上会给候选位置打标记，你按标记字母跳过去。因为文章的 leader 是空格，所以 `<leader><leader>` 就是**连按两次空格**。[^vimreadme]

| 命令 | 作用 |
|---|---|
| `Space Space w` | 跳到下一个词首 |
| `Space Space b` | 跳到上一个词首 |
| `Space Space e` | 跳到下一个词尾 |
| `Space Space ge` | 跳到上一个词尾 |
| `Space Space j` | 跳到下一行行首 |
| `Space Space k` | 跳到上一行行首 |
| `Space Space s{char}` | 搜索字符并跳转 |
| `Space Space f{char}` | 行内向右找字符并跳转 |
| `Space Space F{char}` | 行内向左找字符并跳转 |
| `Space Space t{char}` | 到字符前（向右） |
| `Space Space T{char}` | 到字符前（向左） |
| `Space Space l` | 跳到词首/词尾、camelCase、`_` 后等位置（向前） |
| `Space Space h` | 同上（向后） |
| `Space Space / {char}... Enter` | 搜索 n 个字符并跳转 |

用法示例：想看远处某个 `average`，按 `Space Space w`，屏幕上所有词首出现标记；按对应字母即可。短距离移动仍然用 `w/b/e/f/t`，不要为了炫技每次都开 EasyMotion。

---

## 7. Stage 4：窗口、缓冲区、VSCode 导航

**目标**：不碰鼠标完成“打开文件、分屏、切组、看错误、开终端”。

### 7.1 Vim 窗口命令

| 命令 | 作用 |
|---|---|
| `:sp` | 水平分屏 |
| `:vsp` | 垂直分屏 |
| `Ctrl+W s` | 水平分屏 |
| `Ctrl+W v` | 垂直分屏 |
| `Ctrl+W h/j/k/l` | 移到左/下/上/右窗口 |
| `Ctrl+W w` | 下一个窗口 |
| `Ctrl+W c` | 关闭当前窗口 |
| `Ctrl+W o` | 只保留当前窗口 |
| `Ctrl+W =` | 等分窗口 |
| `Ctrl+W +` / `Ctrl+W -` | 增高/降低窗口 |
| `:only` | 关闭其他窗口 |
| `:bd` | 关闭当前缓冲区 |
| `:e file` | 打开文件 |
| `gt` / `gT` | 下一个/上一个标签页（Vim 原生；文章用 `s h/s l` 覆盖） |

> VSCodeVim 把这些窗口命令映射到 VSCode 的编辑器组。若某个命令不生效，用 VSCode 原生等价键（见 7.3）。

### 7.2 文章的分屏/标签映射

| 文章键 | 实际动作 |
|---|---|
| `s n` | `<C-w>v`：在右侧新视图打开当前标签页 |
| `s c` | `<C-w>c`：关闭当前标签页/编辑器 |
| `s h` | `gT`：切换到左侧标签页 |
| `s l` | `gt`：切换到右侧标签页 |
| `s s` | `workbench.action.navigateEditorGroups`：在编辑器组之间切换 |
| `z z` | `workbench.action.toggleZenMode`：进入/退出禅模式 |

> 这些是**文章自定义**，不是 Vim 原生语义。`s` 作为前缀还有一个副作用：单独按 `s`（Vim 的“替换字符并进入 Insert”）可能要先等 `vim.timeout`（默认 1000ms）才执行。如果你常用 `s`，可以把这组映射改到 `<leader>s...`，或把 `vim.timeout` 调小。

### 7.3 VSCode 全键盘导航表

以下快捷键来自 VSCode 官方 Windows 快捷键 PDF / 文档。[^vscodepdf]

#### 打开与命令

| 快捷键 | 作用 |
|---|---|
| `Ctrl+P` | Quick Open，按文件名打开 |
| `Ctrl+Shift+P` / `F1` | 命令面板 |
| `Ctrl+G` | 跳到行号 |
| `Ctrl+Shift+O` | 跳到文件内符号 |
| `Ctrl+T` | 跳到工作区符号 |
| `Ctrl+K Ctrl+S` | 打开键盘快捷键编辑器 |
| `Ctrl+,` | 打开设置 |

#### 编辑器组与标签

| 快捷键 | 作用 |
|---|---|
| `Ctrl+\` | 拆分编辑器 |
| `Ctrl+1/2/3` | 聚焦第 1/2/3 个编辑器组 |
| `Ctrl+K Ctrl+Left/Right` | 聚焦上一个/下一个编辑器组 |
| `Ctrl+W` / `Ctrl+F4` | 关闭当前编辑器 |
| `Ctrl+Shift+T` | 重新打开刚关闭的编辑器 |
| `Ctrl+Tab` | 下一个编辑器 |
| `Ctrl+Shift+Tab` | 上一个编辑器 |
| `Alt+Left` / `Alt+Right` | 后退/前进（导航历史） |
| `Ctrl+K Z` | 禅模式（`Esc Esc` 退出） |

#### 侧边栏与面板

| 快捷键 | 作用 |
|---|---|
| `Ctrl+B` | 开关侧边栏 |
| `Ctrl+0` | 聚焦侧边栏（文章也使用；官方 PDF 之外，VSCode 默认有该命令） |
| `Ctrl+Shift+E` | 聚焦资源管理器 |
| `Ctrl+Shift+F` | 聚焦搜索 |
| `Ctrl+Shift+G` | 聚焦源代码管理 |
| `Ctrl+Shift+D` | 聚焦调试 |
| `Ctrl+Shift+X` | 聚焦扩展 |
| `Ctrl+Shift+M` | 聚焦问题面板 |
| `Ctrl+Shift+U` | 聚焦输出面板 |
| `` Ctrl+` `` | 显示/隐藏集成终端 |
| `` Ctrl+Shift+` `` | 新建终端 |
| `Ctrl+Shift+5` | 拆分终端 |

> **关于 `Ctrl+0` 后 `j/k` 导航**：文章正文说聚焦侧边栏后可以用 `j/k` 上下移动、回车展开/打开。实际是否生效取决于 VSCode 列表控件是否接受 `j/k`；默认更可靠的是**方向键 + Enter**。如果 `j/k` 无效，不是配置坏了，用方向键即可。

#### 编辑与语言功能

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Space` | 触发补全 |
| `Ctrl+Shift+Space` | 参数提示 |
| `Shift+Alt+F` | 格式化文档 |
| `F12` | 跳转定义 |
| `Alt+F12` | 预览定义 |
| `Ctrl+K F12` | 在侧边打开定义 |
| `Shift+F12` | 查找引用 |
| `F2` | 重命名符号 |
| `Ctrl+.` | 快速修复 |
| `Ctrl+K Ctrl+I` | 显示 hover（等价于 `gh` 的 VSCode 原生方式） |
| `F8` / `Shift+F8` | 下一个/上一个错误或警告 |

#### 构建与调试

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+B` | 运行构建任务（需要 `tasks.json`/默认构建任务） |
| `F9` | 切换断点 |
| `F5` | 开始/继续调试 |
| `Shift+F5` | 停止调试 |
| `F10` | 单步跳过 |
| `F11` | 单步进入 |
| `Shift+F11` | 单步跳出 |

#### 搜索替换

| 快捷键 | 作用 |
|---|---|
| `Ctrl+F` | 当前文件查找 |
| `Ctrl+H` | 当前文件替换 |
| `Ctrl+Shift+F` | 全工作区查找 |
| `Ctrl+Shift+H` | 全工作区替换 |
| `F3` / `Shift+F3` | 下一个/上一个匹配 |
| `Alt+Enter` | 选中所有匹配项 |
| `Ctrl+D` | 添加下一个匹配到多选（VSCode 原生；VSCodeVim 的 `Ctrl+D` 行为见第 10 章） |

### 7.4 纯键盘文件导航流程

```text
Ctrl+P           输入文件名，回车打开
Ctrl+Shift+O     输入符号名，跳到函数/类
Ctrl+Shift+F     全项目搜索
F8               跳到下一个错误
Ctrl+`           打开终端
Ctrl+Shift+5     拆分终端
Ctrl+B           开关侧边栏
Ctrl+0           聚焦侧边栏，方向键 + Enter
Ctrl+\           分屏
Ctrl+1/2/3       切编辑器组
Ctrl+W           关闭
Ctrl+Shift+T     重新打开
```

**练习**：打开一个 C++ 工程，只用键盘完成：

1. 打开头文件。
2. 打开对应源文件并垂直分屏。
3. 在头文件里搜索一个函数名。
4. 跳到定义，再返回。
5. 打开终端，运行一次构建。
6. 打开问题面板，跳到第一个错误。
7. 关闭分屏，重新打开刚关闭的文件。

### 7.5 鼠标动作 → 键盘替代

| 你原来会点/拖 | 改用 |
|---|---|
| 点文件树里的文件 | `Ctrl+P` 输入文件名 |
| 点编辑器标签 | `Ctrl+Tab`、`Ctrl+1/2/3` |
| 点侧边栏图标 | `Ctrl+B`、`Ctrl+0`、`Ctrl+Shift+E/F/G/D/X` |
| 拖分屏边框 | `Ctrl+\`、`:sp`、`:vsp` |
| 点终端 | `` Ctrl+` ``、`Ctrl+Shift+5` |
| 点构建按钮 | `F7`（CMake）、`Ctrl+Shift+B`（任务） |
| 点调试按钮 | `F5`、`Shift+F5` |
| 点行号下断点 | `F9` |
| 点红色波浪线 | `F8`、`Ctrl+Shift+M`、`Ctrl+.` |
| 点函数名看定义 | `F12`、`gd`、`Ctrl+K F12` |
| 点“查找引用” | `Shift+F12` |
| 点“重命名” | `F2`、`rn` |
| 点“格式化” | `Shift+Alt+F`、`ff` |
| 点搜索图标 | `Ctrl+Shift+F` |
| 点“全部保存” | `Ctrl+K S` |
| 点“关闭” | `Ctrl+W` |
| 点“重新打开” | `Ctrl+Shift+T` |
| 点禅模式 | `Ctrl+K Z`、文章 `zz` |

> 这张表就是你“戒鼠标”的路线图。每次手要伸向鼠标时，先扫一眼这里。

---

## 8. Stage 5：C++ 全键盘工作流

**目标**：把 Vim 的编辑效率接到 C++ 的“编辑 → 构建 → 错误 → 调试”闭环上。

### 8.1 推荐的扩展组合

| 扩展 | 角色 |
|---|---|
| VSCodeVim | 模态编辑 |
| clice | C++ 语言服务：补全、hover、定义/实现/类型定义、引用、重命名、格式化、诊断、调用/类型层级、重构 |
| CMake Tools | 配置、构建、选择目标、启动/调试 |
| cpptools | 调试适配器（`cppdbg`/`cppvsdbg`）；IntelliSense 关闭 |
| CMake | 生成 `compile_commands.json` |

你机器上的实际配置是：

- `vscodevim.vim 1.33.1`
- `ms-vscode.cmake-tools 1.25.10`
- `clice-io.clice 1.2.0`
- `ms-vscode.cpptools 1.35.6`
- `C_Cpp.intelliSenseEngine: "disabled"`
- `cmake.copyCompileCommands: "${workspaceFolder}/compile_commands.json"`（可选）

这套组合的思路是：**clice 负责 C++ 智能功能，cpptools 只保留调试适配器，CMake Tools 负责构建/调试入口**。

> clice 会检测同时运行的 cpptools、clangd、ccls，并提示关闭它们的语言功能；cpptools 的调试器会保留。既然你选择 clice，建议直接卸载/禁用 `vscode-clangd`，并删掉 `clangd.arguments`，避免两套补全/诊断互相打架。[^cliceext]
>
> clice 1.x 仍较新；如果遇到崩溃、卡住或异常补全，先看 `clice` 输出通道和 `<workspace>/.clice/logs/` 的日志，再决定是否回退或报 issue。

### 8.2 让 clice 拿到 `compile_commands.json`

clice 需要编译数据库来理解工程。CMake Tools 默认 `cmake.exportCompileCommandsFile: true`，会在构建目录生成 `build/compile_commands.json`；clice 默认搜索项目根目录及其一级子目录（如 `build/`），所以通常**不需要**把数据库复制到根目录。[^cmake][^cmakesettings][^clice]

一个最小配置：

```jsonc
{
  // CMake Tools 默认 true；显式写出便于确认
  "cmake.exportCompileCommandsFile": true,

  // 可选：复制到工程根目录，方便其他工具；clice 也能直接读 build/
  "cmake.copyCompileCommands": "${workspaceFolder}/compile_commands.json",

  // cpptools 只保留调试器，语言功能交给 clice
  "C_Cpp.intelliSenseEngine": "disabled",

  // clice 默认开启；显式写出便于排查
  "clice.enable": true,

  // 需要排查 LSP 流量时改为 verbose
  "clice.trace.server": "off"
}
```

如果你不用 CMake Tools，直接用 CMake：

```bash
cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
```

> `CMAKE_EXPORT_COMPILE_COMMANDS=ON` 只对 Makefile/Ninja 生成器有效；如果你用 Visual Studio 生成器，需要用 `catter` 等工具另外生成编译数据库。[^clice]

> 如果你的编译器是 MSYS2/Cygwin，clice 找不到它的运行时时，用 `clice.serverEnv` 把运行时的 `bin` 加到 `PATH`（路径按实际安装位置改）：

```jsonc
{ "clice.serverEnv": { "PATH": "C:\\msys64\\ucrt64\\bin;${env:PATH}" } }
```

配置步骤：

1. 卸载/禁用 `vscode-clangd` 扩展，删除 `settings.json` 里的 `clangd.arguments`。
2. 用 CMake Tools 选择 Kit（`CMake: Select a Kit`）→ 运行 `CMake: Configure`。
3. 确认 `build/compile_commands.json`（或你复制到的根目录）存在。
4. clice 默认会找到它；如果构建目录在更深/非标准位置，用 `clice.toml` 指定：

```toml
# clice.toml
[[rules]]
compile_commands = ["out/release"]
```

5. 如果有些源文件不在编译数据库里（例如非 CMake 生成的代码、特殊工具链），用 `default_command` 兜底：

```toml
# clice.toml
[[rules]]
patterns = ["src/**", "include/**"]
default_command = "clang++ -std=c++20 -Iinclude"
```

6. 如果 clice 没反应：执行 `clice: Restart Language Server`；看 `clice` 输出通道，日志默认在 `<workspace>/.clice/logs/`。
7. 如果仍然没有跳转/诊断：用 `clice.showCompileCommand` 看该文件实际使用的编译命令，检查它来自哪条 `compile_commands.json` 或 rule。

> clice **不读取 `.clangd`**。如果你是从 clangd 迁移，按下面的清单清理旧 workaround。

#### 8.2.1 从 clangd 迁移的清理清单

| clangd 时代的做法 | 在 clice 下 |
|---|---|
| `clangd.arguments` / `--compile-commands-dir` | 删除；clice 自动搜索根目录和一级子目录 |
| `--query-driver` | 不需要；clice 会询问每个编译命令实际的编译器 |
| `.clangd` 的 `CompileFlags` / `If` | 迁移到 `clice.toml` 的 `[[rules]]`（`patterns`、`append`、`remove`、`compile_commands`） |
| 为头文件手工加 `compile_commands.json` 条目 | 通常可删；clice 用包含该头文件的源文件上下文来编译头文件 |
| 为 clangd 做符号链接 `compile_commands.json` | 通常可删；clice 搜索一级子目录，非标准位置用 rule 指定 |
| 为 clang 删除 GCC/cl/nvcc 特有 flag | 不需要；clice 按原编译器的语义读取这些命令 |

> 这些结论来自 clice 官方配置指南的 “Coming from clangd” 一节。[^clicemigrate]

### 8.3 C++ 导航地图

| 操作 | 文章/VSCodeVim | VSCode 原生 | clice 说明 |
|---|---|---|---|
| 看 hover | `gh` | `Ctrl+K Ctrl+I` | clice 的 hover；类型、错误、文档 |
| 跳定义 | `gd`（侧边打开） | `F12` / `Ctrl+K F12` | clice 的 definition；文章用 `editor.action.revealDefinitionAside` |
| 看实现 | `gi`（侧边打开） | 命令面板 `Go to Implementation` | clice 的 implementation；模板/依赖调用也有帮助 |
| 看类型定义 | `gt`（侧边打开） | 命令面板 `Go to Type Definition` | clice 的 type definition；对 `auto`、模板很有用 |
| 看引用 | — | `Shift+F12` | clice 的 references |
| 调用层级 | — | `Shift+Alt+H` | clice 的 call hierarchy |
| 类型层级 | — | 命令面板 `Peek Type Hierarchy` | clice 的 type hierarchy；默认键位见下方说明 |
| 重命名 | `rn` | `F2` | clice 的 rename，跨文件 |
| 格式化 | `ff` | `Shift+Alt+F` | clice 的 formatting；用 clang-format，含 include 排序 |
| 头/源切换 | `Alt+O` | — | clice 扩展提供 `clice.switchSourceHeader`（`Alt+O`）；cpptools 的 Alt+O 在 IntelliSense 关闭时不生效 |
| 文件符号 | — | `Ctrl+Shift+O` | clice 的 document symbols |
| 工作区符号 | — | `Ctrl+T` | clice 的 workspace symbols（依赖索引） |
| 切换编译上下文 | — | 命令面板 `clice: Switch Compilation Context` | 头文件有多个编译上下文时 |
| 切换构建配置 | — | 命令面板 `clice: Switch Build Configuration` | `clice.toml` 声明 build configurations 时 |
| 查看编译命令 | — | 命令面板 `clice: Show Compile Command` | 排查某个文件实际使用的 flags |
| 返回 | `Ctrl+O` | `Alt+Left` | 跳转历史 |
| 改动列表 | `g;` / `g,` | — | 回到刚才修改的地方 |

> **类型层级的键位**：VSCode 的 `editor.showTypeHierarchy` **默认没有绑定键位**；clangd 扩展以前把 `Shift+Alt+T` 绑到了 `clangd.typeHierarchy`。改用 clice 后，如果你还想用 `Shift+Alt+T`，在 `keybindings.json` 加下面这条：

```jsonc
{ "key": "shift+alt+t", "command": "editor.showTypeHierarchy", "when": "editorTextFocus" }
```

> **`gd`/`gi`/`gt` 的三层含义**：Vim 原生 `gd` 是“跳到本地声明”，VSCodeVim 默认把 `gd` 用作“跳转定义”，文章又把它改成“侧边打开定义”。`gi`/`gt` 在 Vim 原生里分别是“回到上次插入位置”和“下一个标签页”，文章把它们改成了“打开实现/类型定义”。学习时要知道自己在用哪一层，别把文章映射当成 Vim 原生。

### 8.4 C++ 编辑地图

| 场景 | 命令 | 说明 |
|---|---|---|
| 改变量名 | `ciwnewName<Esc>` | 当前词 |
| 改字符串 | `ci"` / `ci'` | 引号内部 |
| 改函数参数 | `cia` | 当前参数 |
| 删函数参数 | `daa` | 含分隔符 |
| 改括号内表达式 | `ci(` / `ci{` / `ci[` | 括号内部 |
| 改模板参数 | `ci<` | 尖括号内部（注意嵌套 `>`） |
| 注释一行 | `gcc` | VSCodeVim commentary |
| 注释一块 | `gc{motion}` / `V` + `gc` | |
| 块注释 | `gC` / `gCi)` | |
| 加引号/括号 | `ysiw"` / `ysiw)` | surround |
| 换引号 | `cs"'` | surround |
| 去引号 | `ds"` | surround |
| 格式化 | `ff` | VSCode format document |
| 重命名 | `rn` | VSCode rename |
| 重复修改 | `.` | 配合 `n` 使用 |
| 多光标 | `gb` | VSCodeVim 的加光标 |
| 逐层选择 | `vaf` | 选中函数调用/括号块 |

#### clice 重构命令（`Ctrl+.` / 命令面板）

clice 的 code action 覆盖面很大：`Ctrl+.` 会列出当前上下文可用的重构；下面这些也都能在命令面板里直接搜到，必要时可以绑键。命令 ID 来自扩展 1.2.0 的 `package.json`。

| 场景 | 命令 ID |
|---|---|
| 在源文件生成头文件里的声明对应的定义 | `clice.refactor.rewrite.define.outOfLine` |
| 补齐类中缺失的成员定义 | `clice.refactor.rewrite.define.missing` |
| 实现所有纯虚函数 | `clice.refactor.rewrite.implementPureVirtuals` |
| 生成按成员初始化的构造函数 | `clice.refactor.rewrite.generateMemberwiseConstructor` |
| 改签名并同步所有调用点 | `clice.refactor.rewrite.changeSignature` |
| 提取变量 | `clice.refactor.extract.variable` |
| 提取函数 | `clice.refactor.extract.function` |
| 内联变量 | `clice.refactor.inline.variable` |
| 给 `switch` 补齐枚举分支 | `clice.refactor.rewrite.populateSwitch` |
| 展开 `auto` 推导出的类型 | `clice.refactor.rewrite.expandDeducedType` |
| 给调用参数加名字注释 | `clice.refactor.rewrite.argumentComments` |
| 删除未使用函数 | `clice.refactor.rewrite.removeUnusedFunction` |
| 交换 `if`/`else` 分支 | `clice.refactor.rewrite.swapIfBranches` |
| 去掉多余大括号 | `clice.refactor.rewrite.removeBraces` |
| 切换原始字符串字面量 | `clice.refactor.rewrite.toggleRawString` |
| 改成指定初始化器 | `clice.refactor.rewrite.designatedInitializers` |
| 按声明顺序重排定义 | `clice.refactor.rewrite.reorderDefinitions` |

> 这些命令只在对应上下文可用；命令面板里能看到全部，`Ctrl+.` 只显示当前光标位置能做的动作。具体行为见 clice 的 Code Action 文档。[^cliceaction]

### 8.5 构建

#### CMake Tools 的默认键

| 快捷键 | 命令 | 说明 |
|---|---|---|
| `F7` | `cmake.build` | 构建默认目标 |
| `Shift+F7` | `cmake.buildWithTarget` | 选择目标构建 |
| `Shift+F5` | `cmake.debugTarget` | 调试当前启动目标（不在调试中时） |
| `Ctrl+Shift+F5` | `cmake.launchTarget` | 不调试直接运行（CMake 工程、非调试中） |

> 在调试会话中，`Shift+F5` 仍然是 VSCode 的“停止调试”。CMake Tools 的绑定有 `when` 条件，不会在调试中抢停止键。[^cmakedebug]

#### VSCode 原生构建任务

如果你有 `tasks.json` 或默认构建任务：

```text
Ctrl+Shift+B    运行构建任务
```

#### 文章/本机的 `Ctrl+R`

文章原配置：

```jsonc
{ "key": "ctrl+r", "command": "xmake.onBuildRun", "when": "editorLangId == cpp" }
```

你的本机已改为：

```jsonc
{ "key": "ctrl+r", "command": "cmake.build", "when": "editorLangId == cpp" }
```

建议再加上 `vim.mode == 'Normal'`，并把默认的 Open Recent 解绑：

```jsonc
{ "key": "ctrl+r", "command": "-workbench.action.openRecent" },
{ "key": "ctrl+r", "command": "cmake.build", "when": "editorLangId == cpp && vim.mode == 'Normal'" }
```

### 8.6 调试

| 快捷键 | 作用 |
|---|---|
| `F9` | 切换断点 |
| `F5` | 开始/继续 |
| `F10` | 单步跳过 |
| `F11` | 单步进入 |
| `Shift+F11` | 单步跳出 |
| `Shift+F5` | 停止 |
| `Ctrl+Shift+M` | 问题面板 |
| `F8` / `Shift+F8` | 下一个/上一个错误 |

CMake Tools 的调试流程：

1. `CMake: Select a Kit`。
2. `CMake: Configure`。
3. 选择启动目标（CMake Tools 侧边栏的 Launch 节点，或 `CMake: Set Launch Target`）。
4. `Shift+F5` 开始调试（或 `F5`，取决于你的 launch 配置）。
5. `F9` 下断点，`F5` 继续，`F10/F11` 单步。
6. `Shift+F5` 停止。

> 如果你用 `launch.json`，确保 `program` 指向 CMake 的启动目标路径；CMake Tools 文档给了 `${command:cmake.launchTargetPath}` 的写法。[^cmakedebug]

### 8.7 一个完整的 C++ 循环

场景：给 `Student` 增加一个 `grade()` 方法，并在 `main` 里调用。

```text
1. Ctrl+P            打开 student.h
2. /grade            搜索是否已有
3. o 或 O            新开一行，写声明
4. Ctrl+P            打开 student.cpp
5. gd / gi / gt      跳到声明/实现/类型定义（文章映射）
6. ciw / ci( / cia   改参数、改类型、改调用
7. rn                重命名符号（或 F2）
8. ff                格式化（或 Shift+Alt+F）
9. F7                构建（CMake Tools）
10. F8               跳到下一个错误
11. Ctrl+.           快速修复
12. F9               下断点
13. F5               调试
14. F10 / F11        单步
15. Shift+F5         停止
16. Ctrl+O           回到刚才的编辑位置
17. g;               回到上一次修改
```

这个循环练熟后，你会发现鼠标只在“看网页文档”时还需要。

### 8.8 可选的 C++ 专用映射

如果你不想占用 `Ctrl+R`，可以把构建/运行/头文件切换放到 `<leader>` 前缀（空格）：

```jsonc
"vim.normalModeKeyBindingsNonRecursive": [
  // 构建
  { "before": ["<leader>", "b"], "commands": ["cmake.build"] },
  // 运行（不调试）
  { "before": ["<leader>", "r"], "commands": ["cmake.launchTarget"] },
  // 头/源切换（clice）
  { "before": ["<leader>", "h"], "commands": ["clice.switchSourceHeader"] },
  // 切换编译上下文（头文件有多个上下文时）
  { "before": ["<leader>", "x"], "commands": ["clice.switchContext"] },
  // 切换构建配置（clice.toml 声明 configurations 时）
  { "before": ["<leader>", "B"], "commands": ["clice.switchConfiguration"] },
  // 配置
  { "before": ["<leader>", "c"], "commands": ["cmake.configure"] }
]
```

注意不要和文章已有的 `<leader>d`（删除行）冲突；调试仍用 `F5`/`Shift+F5` 即可。

> 这些命令 ID 来自 CMake Tools / clice 扩展的 `package.json`；如果你安装了不同版本，命令 ID 可能变化，以扩展文档为准。[^cmake][^cliceext]

### 8.9 单文件 C++ 的快捷方式

如果你经常写 LeetCode 式的单文件 C++，cpptools 提供了：

- `C_Cpp.BuildAndRunFile`
- `C_Cpp.BuildAndDebugFile`

可以把它们绑到 `<leader>r` / `<leader>d`（注意 `<leader>d` 与文章冲突，需另选键），或者在命令面板里直接运行。它们依赖 cpptools 的构建配置；CMake 工程仍建议用 CMake Tools。

---

## 9. 14 天训练计划

> 每天 20–30 分钟，**80% 时间在真实代码上练**，20% 看资料。不要一次学 20 个新命令。  
> 这张表是本文给出的练习建议，不是官方课程；请按自己的工程节奏调整。

| 天数 | 主题 | 练习内容 | 过关标准 |
|---|---|---|---|
| Day 1 | 生存 | `vimtutor zh` 第一章；`i/a/A/o/O`、`Esc`、`:w/:q`、`x/dd/yy/p/u` | 不看笔记完成打开/编辑/保存/退出 |
| Day 2 | 移动 | `w/b/e`、`0/^/$`、`gg/G`、`f/t/;/,`、`%`、计数 | 10 分钟不碰方向键 |
| Day 3 | 操作符 | `dw/d$/dd/cw/cc/yy/p`、`D/C`、`u`/`:redo`、`.` | 用动词+名词完成 20 次编辑 |
| Day 4 | 文本对象 | `iw/aw`、`i(/a(`、`i"/a"`、`ciw/ci(/ci"/cia` | 重构一个函数的参数和字符串 |
| Day 5 | 可视化 | `v/V/Ctrl+V`、`o/gv`、`>/<`、`J/gJ`、`gcc/gc/gC` | 用块选择批量注释/改列 |
| Day 6 | 搜索替换 | `/ ? n N * #`、`:s`、`:%s`、`&`、`:nohl` | 完成一次全文件替换 |
| Day 7 | 宏/标记 | `qa/q/@a/@@`、`ma` / `` `a ``、`Ctrl+O/I`、`g;/g,` | 用宏处理 20 行重复代码 |
| Day 8 | VSCode 导航 | `Ctrl+P`、`Ctrl+Shift+P`、`Ctrl+Shift+O`、`F8`、`Ctrl+Shift+M` | 不用鼠标打开文件/符号/错误 |
| Day 9 | 窗口/终端 | `Ctrl+\`、`Ctrl+1/2/3`、`Ctrl+W`、`` Ctrl+` ``、`Ctrl+Shift+5` | 搭出“头文件+源文件+终端”三栏 |
| Day 10 | C++ 导航 | `gd/gh/gi/gt`、`F12/Alt+F12/Shift+F12`、`Alt+O`、`rn/ff`、`Ctrl+.` | 在一个类里完成定义/引用/重命名/重构 |
| Day 11 | 构建 | `F7`、`Shift+F7`、`Ctrl+Shift+B`、`Ctrl+R` | 从改代码到构建成功 |
| Day 12 | 调试 | `F9/F5/F10/F11/Shift+F11/Shift+F5` | 单步走完一个函数 |
| Day 13 | 综合 | 用全键盘完成一个小功能：改接口→改调用→构建→修错→调试 | 全程不碰鼠标 |
| Day 14 | 复盘 | 统计鼠标/方向键次数；复习错题；整理自己的速查表 | 形成下一周练习清单 |

### 9.1 练习资源（按用途）

| 资源 | 适合 | 说明 |
|---|---|---|
| `vimtutor` | 第一天 | Vim 官方交互教程，25–30 分钟；最权威的起点 |
| [OpenVim](https://www.openvim.com/) | 零基础 | 浏览器交互式教程，边看边按 |
| [Vim Adventures](https://vim-adventures.com/) | 零基础/娱乐 | 游戏化学习 `hjkl` 等；是否付费/试玩以官网为准 |
| [MIT Missing Semester: Editors (Vim)](https://missing.csail.mit.edu/2020/editors/) | 理解理念 | 讲模式、语法、组合、窗口；有演示 |
| [Learn Vim (the Smart Way)](https://github.com/iggredible/Learn-Vim) | 系统学习 | 免费书，章节结构清晰 |
| [vim-galore](https://github.com/mhinz/vim-galore) | 查漏补缺 | 全面参考，不适合从头读到尾 |
| [VimGolf](https://www.vimgolf.com/) | 进阶 | 用最少按键完成文本变换，练“最短路径”思维 |
| [vimhelp.org](https://vimhelp.org/) | 查权威帮助 | Vim 官方帮助的在线版；配合 `:help` 使用 |
| [vimcdoc](https://github.com/yianwillis/vimcdoc) | 中文帮助 | Vim 帮助的中文翻译项目 |

### 9.2 刻意练习的方法

> Vim 官方 `vimtutor` 明确说它的设计思路是“在使用中学习”，只读不练会很快遗忘；MIT 课程也把 Vim 描述成可组合的编辑语言。所以下面的方法以“动手重复”为核心，而不是背完整张表。[^vimtutor][^mit]

1. **一次只练一个动作**：今天只练 `ciw`，在真实代码里用 20 次。
2. **先正确，后速度**：不要为了快而按错；肌肉记忆来自正确重复。
3. **记录卡壳点**：每次不知道按什么，就在便签记下“场景 → 想要的命令”，晚上查。
4. **禁止“辅助”**：练习时段内不碰鼠标、不用方向键；实在不会就查命令面板。
5. **用真实代码**：练习文件太简单会产生虚假熟练；用你正在写的 C++ 工程。
6. **每周复盘**：把本周新学的 5 个命令写成一张小卡片，下周继续用。
7. **不要同时改太多键**：先按文章配置用两周，确认哪些键真的碍事，再微调。

### 9.3 可以量化的指标

- 1 小时编码中摸鼠标的次数（目标逐步降到 0）。
- 10 分钟内按方向键的次数（目标 0）。
- 重命名一个符号（跨 3 个文件）的时间。
- 从改完代码到构建成功的时间。
- 从构建失败到跳到第一个错误的时间。
- 一次小功能开发中 `u`（撤销）的次数（越少说明动作越准）。

---

## 10. 冲突与常见问题

### 10.1 文章覆盖了哪些 Vim 原生键

这是最重要的一张表。文章为了 VSCode 工作流，改动了不少 Vim 原生语义；初学时容易混淆。

| 键 | Vim 原生 | 文章配置 | 建议 |
|---|---|---|---|
| `gd` | 跳到本地声明 | 侧边打开定义 | 保留文章；原生语义可用 `F12`/`Ctrl+K F12` 替代 |
| `gi` | 回到上次插入位置 | 侧边打开实现 | 若常用原生 `gi`，把文章动作改到 `<leader>i` |
| `gt` | 下一个标签页 | 侧边打开类型定义 | 若常用原生 `gt`，把文章动作改到 `<leader>t` |
| `K` | `keywordprg` 查关键字 | 插入换行 `lineBreakInsert` | 若不用，删掉该映射；看 hover 用 `gh` |
| `zz` | 当前行居中 | 禅模式 | 若常用居中，把 Zen 改到 `<leader>z`，或临时用 `z.`/`zt`/`zb` |
| `s` | 替换字符并进入 Insert | `sn/sc/sh/sl/ss` 的前缀 | 接受等待，或把这一组改到 `<leader>s...` |
| `Ctrl+R` | Normal 重做 / Insert 粘贴寄存器 | 运行程序/构建 | 用 `:redo` 重做；或改用 `<leader>b` 构建，恢复 `Ctrl+R` |
| `Ctrl+N` | Insert 补全下一个 / Normal 向下 | 清除搜索高亮 | 用 `:nohl`；新建文件用命令面板 |
| `Ctrl+A` | Normal 数字 +1 / Insert 重插上次文本 | VSCode 全选 | 需要数字递增时把 `<C-a>` 设回 true |
| `Ctrl+F` | 向下翻页 | VSCode 查找 | 翻页用 `Ctrl+D` |
| `Ctrl+B` | 向上翻页 | VSCode 侧边栏 | 翻页用 `Ctrl+U` |
| `Ctrl+C` | 等同 Esc | VSCode 复制 | 用 `Esc` 回 Normal |
| `u` | Vim 撤销 | VSCode undo（仅 Normal） | 两者都是撤销；Visual 的 `u` 转小写仍可用 |

### 10.2 Ctrl 键冲突表

文章 `vim.handleKeys` 里设为 `false` 的键会交还 VSCode。实际效果：

| 键 | 文章设置 | 结果 | 替代 |
|---|---|---|---|
| `Ctrl+A` | false | VSCode 全选 | 需要 Vim 数字 +1 时设 true |
| `Ctrl+F` | false | VSCode 查找 | 向下翻页用 `Ctrl+D` |
| `Ctrl+C` | false | VSCode 复制 | 回 Normal 用 `Esc` |
| `Ctrl+B` | false | VSCode 侧边栏 | 向上翻页用 `Ctrl+U` |
| `Ctrl+0` | false | VSCode 聚焦侧边栏 | — |
| `Ctrl+D` | 未设置（默认 true） | Vim 半页下移 | 多光标用 `gb`；若想 VSCode 多光标，设 false |
| `Ctrl+U` | 未设置 | Vim 半页上移 | — |
| `Ctrl+R` | keybindings 覆盖 | 运行/构建 | 重做用 `:redo` |
| `Ctrl+N` | Vim 映射覆盖 | 清除高亮 | 新建文件用命令面板 |

> 关于 `Ctrl+D`：VSCodeVim 的 `package.json` 默认 `vim.handleKeys["<C-d>"] = true`，源码在 `<C-d>` 不是 true 时才把它转成 VSCode 的多光标命令；而 README 的多光标段落又写“Ctrl+D 进入多光标”。不同版本/配置可能有差异。**最稳的多光标入口是 `gb`**；如果你按 `Ctrl+D` 发现是滚动而不是多光标，不要惊讶。[^vimsource]

### 10.3 常见症状与处理

| 症状 | 可能原因 | 处理 |
|---|---|---|
| Vim 键完全没反应 | 扩展未启用/`vim.active` 为 false | 状态栏看模式；命令面板 `Vim: Toggle Vim`；重载窗口 |
| `Ctrl+F` 变成 VSCode 查找 | 文章 `handleKeys` 设了 false | 这是有意为之；翻页用 `Ctrl+D` |
| `Ctrl+R` 打开“最近文件” | 默认 Open Recent 抢键 | 加 `{"key":"ctrl+r","command":"-workbench.action.openRecent"}` |
| `jj` 不退出 Insert | 按得太慢/被输入法拦截 | 快速连按；或 CapsLock → Esc；必要时调大 `vim.timeout` |
| 空格不向右移动 | leader 被设为空格 | 这是文章配置；空格的 leader 映射需要等后续键 |
| `s` 操作有延迟 | `s` 是文章自定义前缀 | 等 `vim.timeout`；或把 `sn/sc/...` 改到 `<leader>s...` |
| CapsLock 改了但 VSCodeVim 不认 | VSCode 键盘事件问题 | 加 `"keyboard.dispatch": "keyCode"`，重启 VSCode |
| `Esc` 关不掉补全/弹窗 | 焦点在 suggest/widget | 按 `Shift+Esc` 关闭所有弹窗（VSCodeVim FAQ） |
| `j/k` 经过折叠行时展开折叠 | VSCode 折叠行为 | 设 `"vim.foldfix": true`（有副作用，见 FAQ） |
| VSCodeVim 很卡 | 大文件/扩展宿主 | 试 `"extensions.experimental.affinity": {"vscodevim.vim": 1}`；大文件可临时禁用 Vim |
| `:help` 不能用 | VSCodeVim 未实现完整 Ex | 用 [vimhelp.org](https://vimhelp.org/) 或本机 Vim |
| `:g`/`:vimgrep` 不能用 | VSCodeVim 子集 | 用 `Ctrl+Shift+F/H` |
| clice 不跳转/没补全 | 没有 `compile_commands.json`、clice 未启动，或与 clangd 冲突 | 确认 `clice.enable`；`CMake: Configure`；看 `clice` 输出通道；`clice: Restart Language Server`；用 `clice: Show Compile Command` 检查命令来源；卸载/禁用 clangd |
| `Alt+O` 不能切头/源 | clice 未启用，或文件语言 ID 不匹配 | 确认 clice 扩展启用；用 `clice.switchSourceHeader` |
| clice 与 clangd/cpptools 重复补全/诊断 | 多个 C++ 语言服务同时运行 | 卸载/禁用 clangd；cpptools 保留调试器，`C_Cpp.intelliSenseEngine` 设 `disabled` |
| `Shift+Alt+T` 类型层级无反应 | VSCode 的 `editor.showTypeHierarchy` 默认没有键位 | 命令面板 `Peek Type Hierarchy`；或绑定 `editor.showTypeHierarchy` |
| `ff` 不格式化 | 没有 `.clang-format`，或文件不在编译数据库 | clice 用 clang-format，没有配置时按 LLVM 风格；用 `clice.showCompileCommand` 检查文件是否被编译数据库覆盖 |
| `F7` 不构建 | CMake 工程未配置/未选 Kit | `CMake: Select a Kit` → `CMake: Configure` |
| `Shift+F5` 不调试 | 没有启动目标/不在 CMake 工程 | 选择 Launch Target；用 `CMake: Debug` |
| 中文输入法吞键 | Normal 模式仍是中文 | 切英文；或用 `vim.autoSwitchInputMethod` |
| `.vimrc` 不生效 | 只支持 remap，实验性 | 改用 `settings.json` 的 `vim.*` 配置 |

### 10.4 配置策略：先照文章，再逐步“去冲突”

**第 1–2 周**：完全按文章配置用。不要急着改键，先建立“文章工作流”的肌肉记忆。

**第 3–4 周**：当你明确知道哪些原生键碍事时，再做“迁移”：

- 把 Zen 从 `zz` 迁到 `<leader>z`，恢复 `zz` 居中。
- 把实现/类型定义从 `gi/gt` 迁到 `<leader>i/<leader>t`，恢复原生 `gi/gt`。
- 把构建从 `Ctrl+R` 迁到 `<leader>b`，恢复 `Ctrl+R` 重做/粘贴寄存器。
- 把 `sn/sc/sh/sl/ss` 迁到 `<leader>s...`，消除 `s` 的等待。
- 如果不需要 `K` 的换行功能，删掉 `K` 映射。

这样你会得到一套“Vim 原生优先、VSCode 动作放 leader”的长期配置，而不是被文章的自定义键绑死。

---

## 11. 速查表

> 建议打印这一章，或放在第二个显示器/便签里。命令含义以 Vim 官方帮助和 VSCodeVim README 为准。

### 11.1 模式

| 键 | 模式 |
|---|---|
| `Esc` | 回 Normal |
| `i` / `a` | 光标前/后插入 |
| `I` / `A` | 行首/行尾插入 |
| `o` / `O` | 下方/上方新行 |
| `v` / `V` / `Ctrl+V` | 字符/行/块可视 |
| `R` | Replace |
| `:` | 命令行 |

### 11.2 移动

| 键 | 作用 |
|---|---|
| `h j k l` | 左 下 上 右 |
| `w b e` | 词首/词首后/词尾 |
| `W B E` | WORD 版本 |
| `0 ^ $` | 行首/首个非空白/行尾 |
| `gg G` | 文件头/尾 |
| `{n}G` | 第 n 行 |
| `f{char}` / `F{char}` | 行内向右/向左找字符 |
| `t{char}` / `T{char}` | 到字符前 |
| `;` / `,` | 重复/反向 |
| `%` | 匹配括号 |
| `Ctrl+D` / `Ctrl+U` | 下半页/上半页 |
| `Ctrl+E` / `Ctrl+Y` | 下滚/上滚一行 |
| `zz` / `zt` / `zb` | 居中/置顶/置底（文章 `zz` 是 Zen） |
| `H M L` | 屏顶/屏中/屏底 |

### 11.3 编辑

| 键 | 作用 |
|---|---|
| `d{motion}` | 删除 |
| `c{motion}` | 修改 |
| `y{motion}` | 复制 |
| `dd` / `cc` / `yy` | 行删除/修改/复制 |
| `D` / `C` | 删到行尾/改到行尾 |
| `x` / `s` / `r` / `R` | 删字符/替换字符/替换一个/替换模式 |
| `p` / `P` | 粘贴后/前 |
| `u` / `:redo` | 撤销/重做 |
| `.` | 重复上次修改 |
| `>` / `<` | 缩进/反缩进 |
| `J` / `gJ` | 合并行（带/不带空格） |
| `gU` / `gu` / `g~` | 大写/小写/切换大小写 |
| `gq` | 重排文本 |

### 11.4 文本对象

| 键 | 范围 |
|---|---|
| `iw` / `aw` | 词内部/含空白 |
| `iW` / `aW` | WORD |
| `i"` / `a"` | 双引号 |
| `i'` / `a'` | 单引号 |
| `` i` `` / `` a` `` | 反引号 |
| `i(` / `a(` | 圆括号 |
| `i[` / `a[` | 方括号 |
| `i{` / `a{` | 花括号 |
| `i<` / `a<` | 尖括号 |
| `it` / `at` | 标签 |
| `ip` / `ap` | 段落 |
| `ia` / `aa` | 函数参数（VSCodeVim） |
| `ii` / `ai` / `aI` | 缩进层级（VSCodeVim） |
| `ie` / `ae` | 整个 buffer（VSCodeVim） |

### 11.5 搜索与替换

| 键 | 作用 |
|---|---|
| `/pat` / `?pat` | 向下/向上搜索 |
| `n` / `N` | 下一个/上一个 |
| `*` / `#` | 搜索当前词 |
| `:nohl` | 清除高亮 |
| `:s/old/new/g` | 当前行全部替换 |
| `:%s/old/new/g` | 全文件替换 |
| `:%s/old/new/gc` | 全文件替换并确认 |
| `&` | 重复上次 `:s` |
| `@:` | 重复上次 Ex 命令 |

### 11.6 宏、寄存器、标记

| 键 | 作用 |
|---|---|
| `qa` / `q` | 开始/停止录制到 a |
| `@a` / `@@` / `5@a` | 播放/重复/播放 5 次 |
| `qA` | 追加录制 |
| `"ayy` / `"ap` | 命名寄存器复制/粘贴 |
| `"0p` | 粘贴最近一次 yank |
| `"_dd` | 黑洞删除 |
| `"+y` | 系统剪贴板 |
| `:reg` | 查看寄存器 |
| `ma` / `` `a `` / `'a` | 设置/精确跳转/行首跳转 |
| `''` / `'.` | 上次跳转/上次修改 |
| `Ctrl+O` / `Ctrl+I` | 跳转后退/前进 |
| `g;` / `g,` | 改动列表后退/前进 |

### 11.7 窗口与标签

| 键 | 作用 |
|---|---|
| `:sp` / `:vsp` | 水平/垂直分屏 |
| `Ctrl+W s` / `Ctrl+W v` | 水平/垂直分屏 |
| `Ctrl+W h/j/k/l` | 切换窗口 |
| `Ctrl+W c` / `Ctrl+W o` | 关闭/只留当前 |
| `Ctrl+W =` | 等分 |
| `:bd` | 关闭缓冲区 |
| `:e file` | 打开文件 |
| `gt` / `gT` | 下一个/上一个标签页（Vim 原生） |

### 11.8 VSCode 全键盘

| 键 | 作用 |
|---|---|
| `Ctrl+P` | 打开文件 |
| `Ctrl+Shift+P` / `F1` | 命令面板 |
| `Ctrl+G` | 跳行 |
| `Ctrl+Shift+O` | 文件符号 |
| `Ctrl+T` | 工作区符号 |
| `Ctrl+Shift+F` | 全项目搜索 |
| `Ctrl+Shift+H` | 全项目替换 |
| `Ctrl+B` | 侧边栏 |
| `Ctrl+0` | 聚焦侧边栏 |
| `Ctrl+Shift+E` | 资源管理器 |
| `Ctrl+Shift+M` | 问题 |
| `` Ctrl+` `` | 终端 |
| `Ctrl+Shift+5` | 拆分终端 |
| `Ctrl+\` | 拆分编辑器 |
| `Ctrl+1/2/3` | 聚焦编辑器组 |
| `Ctrl+W` | 关闭编辑器 |
| `Ctrl+Shift+T` | 重新打开 |
| `Ctrl+K Z` | 禅模式 |
| `F8` / `Shift+F8` | 下一个/上一个错误 |
| `F12` / `Alt+F12` | 定义/预览定义 |
| `Shift+F12` | 引用 |
| `F2` | 重命名 |
| `Shift+Alt+F` | 格式化 |
| `F9` / `F5` / `F10` / `F11` / `Shift+F11` / `Shift+F5` | 断点/开始/跳过/进入/跳出/停止 |
| `Ctrl+Shift+B` | 运行构建任务 |

### 11.9 文章自定义

| 键 | 作用 |
|---|---|
| `jj`（Insert） | 回 Normal |
| `Space d` | 删除整行 |
| `Ctrl+N` | 清除搜索高亮 |
| `K` | 插入换行 |
| `gh` | hover（VSCodeVim 内置） |
| `gd` | 侧边打开定义 |
| `gi` | 侧边打开实现 |
| `gt` | 侧边打开类型定义 |
| `rn` | 重命名 |
| `ff` | 格式化 |
| `sn` | 右侧分屏当前文件 |
| `sc` | 关闭当前编辑器 |
| `sh` / `sl` | 左/右标签页 |
| `ss` | 切换编辑器组 |
| `zz` | 禅模式 |
| `Ctrl+R` | 运行/构建（按语言） |
| `Ctrl+B` | 侧边栏 |
| `Ctrl+0` | 聚焦侧边栏 |
| 补全列表 `j/k/Space/,` | 选择/接受/隐藏建议 |

### 11.10 C++ / CMake / clice

| 键 | 作用 |
|---|---|
| `F7` | CMake 构建 |
| `Shift+F7` | 构建指定目标 |
| `Shift+F5` | CMake 调试目标（非调试中） |
| `Ctrl+Shift+F5` | CMake 运行目标（非调试中） |
| `Ctrl+Shift+B` | VSCode 构建任务 |
| `Alt+O` | clice 头/源切换 |
| `Shift+Alt+H` | 调用层级 |
| `Shift+Alt+T` | 类型层级（VSCode 默认无键位；需绑定或命令面板） |
| `Ctrl+Shift+O` | 文件符号 |
| `Ctrl+T` | 工作区符号 |
| `F8` | 下一个诊断 |
| `Ctrl+.` | clice 重构/快速修复 |
| `F2` / `rn` | clice 重命名 |
| `Shift+Alt+F` / `ff` | clice 格式化（clang-format） |
| `clice: Switch Compilation Context` | 切换头文件的编译上下文 |
| `clice: Switch Build Configuration` | 切换构建配置 |
| `clice: Show Compile Command` | 查看文件实际编译命令 |

---

## 12. 参考资料

> 所有链接均在 2026-12-11 核对存在/可访问。VSCodeVim/Vim 的细节以其 README/Wiki/源码为准；Vim 命令语义以 Vim 官方帮助为准。  
> 注：GitHub 直连在部分网络环境下可能失败；可用 `gh` CLI、镜像或代理访问。知乎链接可能要求登录或用浏览器打开。VSCode 官方文档和 vimhelp.org 通常可直接访问。

### 12.1 知乎原文

- Blackbird：《VSCode 配置使用 Vim 插件/快捷键的最佳实践》，知乎，编辑于 2025-02-13。  
  <https://zhuanlan.zhihu.com/p/648918909>
- 文章内推荐的中文 Vim 视频（未逐一看过，仅作延伸）：
  - <https://www.bilibili.com/video/BV1z541177Jy/>
  - <https://www.bilibili.com/video/BV1xp4y1Q7rD/>
- 文章内链的 xmake 文章：<https://zhuanlan.zhihu.com/p/398790625>

### 12.2 VSCodeVim

- VSCodeVim 官方仓库与 README：<https://github.com/VSCodeVim/Vim>
- VSCodeVim Wiki（Remapping keys）：<https://github.com/VSCodeVim/Vim/wiki/Remapping-keys>
- VSCodeVim Wiki（Emulated Plugins）：<https://github.com/VSCodeVim/Vim/wiki/Plugins>
- VSCodeVim Wiki（FAQ）：<https://github.com/VSCodeVim/Vim/wiki/Frequently-Asked-Questions>
- VSCodeVim 源码（用于核对 `:normal`、宏、标记、`Ctrl+D` 等行为）：<https://github.com/VSCodeVim/Vim/tree/master/src>
- VSCodeVim 测试（宏、标记、跳转列表等）：<https://github.com/VSCodeVim/Vim/tree/master/test>

### 12.3 Vim 官方与中文文档

- Vim 官方文档入口：<https://www.vim.org/docs.php>
- Vim 快速参考（在线）：<https://vimhelp.org/quickref.txt.html>
- Vim 用户手册第一章：<https://vimhelp.org/usr_01.txt.html>
- Vim 帮助 `:help` 总入口：<https://vimhelp.org/>
- Vim 官方教程 `vimtutor`：安装 Vim 后运行 `vimtutor`；本机 Vim 9.1 自带
- Vim 中文文档计划（vimcdoc）：<https://github.com/yianwillis/vimcdoc>

### 12.4 课程与练习

- MIT Missing Semester 2020, Editors (Vim)：<https://missing.csail.mit.edu/2020/editors/>
- OpenVim：<https://www.openvim.com/>
- Vim Adventures：<https://vim-adventures.com/>
- VimGolf：<https://www.vimgolf.com/>
- Learn Vim (the Smart Way)：<https://github.com/iggredible/Learn-Vim>
- vim-galore：<https://github.com/mhinz/vim-galore>

### 12.5 VSCode 官方

- Keyboard shortcuts（Windows）：<https://code.visualstudio.com/docs/getstarted/keybindings>
- Windows 快捷键 PDF：<https://code.visualstudio.com/shortcuts/keyboard-shortcuts-windows.pdf>
- when clause contexts：<https://code.visualstudio.com/api/references/when-clause-contexts>
- Tasks（`Ctrl+Shift+B`）：<https://code.visualstudio.com/docs/debugtest/tasks>
- Integrated terminal（`Ctrl+Shift+5`）：<https://code.visualstudio.com/docs/terminal/basics>
- C++ IntelliSense / 导航：<https://code.visualstudio.com/docs/cpp/cpp-ide>

### 12.6 C++ 工具链

- clice 官方文档：<https://docs.clice.io/clice/>
- clice GitHub：<https://github.com/clice-io/clice>
- clice VS Code 扩展：<https://marketplace.visualstudio.com/items?itemName=clice-io.clice>
- clice Quick Start / Project Setup：<https://docs.clice.io/clice/guide/quick-start>
- clice 配置指南：<https://docs.clice.io/clice/guide/config-guide>
- clice 从 clangd 迁移：<https://docs.clice.io/clice/guide/config-guide#coming-from-clangd>
- clice 功能总览：<https://docs.clice.io/clice/features/overview>
- clice Code Action：<https://docs.clice.io/clice/features/code-action>
- catter（为任意构建系统生成 `compile_commands.json`）：<https://github.com/clice-io/catter>
- CMake Tools 官方仓库：<https://github.com/microsoft/vscode-cmake-tools>
- CMake Tools 构建文档：<https://github.com/microsoft/vscode-cmake-tools/blob/main/docs/build.md>
- CMake Tools 调试文档：<https://github.com/microsoft/vscode-cmake-tools/blob/main/docs/debug-launch.md>
- CMake Tools 设置参考：<https://github.com/microsoft/vscode-cmake-tools/blob/main/docs/cmake-settings.md>
- cpptools 文档：<https://code.visualstudio.com/docs/cpp/cpp-ide>
- clice 文档源（若 docs.clice.io 打不开，可直接看仓库的 `docs/en`）：<https://github.com/clice-io/clice/tree/main/docs/en>

### 12.7 Windows 辅助工具

- PowerToys Keyboard Manager：<https://learn.microsoft.com/en-us/windows/powertoys/keyboard-manager>
- im-select（输入法自动切换）：<https://github.com/daipeihust/im-select>

---

## 附录 A：本机环境核对

> 以下是根据你当前机器上的 VSCode 配置/扩展目录核对的结果，便于确认本文与你的环境一致。  
> 核对日期：2026-12-11。

| 项目 | 状态 |
|---|---|
| VSCode | 1.150.0 |
| VSCodeVim | 1.33.1（`vscodevim.vim`） |
| CMake Tools | 1.25.10（`ms-vscode.cmake-tools`） |
| clice | 1.2.0（`clice-io.clice`） |
| clangd | 0.6.0（`llvm-vs-code-extensions.vscode-clangd`，已安装但建议卸载/禁用） |
| cpptools | 1.35.6（`ms-vscode.cpptools`） |
| Vim | 9.1（`vimtutor` 可用） |
| `settings.json` | 已包含文章中的 Vim 配置块（`vim.easymotion`、`vim.leader`、`vim.handleKeys`、`vim.normalModeKeyBindingsNonRecursive` 等） |
| `keybindings.json` | 已包含文章的补全 `j/k/Space/,`、Normal `u`、语言级 `Ctrl+R`；C++ 的 `Ctrl+R` 已从文章的 `xmake.onBuildRun` 改为 `cmake.build`，并移除了默认的 `workbench.action.openRecent` |
| C++ 语言功能 | clice 提供补全、hover、导航、引用、重命名、格式化、诊断、重构；cpptools 只保留调试器 |
| 编译数据库 | 建议保留 `cmake.exportCompileCommandsFile`（默认 true）；`cmake.copyCompileCommands` 指向 `${workspaceFolder}/compile_commands.json` 是可选的 |
| 待清理 | `settings.json` 里仍有 `clangd.arguments`，clangd 扩展也仍安装；按 8.2.1 清理后再验证 clice |
| 额外键位 | `Ctrl+Alt+T` → `workbench.action.tasks.runTask`（本机已有，文章未提） |

**结论**：clice 1.2.0 已安装，环境具备本文所需的 C++ 语言服务；但还需要按 8.2.1 清理 clangd 残留（扩展、`clangd.arguments`），并把 C++ 语言功能切到 clice。  
**下一步**：先完成 8.2 的 clice 配置与验证，再从第 3 章的 `vimtutor` 开始；按第 9 章的 14 天计划执行。

---

[^zhihu]: Blackbird，《VSCode 配置使用 Vim 插件/快捷键的最佳实践》，知乎，<https://zhuanlan.zhihu.com/p/648918909>。
[^vimreadme]: VSCodeVim 官方 README，<https://github.com/VSCodeVim/Vim>。
[^vimfaq]: VSCodeVim Wiki FAQ，<https://github.com/VSCodeVim/Vim/wiki/Frequently-Asked-Questions>。
[^vimtutor]: Vim 官方 `vimtutor`；本机位于 Vim 9.1 安装目录，运行 `vimtutor` / `vimtutor zh` 即可。
[^mit]: MIT Missing Semester 2020, “Editors (Vim)”，<https://missing.csail.mit.edu/2020/editors/>。
[^vscodekeys]: VSCode 官方 Keyboard shortcuts 文档，<https://code.visualstudio.com/docs/getstarted/keybindings>。
[^vscodepdf]: VSCode 官方 Windows 快捷键 PDF，<https://code.visualstudio.com/shortcuts/keyboard-shortcuts-windows.pdf>。
[^vimsource]: VSCodeVim 源码与测试，<https://github.com/VSCodeVim/Vim/tree/master/src>、<https://github.com/VSCodeVim/Vim/tree/master/test>。
[^cmake]: CMake Tools 官方仓库，<https://github.com/microsoft/vscode-cmake-tools>。
[^cmakesettings]: CMake Tools 设置参考（`cmake.exportCompileCommandsFile`、`cmake.copyCompileCommands` 等），<https://github.com/microsoft/vscode-cmake-tools/blob/main/docs/cmake-settings.md>。
[^cmakedebug]: CMake Tools 调试文档，<https://github.com/microsoft/vscode-cmake-tools/blob/main/docs/debug-launch.md>。
[^clice]: clice 官方文档，<https://docs.clice.io/clice/>。
[^cliceext]: clice VS Code 扩展，<https://marketplace.visualstudio.com/items?itemName=clice-io.clice>。
[^clicemigrate]: clice 配置指南 “Coming from clangd”，<https://docs.clice.io/clice/guide/config-guide#coming-from-clangd>。
[^cliceaction]: clice Code Action 文档，<https://docs.clice.io/clice/features/code-action>。
