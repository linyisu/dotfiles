# Arch Dev Dotfiles

精简开发环境配置（终端、Shell、Neovim、Zed），拉取后一条命令完成安装与软链接。

## 包含内容

- **终端与 Shell**：`ghostty`、`fish`、`bash`、`starship`、`zoxide`、`fzf`、`yazi`、`btop` 等 CLI 工具
- **字体与环境**：`Maple Mono NF CN`（自动下载安装）、`ttf-jetbrains-mono-nerd`、`fontconfig`、`environment.d`
- **编辑器**：`neovim`（含 `nvim-pack-lock.json` / `vim.pack` 配置）、`zed`
- **Git**：`.gitconfig`、`~/.config/git/ignore`

## 新电脑一键应用

```bash
git clone <你的仓库地址> ~/dotfiles
cd ~/dotfiles
./install.sh
```

脚本会自动完成：
1. 通过 `pacman` 安装 `pkglist.txt` 中的开发/终端软件
2. 检查并下载 `Maple Mono NF CN` 字体到 `~/.local/share/fonts/MapleMono-NF-CN`
3. 备份原有冲突配置到 `~/.dotfiles-backup-<时间戳>/`，并建立软链接
4. 无头运行一次 `nvim` 预拉取插件

### 常用参数

- `./install.sh --links-only`：以后 `git pull` 更新配置后，只重新对齐软链接
- `./install.sh --no-packages`：跳过 `pacman` 装包
- `./install.sh --dry-run`：预览操作但不做实际修改

## 说明

- `fish` 代理脚本（`config/fish/conf.d/proxy.fish`）已改为**仅当本地 `127.0.0.1:7897` 监听时才自动开启**，新电脑未启动代理前不会断网；也可用 `proxy_on` / `proxy_off` 手动切换。
- 如需修改 Neovim LSP 语言工具链（如 `clang`、`rustup`、`pyright`、`ruff`），按需另外安装即可，配置会自动检测并启用。
