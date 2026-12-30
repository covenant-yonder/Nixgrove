# 自用与个人间分享的 Nix 包 Flake

这是一个自用并与朋友/个人之间分享的 Nix flake 源，包含：

- 「宇浩输入法」五个 Rime 方案；
- fcitx5 的 Mellow 圆角矩形主题；
- GenOffice（Genspark 的开源 AI Office 套件）的 deb 包装；
- WorkBuddy（腾讯云 CodeBuddy 的 AI Agent 办公桌面端）的 deb 包装；
- 可选的 NixOS / Home Manager 集成模块 `programs.yuhao-rime`。

不需要经过 NUR，可以直接通过 Git URL 作为 flake 引用。详细的打包说明、用法和自定义配置见 [docs/README.md](docs/README.md)；一站式配置模块见 [docs/yuhao-rime.md](docs/yuhao-rime.md)。

> **使用说明 / 许可证提示**
>
> 本仓库是个人自用并与个人之间分享的 Nix flake 打包源，不是「宇浩输入法」官方项目，也不是在分发输入法数据本身。
> 本仓库仅提供 Nix 打包脚本与配置模板，不包含上游输入法数据或二进制本体；
> 构建时会从上游 GitHub Release 按固定 hash 下载原始 zip；
> 输入法数据的版权和许可证仍归上游作者所有，本仓库不会对其重新授权。
>
> 上游「宇浩输入法」使用 CC BY-NC-ND 4.0（署名-非商业性使用-禁止演绎），因此这些包在 Nix 中
> 被标记为 unfree。可按 flake 方式在自己的 NixOS / Home Manager 系统中安装和使用：
> 请勿用于商业用途，不要修改上游数据后再公开分发；若你在公开 binary cache 或他人也能访问的
> 渠道分发构建产物，请先确认是否符合上游许可证要求并自行承担责任。
>
> 本仓库由个人维护，主要是由 AI 协助搭建的，供自用与个人间分享参考；打包脚本和模板由个人在
> AI 协助下整理生成，包括本 README 在内的文档也由 AI 编写整理，可能存在错误或遗漏。
> 使用前请自行检查构建结果、实际行为和许可证合规情况，使用本仓库产生的风险由使用者
> 自行承担。AI 协助不改变上游数据的版权和许可证归属。
>
> 仓库及 README 中出现的「宇浩」「日月」「灵明」「卿云」「星陈」「光华」等名称仅用于
> 说明对应的上游输入法方案，相关名称、数据和版权归上游作者所有。当前版本的打包已获得
> 「宇浩输入法」作者本人许可，在此感谢作者的支持；本项目并非官方项目，也不代表作者背书。
>
> 以上仅是项目用途和许可证的说明，不构成法律意见。

## 包一览

| 包名 | 说明 | 上游 |
| --- | --- | --- |
| `rime-yuhao-guanghua` | 宇浩·光华（`yulight`） | [forfudan/yuhao-ime-release](https://github.com/forfudan/yuhao-ime-release) |
| `rime-yuhao-xingchen` | 宇浩·星陈（`yustar`） | 同上 |
| `rime-yuhao-qingyun` | 宇浩·卿云（`yujoy`） | 同上 |
| `rime-yuhao-riyue` | 宇浩·日月（`yuming`） | 同上 |
| `rime-yuhao-lingming` | 宇浩·灵明（`yuling`） | 同上 |
| `fcitx5-mellow-themes` | Mellow 圆角矩形 fcitx5 主题（普通版 + 紧凑版） | [sanweiya/fcitx5-mellow-themes](https://github.com/sanweiya/fcitx5-mellow-themes) |
| `genoffice` | GenOffice 官方 x86_64 deb 的 Nix 包装 | [genspark-ai/genoffice](https://github.com/genspark-ai/genoffice) |
| `workbuddy` | WorkBuddy 官方 x86_64 deb 的 Nix 包装 | [www.workbuddy.cn](https://www.workbuddy.cn) |

每个包具体做了哪些打包处理、安装后的目录、NixOS / Home Manager 集成方式以及 `customConfig` 等用法，见 [docs/README.md](docs/README.md)。

宇浩方案默认包版本由 `pkgs/rime-yuhao/releases.nix` 中的 `default` 指针决定，
目前是 `3.13.0`；同时提供带版本号的包名，例如 `rime-yuhao-guanghua_3_13_0`，
用于固定具体版本。所有可用版本都登记在该文件的 `releases` 表中，
`pkgs/rime-yuhao/update.sh` 会自动跟随上游最新正式版本（跳过 beta 等预发布版）并更新 `default`。

另外提供可选的集成模块 `programs.yuhao-rime`，可以自动组合 fcitx5-rime、Rime 数据和宇浩方案，并管理主题与常用配置；也可以通过 `packages` 指定具体版本包，详见 [docs/yuhao-rime.md](docs/yuhao-rime.md)。

## 快速构建

```sh
nix build .#rime-yuhao-guanghua
nix build .#rime-yuhao-xingchen
nix build .#rime-yuhao-qingyun
nix build .#rime-yuhao-riyue
nix build .#rime-yuhao-lingming

# 指定宇浩版本
nix build .#rime-yuhao-guanghua_3_13_0

nix build .#fcitx5-mellow-themes
nix build .#genoffice   # 仅 x86_64-linux
nix build .#workbuddy   # 仅 x86_64-linux
```

## 目录结构

- `flake.nix` / `flake.lock`：flake 入口和锁定的 nixpkgs 版本。
- `pkgs/rime-yuhao/mk-scheme.nix`：五个 Rime 方案共用的构建逻辑。
- `pkgs/rime-yuhao/scheme-names.nix`：五个方案的名称清单，供 flake 和模块共用。
- `pkgs/rime-yuhao/releases.nix`：宇浩版本注册表和 `default` 指针，记录各版本的 hash / 可选元数据覆盖。
- `pkgs/rime-yuhao-*/default.nix`：每个方案声明描述、schema 列表、顺序等方案元数据，并从版本表按版本解析 hash。
- `pkgs/fcitx5-mellow-themes/default.nix`：fcitx5 主题包的实现。
- `pkgs/genoffice/default.nix`：GenOffice deb 包的 Nix 包装（仅 x86_64-linux）。
- `pkgs/rime-yuhao/update.sh`：自动更新宇浩输入法版本注册表（只追正式版、自动改 `default`）。
- `pkgs/genoffice/update.sh`、`pkgs/workbuddy/update.sh`：两个包的更新脚本。
- `pkgs/workbuddy/default.nix`：WorkBuddy deb 包的 Nix 包装（仅 x86_64-linux）。
- `.github/workflows/update-packages.yml`：每天定时检查并自动提 PR 更新 WorkBuddy、GenOffice 和宇浩输入法。
- `modules/nixos/yuhao-rime.nix`、`modules/home-manager/yuhao-rime.nix`：`programs.yuhao-rime` 集成模块。
- `modules/common/yuhao-rime-options.nix`：两个模块共享的选项定义。
- `modules/common/yuhao-rime-lib.nix`：两个模块共享的方案选择和配置生成逻辑。
- `docs/README.md`：包详细说明、用法和自定义配置。
- `docs/yuhao-rime.md`：一站式集成模块说明。
- `.gitignore`：忽略 `result` 等构建链接。

## 许可证与 unfree

「宇浩输入法」上游仓库的 `LICENSE.txt` 使用的是
[CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/)
（署名-非商业性使用-禁止演绎）。因此这几个 Rime 包：

- 仓库本身只包含 Nix 打包脚本，不会提交上游 zip 或解压后的输入法数据；
- 构建时直接从上游官方 Release 下载原始文件，Nix 包的 `meta.license` 也标记为
  `cc-by-nc-nd-40`；
- 这些包在 Nix 中被视为 **unfree**；
- flake 自己构建时可以内部启用 `allowUnfree`，但通过 overlay 接入你的
  NixOS 配置时需要你自己设置 `allowUnfree`（或 `allowUnfreePackages` 放行
  `rime-yuhao-*`）；
- 许可证本身不会因为使用 flake 而改变。个人自用及个人间分享通常不涉及公开再分发；如果要公开分发
  构建产物（推送到公开 binary cache 等）、修改上游数据或用于商业用途，
  需要自行遵守上游条款并取得相应许可。

`fcitx5-mellow-themes` 的许可证是 BSD-2-Clause，是自由的，不需要
`allowUnfree`。`genoffice` 上游主体使用 Apache-2.0，也是自由的，deb 内第三方组件
的许可文件会安装到 `share/licenses/genoffice/`；它只是包装上游预编译 deb
（`sourceProvenance = binaryNativeCode`）。仓库不保存 deb 本体；
自用没有问题，公开分发构建产物时请保留上游版权/许可证声明并核对 deb
内第三方组件的许可证。

`workbuddy` 上游是腾讯的闭源软件，`meta.license` 标记为 `unfree`，同样只包装上游预编译
deb（`sourceProvenance = binaryNativeCode`），仓库不保存 deb 本体；deb 内的
Electron / Chromium 许可声明会安装到 `share/licenses/workbuddy/`。
