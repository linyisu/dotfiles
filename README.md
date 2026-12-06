# dotfiles

自用的 Arch Linux 开发环境配置，主要覆盖终端、Shell、编辑器和一些日常 CLI 工具。

## 里面有什么

- **桌面与窗口管理**：`niri`（含 `dms/` 与 `noctalia-binds.kdl`）、`noctalia`、`xdg-terminals.list`
- **终端与文件管理**：`ghostty`（Maple Mono NF CN + 光标拖尾 shader）、`yazi`
- **Shell**：`fish`、`bash`、`starship`、`zoxide`、`fzf`、`ripgrep`、`fd`、`bat`、`git-delta` 等（见 `pkglist.txt`）
- **编辑器**：
  - `neovim`：基于 `lazy.nvim`，主用 `snacks.nvim`、`blink.cmp`、`fzf-lua`、`conform.nvim`、`treesitter`、`mason`
  - `zed`：开启了 `vim_mode` 和 Ayu 主题
- **字体与系统环境**：`Maple Mono NF CN`、`ttf-jetbrains-mono-nerd`、`fontconfig`、`environment.d`
- **版本控制**：`.gitconfig`、全局 `ignore`、`jj`（`config.toml`）、`jj-bond`

## 使用方式

```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` 会顺带把 `pkglist.txt` 里的包和 `Maple Mono NF CN` 字体装好，把原有冲突配置备份到 `~/.dotfiles-backup-<时间戳>/`，再把这里的配置软链接过去，最后跑一遍 `nvim --headless "+Lazy! sync" +qa` 拉齐插件。

常用参数：

```bash
./install.sh --links-only   # 只更新软链接（git pull 之后用这个）
./install.sh --no-packages  # 跳过 pacman 装包
./install.sh --no-fonts     # 跳过字体下载
./install.sh --dry-run      # 只打印将要执行的操作
```

## 几点备忘

- **代理**：`config/fish/conf.d/proxy.fish` 会在检测到本地 `127.0.0.1:7897` 端口监听时自动开启代理，没开代理不会影响联网；平时也可以用 `proxy_on` / `proxy_off` / `proxy_status` 手动控制。
- **Neovim 语言工具**：`mason-lspconfig` 会处理常见 LSP，格式化工具（如 `stylua`、`rustfmt`、`prettierd`、`shfmt`）和编译器工具链（`rustup`、`clang`、`python` 等）按自己需要装就行。
