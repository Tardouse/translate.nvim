# translate.nvim

[中文文档](docs/README_CN.md)

A Neovim plugin for text translation powered by LLM APIs and web translation engines.

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Custom API URL](#custom-api-url)
- [Commands](#commands)
- [Keymaps](#keymaps)
- [License](#license)

## Features

- **Auto Language Detection** - Automatically detects the source language
- **Configurable Target Locale** - Use standard locale codes such as `zh-CN`, `en-US`, and `ja-JP`
- **Multiple Backends** - Support for OpenAI, Gemini, Claude, DeepSeek, Google Translate, and Bing
- **Custom API Endpoints** - Use third-party proxies or self-hosted services
- **Floating Window UI** - Clean, non-intrusive display of translation results
- **Lazy Loading** - Optimized for fast Neovim startup

## Requirements

- Neovim >= 0.8.0
- curl (for LLM API backends)
- python3 (for `google` and `bing` backends)
- API key from one of the supported LLM providers if you use them:
  - [OpenAI](https://platform.openai.com/api-keys)
  - [Google Gemini](https://aistudio.google.com/app/apikey)
  - [Anthropic Claude](https://console.anthropic.com/settings/keys)
  - [DeepSeek](https://platform.deepseek.com/api_keys)

## Installation

### lazy.nvim

```lua
{
  "Tardouse/translate.nvim",
  cmd = { "Translate", "TranslateToEN", "TranslateToCN" },
  keys = {
    { "<leader>tt", "<cmd>Translate<cr>", mode = "v", desc = "Translate" },
    { "<leader>te", "<cmd>TranslateToEN<cr>", mode = "v", desc = "Translate to English" },
    { "<leader>tc", "<cmd>TranslateToCN<cr>", mode = "v", desc = "Translate to Chinese" },
  },
  opts = {
    backend = "google",
    default_target_lang = "zh-CN",
  },
}
```

### packer.nvim

```lua
use {
  "Tardouse/translate.nvim",
  config = function()
    require("translate").setup({
      backend = "google",
      default_target_lang = "zh-CN",
    })
  end,
}
```

## Quick Start

1. Install the plugin using your preferred package manager
2. Choose a backend
3. Add an API key only if you use an LLM backend
4. Select text in visual mode and run `:Translate`

`default_target_lang` uses standard locale codes:
- `zh-CN` for Simplified Chinese
- `en-US` for English
- `ja-JP` for Japanese

If `default_target_lang` is unset, `:Translate` keeps the original auto-toggle behavior between `zh-CN` and `en-US`.

## Configuration

### Full Configuration Example

```lua
require("translate").setup({
  -- Backend selection:
  -- "openai" | "gemini" | "claude" | "deepseek" | "google" | "bing"
  backend = "google",
  default_target_lang = "zh-CN",
  python_cmd = "python3",

  -- Backend-specific configurations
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

  -- Model parameters
  temperature = 0.3,  -- Lower = more deterministic, Higher = more creative
  max_tokens = 2048,  -- Maximum length of translation output

  -- Floating window appearance
  ui = {
    width = 60,              -- Maximum window width
    height = 10,             -- Maximum window height
    border = "rounded",      -- Border style: "none", "single", "double", "rounded", "solid", "shadow"
    title = " Translate ",   -- Window title
  },

  -- Keymaps inside the translation window
  keys = {
    close = { "q", "<Esc>" },  -- Keys to close the window
    copy = "y",                 -- Key to copy translation result
  },
})
```

### Configuration Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `backend` | string | `"openai"` | Active backend for translation |
| `default_target_lang` | string\|nil | `nil` | Default target locale for `:Translate`, e.g. `"zh-CN"` |
| `python_cmd` | string | `"python3"` | Python command used by `google` / `bing` |
| `backends.<name>.url` | string | (varies) | API endpoint URL |
| `backends.<name>.model` | string | (varies) | Model name to use |
| `backends.<name>.api_key` | string | `""` | Your API key |
| `temperature` | number | `0.3` | Model temperature (0-1) |
| `max_tokens` | number | `2048` | Max output tokens |
| `ui.width` | number | `60` | Maximum window width |
| `ui.height` | number | `10` | Maximum window height |
| `ui.border` | string | `"rounded"` | Border style |
| `ui.title` | string | `" Translate "` | Window title |

The floating window opens near the cursor. It prefers showing below the cursor in the top half of the window and above the cursor in the bottom half. The actual size shrinks to fit short translations and only uses `ui.width` / `ui.height` as upper bounds.

### Minimal Configuration

You only need to configure the backend you want to use.

Web backend example, no API key required:

```lua
require("translate").setup({
  backend = "google",
  default_target_lang = "zh-CN",
})
```

LLM backend example:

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

## Custom API URL

LLM backends support custom API URLs, which is useful for:

- **API Proxies** - For users in regions with restricted access
- **Self-hosted Services** - Local LLM deployments (e.g., LocalAI, Ollama)
- **Compatible Services** - Third-party services with compatible APIs

### Examples

**Using an OpenAI-compatible proxy:**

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

**Using a local Ollama instance:**

```lua
require("translate").setup({
  backend = "openai",
  backends = {
    openai = {
      url = "http://localhost:11434/v1/chat/completions",
      model = "llama3",
      api_key = "ollama",  -- Ollama doesn't require a real key
    },
  },
})
```

## Commands

| Command | Description |
|---------|-------------|
| `:Translate` | Auto-detect language and translate selected text |
| `:TranslateTo {locale}` | Translate selected text to a locale such as `ja-JP` |
| `:TranslateToEN` | Translate selected text to English |
| `:TranslateToCN` | Translate selected text to Chinese |

## Keymaps

The plugin does not set any keymaps by default. Here are some recommended mappings:

```lua
-- Visual mode: translate selected text
vim.keymap.set("v", "<leader>tt", ":Translate<CR>", { silent = true, desc = "Translate" })
vim.keymap.set("v", "<leader>te", ":TranslateToEN<CR>", { silent = true, desc = "Translate to English" })
vim.keymap.set("v", "<leader>tc", ":TranslateToCN<CR>", { silent = true, desc = "Translate to Chinese" })
```

**Inside the translation window:**

| Key | Action |
|-----|--------|
| `q` or `<Esc>` | Close the window |
| `y` | Copy translation result to clipboard |

## License

MIT
