# dotfiles

自用的 Arch Linux 开发环境配置，主要覆盖终端、Shell、编辑器和一些日常 CLI 工具。

## 里面有什么

- **桌面与窗口管理**：`niri`（含 `dms/` 与 `noctalia-binds.kdl`）、`noctalia`、`xdg-terminals.list`、Nautilus/GTK 侧栏书签（`config/gtk/bookmarks`）
- **终端与文件管理**：`ghostty`（Maple Mono NF CN + 光标拖尾 shader）、`yazi`
- **Shell**：`fish`、`bash`、`starship`、`zoxide`、`fzf`、`ripgrep`、`fd`、`bat`、`git-delta` 等（见 `pkglist.txt`）
- **编辑器**：
  - `neovim`：基于 `lazy.nvim`，主用 `snacks.nvim`、`blink.cmp`、`fzf-lua`、`conform.nvim`、`treesitter`、`mason`
  - `zed`：开启了 `vim_mode` 和 Ayu 主题
- **字体与系统环境**：`Maple Mono NF CN`、`ttf-jetbrains-mono-nerd`、`fontconfig`（`conf.d` 注入）、`environment.d`
- **输入法**：`fcitx5` + `fcitx5-rime` + 万象拼音（`rime-wanxiang-pinyin` + `rime-wanxiang-gram-zh-hans`，带高频乱序纠错），附带独立提取的圆角薄荷绿浅/深色主题（`mint` / `mint-dark`，零插件依赖）
- **版本控制**：`.gitconfig`、全局 `ignore`、`jj`（`config.toml`）、`jj-bond`

## 使用方式

```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` 会顺带把 `pkglist.txt` 里的包和 `Maple Mono NF CN` 字体装好，按**单文件细粒度**建立软链接（不会整目录吞掉原电脑的 `fish/conf.d`、`fontconfig`、`yazi/plugins`、`zed` 等配置），并自动把原电脑已有的屏幕分辨率/显卡、Shell 环境、Git/Jujutsu 身份等迁移保留到对应的 `*.local` 覆盖文件（同时完整备份到 `~/.dotfiles-backup-<时间戳>/`），最后合并同步 Nautilus 侧栏标签并拉齐 Neovim 插件。

常用参数：

```bash
./install.sh --links-only      # 只更新软链接和 Nautilus 侧栏书签
./install.sh --skip-existing   # 只补齐缺失配置，绝不替换原电脑已有的文件
./install.sh --overwrite-gui   # 强制用仓库配置覆盖 GUI 管理的配置（Noctalia/Zed/DMS/Fcitx5 profile）
./install.sh --no-adopt-local  # 不自动把原电脑已有配置迁移进 *.local（仍会备份）
./install.sh --no-packages     # 跳过 pacman 装包
./install.sh --no-fonts        # 跳过字体下载
./install.sh --no-ime-sync     # 跳过 Rime 重新部署与 fcitx5 重载
./install.sh --dry-run         # 只打印将要执行的操作
```

## 跨电脑本地覆盖约定（不进版本库）

每台电脑独有的硬件、屏幕分辨率、工作邮箱或私有环境变量放在以下本地文件中，会自动在基础配置之上生效：

- **Niri（屏幕分辨率/缩放/双屏位置/指定显卡）**：`~/.config/niri/local.kdl` 与 `~/.config/niri/dms/outputs.kdl`
- **Ghostty（字号/透明度/是否关 shader）**：`~/.config/ghostty/local`
- **Fish / Bash（本机 PATH/环境变量）**：`~/.config/fish/local.fish`（或 `conf.d/*.fish`）、`~/.bashrc.local`、`~/.bash_profile.local`
- **Git / Jujutsu（本机身份/代理/凭据）**：`~/.gitconfig.local`、`~/.config/jj/conf.d/99-local.toml`
- **Neovim（本机私有配置）**：`~/.config/nvim/lua/local.lua`（`~/.config/nvim` 现已改为按单文件软链，本机 `local.lua` 与额外文件不再被整目录覆盖）
- **GUI 自动改写的配置（Noctalia / Zed / DMS / Fcitx5 profile）**：新电脑缺失时会自动从仓库拷贝初版；若该电脑上已有本地文件（或通过 GUI 修改过），再次运行 `./install.sh` 会默认保留本地修改不再覆盖（需要强制重置时加 `--overwrite-gui`）。
- **Nautilus 侧栏标签**：模板在 `config/gtk/bookmarks`（动态展开 `$HOME`），`install.sh` 会与本机已有书签去重合并写入 `~/.config/gtk-4.0/bookmarks` 并同步给 `gtk-3.0`。

## 几点备忘

- **代理**：`config/fish/conf.d/proxy.fish` 会在检测到本地 `127.0.0.1:7897` 端口监听时自动开启代理，没开代理不会影响联网；平时也可以用 `proxy_on` / `proxy_off` / `proxy_status` 手动控制。
- **Neovim 语言工具**：`mason-lspconfig` 会处理常见 LSP，格式化工具（如 `stylua`、`rustfmt`、`prettierd`、`shfmt`）和编译器工具链（`rustup`、`clang`、`python` 等）按自己需要装就行。
