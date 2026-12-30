# zsh-codex-tools

`codex-switch` —— Codex CLI 环境与凭据管理工具（Zsh / Bash）

帮助你在不同的 Codex API 配置之间快速切换，并且支持记忆上次使用的配置、开机即生效，还包含 ChatGPT 浏览器登录模式的快捷切换。

---

## 功能特性

- **环境管理**
  - `codex-switch list`：列出所有环境（含保留的 `chatgpt` 模式）
  - `codex-switch use <name>`：切换环境（无需 `.env` 后缀）
  - `codex-switch new|edit|del <name>`：增删改环境文件
  - `codex-switch show`：查看记忆中的默认环境与当前生效的变量
- **配置输出**：自动写入 `~/.codex/config.toml` 与 `~/.codex/auth.json`，支持不同供应商、自动写入 `requires_openai_auth = true` 或自定义 `env_key`
- **ChatGPT 支持**：通过 `codex-switch chatgpt` 切换到浏览器登录模式，并保留用户之前的授权记录
- **自动记忆**：记住最后一次使用的环境或 `chatgpt`，终端启动时自动生效
- **补全支持**：提供 Zsh 补全脚本；Bash 版本兼容 Git Bash / WSL / Linux / macOS
- **跨平台编辑器支持**：自动侦测 `$VISUAL` / `$EDITOR` / VS Code / Sublime / nano / vim / open / xdg-open 等

---

## 安装

只需一条命令：

```sh
curl -fsSL https://raw.githubusercontent.com/iblueer/zsh-codex-tools/main/install.sh | sh
```

安装完成后，请执行：

```sh
source ~/.zshrc   # 若使用 Zsh
# 或
source ~/.bashrc  # 若使用 Bash
codex-switch list
```

确认工具可用。

---

## 卸载

执行：

```sh
curl -fsSL https://raw.githubusercontent.com/iblueer/zsh-codex-tools/main/uninstall.sh | sh
```

以上命令会删除 `~/.codex-tools` 并清理 `~/.zshrc` 或 `~/.bashrc` 中的配置。  
**注意**：不会删除你的配置与凭据（默认在 `~/.codex`）。  
如果要彻底清理：

```sh
rm -rf ~/.codex
```

---

## 使用示例

```sh
# 列出所有配置
codex-switch list

# 新建一个配置（会生成 foo.env 并打开编辑器）
codex-switch new foo

# 切换到 foo 环境（自动写入 config.toml / auth.json）
codex-switch use foo

# 切换到 ChatGPT 浏览器模式
codex-switch chatgpt

# 显示默认记忆与当前生效状态
codex-switch show

# 删除配置
codex-switch del foo
```

环境文件默认保存在：
```
~/.codex/envs/*.env
```

内容示例：

```sh
export CODEX_MODEL="gpt-6.2-sol"
export CODEX_MODEL_PROVIDER="custom"
export CODEX_PREFERRED_AUTH_METHOD="apikey"
export CODEX_PROVIDER_NAME="Custom Provider"
export CODEX_PROVIDER_BASE_URL="https://api.example.com/v1"
export CODEX_PROVIDER_WIRE_API="responses"

# API 凭据（默认写入 auth.json 并启用 requires_openai_auth = true）
export OPENAI_API_KEY="your-key"

# 可选：改用环境变量读取凭据（设置后将写入 env_key 而非 requires_openai_auth = true）
# export CODEX_PROVIDER_ENV_KEY="OPENAI_API_KEY"

# 可选：显式指定写入 auth.json 的变量（空格分隔）
# export CODEX_AUTH_FIELDS="OPENAI_API_KEY"

# 可选：完全自定义 config.toml 内容（支持 \n 或多行字符串）
# export CODEX_CONFIG_TOML=$'model = "gpt-6.2-sol"\nmodel_provider = "custom"\npreferred_auth_method = "apikey"\n\n[model_providers.custom]\nname = "Custom Provider"\nbase_url = "https://api.example.com/v1"\nwire_api = "responses"\nrequires_openai_auth = true'
```

> 提示：为了保留 `codex-switch chatgpt` 的专属指令，环境名称中禁止出现 `chatgpt`（不区分大小写）。

---

## 项目结构

```
bin/          主脚本 codex-switch.zsh / codex-switch.bash
             兼容脚本 codex-use.zsh / codex-use.bash
completions/  Zsh 补全脚本
install.sh    安装脚本
uninstall.sh  卸载脚本
tests/        测试脚本
```

---

## 许可证

MIT License (见 [LICENSE](./LICENSE))
