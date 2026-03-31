# sessions.nvim

一个简单的 Neovim 会话管理插件，用来保存、加载和切换 session。

它会同时保存：
- `:mksession` 生成的 session 文件
- 对应的 `shada` 文件，用于恢复 marks、历史记录等状态

当前版本提供的能力很直接：
- 按名称保存 session
- 按名称加载 session
- 加载最近一次保存的 session
- 列出所有 session 并通过 `vim.ui.select` 选择加载
- 在进入/离开 session 时执行项目级 `project.lua`

## 安装

按你自己的插件管理器安装即可。下面是 `lazy.nvim` 的示例：

```lua
{
  "jianshanbushishan/sessions.nvim",
  config = function()
    require("sessions").setup()
  end,
}
```

如果你不是用 `lazy.nvim`，只要保证插件被加载后执行下面这句即可：

```lua
require("sessions").setup()
```

## 命令

插件会注册以下用户命令：

- `:SessionsSave [name]`
  保存当前 session。
  如果已经在某个 session 中，可以不传名称；否则需要传入名称。

- `:SessionsLoad {name}`
  加载指定名称的 session。

- `:SessionsLoadLast`
  加载最近一次保存的 session。

- `:SessionsLoadList`
  列出所有已保存的 session，并通过选择器加载。

## 存储位置

插件会把文件保存到 Neovim 的数据目录下：

- session 文件：`stdpath("data") .. "/sessions"`
- shada 文件：`stdpath("data") .. "/shada"`

例如某个 session 名称为 `demo`，对应文件大致为：

```text
<data>/sessions/demo.vim
<data>/shada/demo.shada
```

## 项目钩子

插件支持在 session 对应的工作目录下读取 `project.lua`。

当 session 被加载时：
- 如果工作目录里存在 `project.lua`，会执行它
- 如果该文件返回一个 table，并提供 `enter()`，会在进入 session 时调用
- 如果提供 `exit()`，会在离开当前 session 时调用

示例：

```lua
return {
  enter = function()
    vim.notify("进入项目")
  end,

  exit = function()
    vim.notify("离开项目")
  end,
}
```

`project.lua` 需要放在 session 对应项目的根目录中。

## 工作流程示例

第一次保存当前工作区：

```vim
:SessionsSave my-project
```

下次启动 Neovim 后恢复：

```vim
:SessionsLoad my-project
```

或者直接恢复最近一次保存的 session：

```vim
:SessionsLoadLast
```

## 说明

- 插件本身只对外暴露 `setup()`。
- session 切换时会先保存当前 session，再加载新的 session。
- 读取 `project.lua`、执行 `enter()` / `exit()` 时做了错误保护，出错会通过 `vim.notify` 提示。
