# 包详细说明

本文件按包说明打包内容、安装后的文件和常见用法；项目定位与许可证提示见根目录 [README](../README.md)。
一站式配置模块 `programs.yuhao-rime` 见 [yuhao-rime.md](yuhao-rime.md)。

## Rime 输入法包

五个默认包当前基于上游 [forfudan/yuhao-ime-release](https://github.com/forfudan/yuhao-ime-release)
`v3.13.0` 的 release zip（默认版本由 `pkgs/rime-yuhao/releases.nix` 的 `default` 决定），
共用 `pkgs/rime-yuhao/mk-scheme.nix`。

| 包名 | 方案 | 包含的 schema | 上游 release asset |
| --- | --- | --- | --- |
| `rime-yuhao-guanghua` | 光华（yulight） | `yulight_sc`、`yulight_tc`、`yulight_tw` | `guanghua_v3.13.0.zip` |
| `rime-yuhao-xingchen` | 星陈（yustar） | `yustar`、`yustar_sc`、`yustar_tw` | `xingchen_v3.13.0.zip` |
| `rime-yuhao-qingyun` | 卿云（yujoy） | `yujoy`、`yujoy_sc`、`yujoy_tw`、`yujoy_fluency`、`yujoy_full` | `qingyun_v3.13.0.zip` |
| `rime-yuhao-riyue` | 日月（yuming） | `yuming`、`yuming_tw`、`yuming_essence` | `riyue_v3.13.0.zip` |
| `rime-yuhao-lingming` | 灵明（yuling） | `yuling`、`yuling_fluency`、`yuling_essence`、`yuling_pop`、`yuling_extreme` | `lingming_v3.13.0.zip` |

### 版本选择

`pkgs/rime-yuhao/releases.nix` 是完整的宇浩版本注册表：

- `default`：所有方案无版本号默认包使用的版本，目前是 `3.13.0`；
- `releases`：登记所有可固定版本，包含默认版本和历史版本；
- 每个版本的 `suffix` 决定带版本号包名的后缀。

默认包 `rime-yuhao-<方案>` 对应 `default` 版本；如果只需要指定历史版本，
flake 也提供带版本号的包名：

| 宇浩版本 | 包名后缀 | 说明 |
| --- | --- | --- |
| `3.13.0` | `_3_13_0` | 当前默认版本 |

例如：

```sh
nix build .#rime-yuhao-guanghua            # 默认版本 3.13.0
nix build .#rime-yuhao-guanghua_3_13_0
```

`releases.nix` 按 `{ version -> schemes -> { hash, ... } }` 维护，默认版本也必须
登记在 `releases` 中。`pkgs/rime-yuhao-<方案>/default.nix` 保留方案描述、
`schemas` / `order` 默认值和 `customConfigFile`，并按 `version` 从版本表解析
hash 和可选元数据覆盖。

如果某个版本改了 schema 列表或顺序，可以在对应版本条目里额外写 `schemas` /
`order` 覆盖默认值；某个版本没有发布某个方案时，不写该方案条目即可。

切换默认版本时只需要修改 `releases.nix` 的 `default`；保留在 `releases` 中的旧版本
仍然可以通过带版本号的包名安装。

模块 `programs.yuhao-rime` 支持用 `packages` 指定具体包，详见
[yuhao-rime.md](yuhao-rime.md)。

### 打包处理

- 从上游 release 下载 zip 并校验固定 hash；
- 将 zip 中 `schema/` 下的 Rime 数据安装到 `$out/share/rime-data/`，并移除其中的
  `default.custom.yaml`；
- 将 `custom/`、`fonts/`、`mabiao/`、`themes/`、`trime/`、`default.custom.yaml`、
  `readme.txt` 等附加内容安装到 `$out/share/yuhao-ime/<方案>/`；
- 支持 `customConfig` 参数，在打包时生成 `$out/share/rime-data/<schema>.custom.yaml`；
- `passthru.yuhaoRime` 暴露 `{ name, order, schemas }`；
- 所有版本的 `version` / `hash` 和默认版本指针集中在 `pkgs/rime-yuhao/releases.nix` 维护；
- 带版本号包名由版本注册表生成，例如 `rime-yuhao-guanghua_3_13_0`；
- `pkgs/rime-yuhao/update.sh` 自动更新版本注册表：只跟随正式 release（跳过 beta 等预发布版），
  用 `nix store prefetch-file` 计算各方案 hash，并把 `default` 指向最新正式版。

### 安装后的目录

- `$out/share/rime-data/`：Rime 数据，包括 schema、词库、`lua/`、`yuhao/` 等。
  Rime 直接在这一层查找方案，因此不保留上游的 `schema/` 目录。
- `$out/share/yuhao-ime/<方案>/`：上游示例配置和其他附加内容。

上游的 `default.custom.yaml` 是用户级配置，没有放进共享的 `share/rime-data/`，
避免同时安装多个方案时互相覆盖。需要时可以从
`$out/share/yuhao-ime/<方案>/default.custom.yaml` 复制到自己的 Rime 用户目录。

### 使用

本地构建：

```sh
nix build .#rime-yuhao-guanghua
nix build .#rime-yuhao-xingchen
nix build .#rime-yuhao-qingyun
nix build .#rime-yuhao-riyue
nix build .#rime-yuhao-lingming
```

作为 flake input 引入（NixOS 示例）：

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-lab-packages.url = "github:ZSWyummy/nix-lab-packages";
    nix-lab-packages.inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

在 NixOS 模块中使用 overlay（假设 outputs 已传入 `nix-lab-packages`）：

```nix
nixpkgs.config.allowUnfreePackages = [
  "rime-yuhao-guanghua"
  "rime-yuhao-lingming"
  "rime-yuhao-qingyun"
  "rime-yuhao-riyue"
  "rime-yuhao-xingchen"
];
nixpkgs.overlays = [ nix-lab-packages.overlays.rime-yuhao ];
environment.systemPackages = [ pkgs.rime-yuhao-guanghua ];
```

也可以不经过 overlay，直接使用 flake 的 `packages` 输出；这种方式不需要额外设置
`allowUnfree`：

```nix
environment.systemPackages = [
  nix-lab-packages.packages.${pkgs.stdenv.hostPlatform.system}.rime-yuhao-guanghua
];
```

直接构建远程仓库同样支持默认包和带版本号的包：

```sh
nix build github:ZSWyummy/nix-lab-packages#rime-yuhao-guanghua
nix build github:ZSWyummy/nix-lab-packages#rime-yuhao-guanghua_3_13_0
```

### 自定义配置（`customConfig`）

`customConfig` 是一个 attrset，键为 schema_id，值为 Rime 的 `patch` 内容（也可以是
完整的 custom YAML 文本）。写错 schema_id 会在求值时报错。

```nix
let
  rime-yuhao-guanghua =
    inputs.nix-lab-packages.packages.${system}.rime-yuhao-guanghua.override {
      customConfig = {
        yulight_sc = {
          "menu/page_size" = 9;
          "switches/@0/reset" = 2;
        };
      };
    };
in
# ...
```

每个包附带上游示例配置的完整模板，存放在
`pkgs/rime-yuhao-<方案>/custom-config.nix`，并通过 `passthru.customConfigFile`
暴露：

| 包 | 模板文件 | 包含的 schema |
| --- | --- | --- |
| `rime-yuhao-riyue` | `pkgs/rime-yuhao-riyue/custom-config.nix` | `yuming`、`yuming_tw` |
| `rime-yuhao-lingming` | `pkgs/rime-yuhao-lingming/custom-config.nix` | `yuling` |
| `rime-yuhao-qingyun` | `pkgs/rime-yuhao-qingyun/custom-config.nix` | `yujoy`、`yujoy_sc`、`yujoy_tw`、`yujoy_fluency` |
| `rime-yuhao-xingchen` | `pkgs/rime-yuhao-xingchen/custom-config.nix` | `yustar`、`yustar_sc`、`yustar_tw` |
| `rime-yuhao-guanghua` | `pkgs/rime-yuhao-guanghua/custom-config.nix` | `yulight_sc`、`yulight_tw` |

```nix
let
  pkg = inputs.nix-lab-packages.packages.${system}.rime-yuhao-riyue;
in
pkg.override {
  customConfig = import pkg.customConfigFile;
}
```

模板只包含上游自带 `custom/` 示例的 schema；未列出的 schema 使用 schema 自身的默认值。

也可以把配置写到 Rime 用户目录（适合 Home Manager），用 `lib.toRimeCustomYaml`
生成对应的 custom YAML：

```nix
xdg.dataFile."fcitx5/rime/yulight_sc.custom.yaml".text =
  inputs.nix-lab-packages.lib.toRimeCustomYaml {
    "menu/page_size" = 9;
    "switches/@0/reset" = 2;
  };

xdg.dataFile."fcitx5/rime/default.custom.yaml".text =
  inputs.nix-lab-packages.lib.toRimeCustomYaml {
    schema_list = [
      { schema = "yulight_sc"; }
      { schema = "yulight_tw"; }
    ];
  };
```

使用 ibus 时，把 `xdg.dataFile` 换成 `xdg.configFile`，路径改为 `"ibus/rime"`。

### 在 NixOS 上配合 fcitx5-rime 使用

```nix
i18n.inputMethod = {
  enable = true;
  type = "fcitx5";
  fcitx5.addons = [
    (pkgs.fcitx5-rime.override {
      rimeDataPkgs = with pkgs; [
        rime-data          # 提供 symbols.yaml、default.yaml 等共用文件
        rime-yuhao-guanghua
      ];
    })
  ];
};
```

在 Rime 用户目录（fcitx5 一般是 `~/.local/share/fcitx5/rime`）的 `default.custom.yaml`
中启用方案：

```yaml
patch:
  schema_list:
    - schema: yulight_sc
    - schema: yulight_tw
```

Home Manager 中可以直接写：

```nix
xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
  patch:
    schema_list:
      - schema: yulight_sc
      - schema: yulight_tw
'';
```

## fcitx5 主题（`fcitx5-mellow-themes`）

上游：[sanweiya/fcitx5-mellow-themes](https://github.com/sanweiya/fcitx5-mellow-themes)。

### 打包处理

- 从上游固定 commit 获取源码，把主题安装到 `$out/share/fcitx5/themes/`；
- 默认安装 1x 的普通版和紧凑版，共 20 个主题目录；
- 支持 `scale` 参数：
  - `"1x"`：默认，只装 1x；
  - `"2x"`：只装 2x，目录名沿用上游名字；
  - `"all"`：同时装 1x/2x，2x 目录加上 `-2x` 后缀（暗色为 `*-2x-dark`），共 40 个；
- 使用 `jdupes` 对重复素材做去重；
- `passthru.themeNames` / `passthru.themeDirs` 暴露主题名列表；
- 提供 `updateScript`。

可用颜色系列：`youlan`、`graphite`、`sakura`、`vermilion`、`wechat`；每个系列有
普通版、紧凑版和对应的 `-dark` 版本。

### 使用

```sh
nix build .#fcitx5-mellow-themes
```

把它加入 `environment.systemPackages`（NixOS）或 `home.packages`（Home Manager）
后重启 fcitx5，在 `fcitx5-configtool` 的「附加组件 → 经典用户界面 → 主题」中选择。
也可以用配置键指定，主题 ID 就是主题目录名：

```nix
i18n.inputMethod.fcitx5.settings.addons.classicui.globalSection.Theme =
  "mellow-graphite";
```

需要同时安装 1x/2x：

```nix
let
  mellow = inputs.nix-lab-packages.packages.${system}.fcitx5-mellow-themes.override {
    scale = "all";
  };
in
# mellow.themeNames 是不含 -dark 的基础名列表
# mellow.themeDirs 是实际安装的全部主题目录名（含 -dark）
```

感谢上游作者 [sanweiya](https://github.com/sanweiya) 开源这套主题；本包仅按
BSD-2-Clause 许可证打包，与作者没有官方关联。

## GenOffice（`genoffice`）

上游：[genspark-ai/genoffice](https://github.com/genspark-ai/genoffice)。

### 打包处理

- 下载官方 x86_64 deb，使用 `dpkg-deb` 解包；
- 用 `autoPatchelfHook` 和 `makeWrapper` 处理动态库依赖；
- 安装可执行文件、桌面文件、图标和许可证文件；
- 仅支持 `x86_64-linux`。

### 使用

```sh
nix build .#genoffice
```

通过 overlay 使用：

```nix
nixpkgs.overlays = [ nix-lab-packages.overlays.genoffice ];
environment.systemPackages = [ pkgs.genoffice ];
```

升级时运行 `./pkgs/genoffice/update.sh`（自动查最新 tag、用 `nix store prefetch-file` 算 hash 并改写 `version` / `hash`），或手动修改 `pkgs/genoffice/default.nix` 中的 `version` 和 `hash`。

### 许可证

上游主体使用 Apache-2.0。本包不会提交 deb 本体，构建时从上游 release 下载；
仓库中的 `LICENSE` / `NOTICE` 以及 deb 内的第三方许可声明会安装到
`$out/share/licenses/genoffice/`。公开分发构建产物时请保留这些文件，并自行核对
deb 内第三方组件的许可证。本项目与 Genspark 没有官方关联。

## WorkBuddy（`workbuddy`）

上游：[www.workbuddy.cn](https://www.workbuddy.cn)（腾讯云 CodeBuddy 的 AI Agent 办公桌面端）。

### 打包处理

- 从官方 CDN 下载 x86_64 deb，使用 `dpkg-deb` 解包（不执行 `postinst` / `prerm`）；
- 用 `autoPatchelfHook` 和 `makeWrapper` 处理动态库依赖，自动处理 `app.asar.unpacked`
  里的原生模块（`node-pty`、`koffi` 等）；
- 安装可执行文件、桌面文件、图标和 deb 内的第三方许可文件；
- 仅支持 `x86_64-linux`。

### 使用

```sh
nix build .#workbuddy
```

通过 overlay 使用：

```nix
nixpkgs.overlays = [ nix-lab-packages.overlays.workbuddy ];
environment.systemPackages = [ pkgs.workbuddy ];
```

注意这个包标记为 `unfree`，通过 overlay 使用时需要自行设置 `allowUnfree`
（或 `allowUnfreePackages = [ "workbuddy" ];`）。

### 升级

运行 `./pkgs/workbuddy/update.sh` 即可自动更新（原理见下）；也可以手动升级：

```sh
curl -s 'https://www.workbuddy.cn/v2/update?platform=workbuddy-linux-x64-deb'
```

把返回 JSON 里的 `version` 写进 `pkgs/workbuddy/default.nix`，把 `url` 里的构建号与
提交号后缀一起改掉，并用返回的 `sha256hash` 转成 SRI（`nix hash convert`）或
`lib.fakeHash` 构建一次获取。

### 许可证

WorkBuddy 主体是腾讯的闭源软件，`meta.license` 为 `unfree`；仓库不保存 deb 本体，
构建时从官方 CDN 下载。deb 内的 Electron / Chromium 许可声明会安装到
`$out/share/licenses/workbuddy/`。本项目与腾讯没有官方关联。

## 自动更新（GitHub Actions）

`.github/workflows/update-packages.yml` 每天（UTC 03:00）以及手动触发时运行三个更新脚本：

- `pkgs/rime-yuhao/update.sh`：取上游最新正式 release（跳过 beta 等预发布版），
  用 `nix store prefetch-file` 算各方案 zip 的 hash 并写入 `pkgs/rime-yuhao/releases.nix`，
  同时把 `default` 指向该版本，保证默认包（以及 `programs.yuhao-rime` 默认用的包）是最新的；
- `pkgs/workbuddy/update.sh`：从官方接口取 `version` / `url` / `sha256hash`，转成 SRI 后
  改写 `pkgs/workbuddy/default.nix`，不需要下载 deb；
- `pkgs/genoffice/update.sh`：从 `releases/latest` 重定向取最新版本号，用
  `nix store prefetch-file` 下载并计算 SRI hash（同时缓存到 Nix store），改写
  `pkgs/genoffice/default.nix`。

如果没有新版本则什么都不做；有新版本时 workflow 会 `nix flake check --no-build` 并
`nix build` 对应包验证，通过后创建（或更新）一个 `auto-update-packages` 分支的 Pull
Request。

三个脚本本地也能直接运行，依赖 `curl`、`jq` 和 `nix`（比如在 NixOS 上可以
`nix shell nixpkgs#jq -c ./pkgs/workbuddy/update.sh`）。
