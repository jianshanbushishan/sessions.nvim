# sessions.nvim

一个简单的 Neovim 会话管理插件，用来保存、加载和切换 session。

它会同时保存两类内容：

- `:mksession` 生成的 session 文件
- 对应的 `shada` 文件，用于恢复 marks、命令历史、搜索历史等状态

当前实现提供这些能力：

- 按名称保存 session
- 按名称加载 session
- 加载最近一次保存的 session
- 列出所有 session，并在内置浮窗里筛选和选择
- 切换 session 时自动保存当前 session
- 进入和离开 session 时执行项目级 `project.lua`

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

## 配置

当前版本对外暴露的入口只有 `setup()`，并支持传入配置表。

目前实际生效的配置项：

```lua
require("sessions").setup({
  select = {
    max_height = 10,
  },
})
```

- `select.max_height`
  控制 `:SessionsLoadList` 内置选择浮窗的最大显示行数。

## 命令

插件会注册以下用户命令：

- `:SessionsSave [name]`
  保存当前 session。
  如果已经在某个 session 中，可以不传名称；否则需要传入名称。

- `:SessionsLoad {name}`
  加载指定名称的 session。

- `:SessionsLoadLast`
  按最后修改时间加载最近一次保存的 session。

- `:SessionsLoadList`
  列出所有已保存的 session，并通过内置浮窗选择器加载。

## 内置选择器

`:SessionsLoadList` 使用插件内置浮窗，而不是 `vim.ui.select()`。

选择器会展示：

- session 名称
- session 对应的工作目录

支持的交互方式：

- 直接输入关键字过滤，按 session 名或工作目录匹配
- `<CR>` 确认当前选中项
- `<Esc>` 或 `<C-c>` 取消
- `<Up>` / `<Down>`、`<C-k>` / `<C-j>`、`<Tab>` / `<S-Tab>` 切换选项
- 在结果列表窗口里用 `j` / `k` 移动
- 在结果列表窗口里按 `/` 或 `i` 回到输入框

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

插件支持在 session 对应工作目录下读取 `project.lua`。

加载 session 时：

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

也可以列出所有 session 再筛选：

```vim
:SessionsLoadList
```

## 行为说明

- 插件会在 `VimLeavePre` 自动保存当前 session。
- 如果当前已经在某个 session 中，切换到另一个 session 前会先保存当前 session。
- 切换 session 时会执行当前项目的 `exit()`，然后清空 jump list 并关闭现有 buffer，再加载新的 session。
- 加载 session 后，如果对应的 shada 文件存在，会恢复 marks 和历史记录。
- 如果重复加载当前 session，插件会直接跳过，不重复执行切换。
- 读取 `project.lua`、执行 `enter()` / `exit()` 时都有错误保护，出错会通过 `vim.notify` 提示。
