# translate.nvim

基于 LLM API 的 Neovim 中英文翻译插件。

## 目录

- [功能特性](#功能特性)
- [环境要求](#环境要求)
- [安装](#安装)
- [快速开始](#快速开始)
- [配置](#配置)
- [自定义 API 地址](#自定义-api-地址)
- [命令](#命令)
- [快捷键](#快捷键)
- [许可证](#许可证)

## 功能特性

- **双向翻译** - 中英文无缝互译
- **自动语言检测** - 自动识别源语言并翻译为另一种语言
- **多种 LLM 后端** - 支持 OpenAI、Google Gemini、Anthropic Claude 和 DeepSeek
- **自定义 API 端点** - 可使用第三方代理或自建服务
- **浮窗 UI** - 简洁的浮窗显示翻译结果
- **懒加载** - 优化 Neovim 启动速度

## 环境要求

- Neovim >= 0.8.0
- curl（用于 API 请求）
- 以下任一服务商的 API 密钥：
  - [OpenAI](https://platform.openai.com/api-keys)
  - [Google Gemini](https://aistudio.google.com/app/apikey)
  - [Anthropic Claude](https://console.anthropic.com/settings/keys)
  - [DeepSeek](https://platform.deepseek.com/api_keys)

## 安装

### lazy.nvim

```lua
{
  "Tardouse/translate.nvim",
  cmd = { "Translate", "TranslateToEN", "TranslateToCN", "TranslateToggle" },
  keys = {
    { "<leader>tt", "<cmd>Translate<cr>", mode = "v", desc = "翻译" },
    { "<leader>te", "<cmd>TranslateToEN<cr>", mode = "v", desc = "翻译为英文" },
    { "<leader>tc", "<cmd>TranslateToCN<cr>", mode = "v", desc = "翻译为中文" },
  },
  opts = {
    backend = "deepseek",
    backends = {
      deepseek = {
        api_key = "your-api-key-here",
      },
    },
  },
}
```

### packer.nvim

```lua
use {
  "Tardouse/translate.nvim",
  config = function()
    require("translate").setup({
      backend = "deepseek",
      backends = {
        deepseek = {
          api_key = "your-api-key-here",
        },
      },
    })
  end,
}
```

## 快速开始

1. 使用包管理器安装插件
2. 在配置中添加 API 密钥
3. 在可视模式下选中文本，执行 `:Translate`

插件会自动检测语言并翻译：
- 中文 → 英文
- 英文 → 中文

## 配置

### 完整配置示例

```lua
require("translate").setup({
  -- 后端选择: "openai" | "gemini" | "claude" | "deepseek"
  backend = "deepseek",

  -- 各后端配置
  backends = {
    openai = {
      url = "https://api.openai.com/v1/chat/completions",
      model = "gpt-4o-mini",
      api_key = "your-openai-api-key",
    },
    gemini = {
      url = "https://generativelanguage.googleapis.com/v1beta/models",
      model = "gemini-1.5-flash",
      api_key = "your-gemini-api-key",
    },
    claude = {
      url = "https://api.anthropic.com/v1/messages",
      model = "claude-3-5-sonnet-20241022",
      api_key = "your-anthropic-api-key",
    },
    deepseek = {
      url = "https://api.deepseek.com/chat/completions",
      model = "deepseek-chat",
      api_key = "your-deepseek-api-key",
    },
  },

  -- 模型参数
  temperature = 0.3,  -- 越低越稳定，越高越有创意
  max_tokens = 2048,  -- 翻译输出的最大长度

  -- 浮窗外观
  ui = {
    width = 60,              -- 窗口宽度
    height = 10,             -- 窗口高度
    border = "rounded",      -- 边框样式: "none", "single", "double", "rounded", "solid", "shadow"
    title = " 翻译 ",        -- 窗口标题
  },

  -- 翻译窗口内的快捷键
  keys = {
    close = { "q", "<Esc>" },  -- 关闭窗口
    copy = "y",                 -- 复制翻译结果
  },
})
```

### 配置选项

| 选项 | 类型 | 默认值 | 描述 |
|------|------|--------|------|
| `backend` | string | `"openai"` | 使用的翻译后端 |
| `backends.<name>.url` | string | (各不相同) | API 端点地址 |
| `backends.<name>.model` | string | (各不相同) | 使用的模型名称 |
| `backends.<name>.api_key` | string | `""` | API 密钥 |
| `temperature` | number | `0.3` | 模型温度 (0-1) |
| `max_tokens` | number | `2048` | 最大输出 token 数 |
| `ui.width` | number | `60` | 窗口宽度 |
| `ui.height` | number | `10` | 窗口高度 |
| `ui.border` | string | `"rounded"` | 边框样式 |
| `ui.title` | string | `" Translate "` | 窗口标题 |

### 最小配置

只需配置你使用的后端即可：

```lua
require("translate").setup({
  backend = "deepseek",
  backends = {
    deepseek = {
      api_key = "your-api-key",
    },
  },
})
```

## 自定义 API 地址

所有后端都支持自定义 API 地址，适用于：

- **API 代理** - 网络受限地区的用户
- **自建服务** - 本地 LLM 部署（如 LocalAI、Ollama）
- **兼容服务** - 第三方 API 兼容服务

### 示例

**使用 OpenAI 兼容代理：**

```lua
require("translate").setup({
  backend = "openai",
  backends = {
    openai = {
      url = "https://your-proxy.com/v1/chat/completions",
      model = "gpt-4o-mini",
      api_key = "your-api-key",
    },
  },
})
```

**使用本地 Ollama：**

```lua
require("translate").setup({
  backend = "openai",
  backends = {
    openai = {
      url = "http://localhost:11434/v1/chat/completions",
      model = "llama3",
      api_key = "ollama",  -- Ollama 不需要真实密钥
    },
  },
})
```

## 命令

| 命令 | 描述 |
|------|------|
| `:Translate` | 自动检测语言并翻译选中文本 |
| `:TranslateToEN` | 将选中文本翻译为英文 |
| `:TranslateToCN` | 将选中文本翻译为中文 |
| `:TranslateToggle` | 切换翻译窗口显示/隐藏 |

## 快捷键

插件不提供默认快捷键，以下是推荐配置：

```lua
-- 可视模式：翻译选中文本
vim.keymap.set("v", "<leader>tt", ":Translate<CR>", { silent = true, desc = "翻译" })
vim.keymap.set("v", "<leader>te", ":TranslateToEN<CR>", { silent = true, desc = "翻译为英文" })
vim.keymap.set("v", "<leader>tc", ":TranslateToCN<CR>", { silent = true, desc = "翻译为中文" })

-- 普通模式：切换翻译窗口
vim.keymap.set("n", "<leader>tw", ":TranslateToggle<CR>", { silent = true, desc = "切换翻译窗口" })
```

**翻译窗口内的快捷键：**

| 按键 | 功能 |
|------|------|
| `q` 或 `<Esc>` | 关闭窗口 |
| `y` | 复制翻译结果到剪贴板 |

## 许可证

MIT
