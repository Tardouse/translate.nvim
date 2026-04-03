# translate.nvim

基于 LLM API 和网页翻译引擎的 Neovim 文本翻译插件。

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

- **多种后端** - 支持 OpenAI、Gemini、Claude、DeepSeek、Google 翻译和 Bing
- **自动语言检测** - 自动识别源语言
- **可配置目标语言** - 使用 `zh-CN`、`en-US`、`ja-JP` 这类标准 locale 代码
- **自定义 API 端点** - 可使用第三方代理或自建服务
- **浮窗 UI** - 简洁的浮窗显示翻译结果
- **懒加载** - 优化 Neovim 启动速度

## 环境要求

- Neovim >= 0.8.0

## 安装

### lazy.nvim

- 使用 Google 后端
  ```lua
  {
    "Tardouse/translate.nvim",
    cmd = { "Translate" },
    keys = {
      { "<leader>tt", "<cmd>Translate<cr>", mode = { "n", "v" }, desc = "翻译" },
    },
    opts = {
      backend = "google",
      default_target_lang = "zh-CN",
    },
  }
  ```
- 使用 LLM 后端（OpenAI 示例）
  ```lua
  {
    "Tardouse/translate.nvim",
    cmd = { "Translate" },
    keys = {
      { "<leader>tt", "<cmd>Translate<cr>", mode = { "n", "v" }, desc = "翻译" },
    },
    opts = {
      backend = "openai",
      default_target_lang = "zh-CN",
      backends = {
        openai = {
          api_key = "sk-xxx",
          url = "https://xxxx.xxx/v1/chat/completions",
          model = "gpt-5.2",
        },
      },
    },
  }
  ```

### packer.nvim

- 使用 Google 后端
  ```lua
  use {
    "Tardouse/translate.nvim",
    config = function()
      require("translate").setup({
        backend = "google",
        default_target_lang = "zh-CN",
      })

      vim.keymap.set({ "n", "v" }, "<leader>tt", "<cmd>Translate<cr>", {
        silent = true,
        desc = "翻译",
      })
    end,
  }
  ```
- 使用 LLM 后端（OpenAI 示例）
  ```lua
  use {
    "Tardouse/translate.nvim",
    config = function()
      require("translate").setup({
        backend = "openai",
        default_target_lang = "zh-CN",
        backends = {
          openai = {
            api_key = "sk-xxx",
            url = "https://xxxx.xxx/v1/chat/completions",
            model = "gpt-5.2",
          },
        },
      })

      vim.keymap.set({ "n", "v" }, "<leader>tt", "<cmd>Translate<cr>", {
        silent = true,
        desc = "翻译",
      })
    end,
  }
  ```

## 快速开始

1. 使用包管理器安装插件
2. 选择要使用的后端
3. 如果使用 LLM 后端，再配置 API 密钥
4. 普通模式下执行 `:Translate` 可翻译当前行；可视模式下执行 `:Translate` 可翻译选中文本

`default_target_lang` 使用标准 locale 代码，例如：
- `zh-CN` 表示简体中文
- `en-US` 表示英文
- `ja-JP` 表示日文

如果不设置 `default_target_lang`，`:Translate` 会保留原来的 `zh-CN` / `en-US` 自动切换行为。

## 配置

### 完整配置示例

```lua
require("translate").setup({
  -- 后端选择:
  -- "openai" | "gemini" | "claude" | "deepseek" | "google" | "bing"
  backend = "google",
  default_target_lang = "zh-CN",
  python_cmd = "python3",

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
    google = {},
    bing = {},
  },

  -- 模型参数
  temperature = 0.3,  -- 越低越稳定，越高越有创意
  max_tokens = 2048,  -- 翻译输出的最大长度

  -- 浮窗外观
  ui = {
    width = 60,              -- 最大窗口宽度
    height = 10,             -- 最大窗口高度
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
| `default_target_lang` | string\|nil | `nil` | `:Translate` 的默认目标 locale，例如 `"zh-CN"` |
| `python_cmd` | string | `"python3"` | `google` / `bing` 使用的 Python 命令 |
| `backends.<name>.url` | string | (各不相同) | API 端点地址 |
| `backends.<name>.model` | string | (各不相同) | 使用的模型名称 |
| `backends.<name>.api_key` | string | `""` | API 密钥 |
| `temperature` | number | `0.3` | 模型温度 (0-1) |
| `max_tokens` | number | `2048` | 最大输出 token 数 |
| `ui.width` | number | `60` | 最大窗口宽度 |
| `ui.height` | number | `10` | 最大窗口高度 |
| `ui.border` | string | `"rounded"` | 边框样式 |
| `ui.title` | string | `" Translate "` | 窗口标题 |

浮窗会跟随当前光标附近打开：光标位于窗口上半部分时优先显示在下方，位于下半部分时优先显示在上方。实际尺寸会根据翻译内容收缩，`ui.width` 和 `ui.height` 现在表示上限，而不是固定值。

### 最小配置

只需配置你使用的后端即可。

网页翻译后端示例，不需要 API 密钥：

```lua
require("translate").setup({
  backend = "google",
  default_target_lang = "zh-CN",
})
```

LLM 后端示例：

```lua
require("translate").setup({
  backend = "deepseek",
  default_target_lang = "zh-CN",
  backends = {
    deepseek = {
      api_key = "your-api-key",
    },
  },
})
```

## 自定义 API 地址

LLM 后端支持自定义 API 地址，适用于：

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
| `:Translate` | 自动检测语言并翻译当前行或选中文本 |
| `:TranslateTo {locale}` | 将当前行或选中文本翻译为指定 locale，例如 `ja-JP` |
| `:TranslateToEN` | 将当前行或选中文本翻译为英文 |
| `:TranslateToCN` | 将当前行或选中文本翻译为中文 |

## 快捷键

插件不提供默认快捷键，以下是推荐配置：

```lua
-- 普通模式或可视模式：翻译当前行或选中文本
vim.keymap.set({ "n", "v" }, "<leader>tt", ":Translate<CR>", { silent = true, desc = "翻译" })
vim.keymap.set({ "n", "v" }, "<leader>te", ":TranslateToEN<CR>", { silent = true, desc = "翻译为英文" })
vim.keymap.set({ "n", "v" }, "<leader>tc", ":TranslateToCN<CR>", { silent = true, desc = "翻译为中文" })
```

**翻译窗口内的快捷键：**

| 按键 | 功能 |
|------|------|
| `q` 或 `<Esc>` | 关闭窗口 |
| `y` | 复制翻译结果到剪贴板 |

## 许可证

MIT
