# 一站式配置（`programs.yuhao-rime`）

本仓库提供可选的集成模块。底层 `rime-yuhao-*` 数据包仍然可以单独使用；模块只是把
`fcitx5-rime`、`rime-data`、宇浩方案和主题组合起来，并生成常用 Rime 配置。

| 模块 | flake 输出 | 负责内容 |
| --- | --- | --- |
| NixOS | `nixosModules.yuhao-rime` | 启用 fcitx5，组合 `fcitx5-rime` 数据，安装主题，生成共享 Rime 配置和 classicui 设置 |
| Home Manager | `homeManagerModules.yuhao-rime` | 生成用户级 Rime 配置，安装主题，设置 classicui；若通过 Home Manager 使用 fcitx5，也会配置 `fcitx5-rime` addon |

两个模块各自在 NixOS 和 Home Manager 的模块系统里声明 `programs.yuhao-rime` 选项，
互不共享配置值；同时使用时，需要在 NixOS 配置和 Home Manager 配置里分别开启并设置
对应选项。

Home Manager 模块不负责自动启用系统 fcitx5；如果 Home Manager 的 `i18n.inputMethod` 已经
启用 fcitx5，它会向 `i18n.inputMethod.fcitx5.addons` 追加组合好的 `fcitx5-rime`；否则只
管理用户级 Rime 配置和主题。非 NixOS 系统使用 Home Manager 模块时，需要自行确保
系统里已配置可用的 `fcitx5-rime`，并且其 Rime 数据中包含所选宇浩方案。

模块不负责 fcitx5 的输入法分组/profile。若希望在启用 fcitx5 后直接使用 Rime，应保留
自己的 `i18n.inputMethod.fcitx5.settings.inputMethod` 配置：

```nix
fcitx5.settings.inputMethod = {
  GroupOrder."0" = "Default";
  "Groups/0" = {
    Name = "Default";
    "Default Layout" = "us";
    DefaultIM = "rime";
  };
  "Groups/0/Items/0".Name = "rime";
};
```

注意：这些字段属于 fcitx5 `profile` 的 INI 格式，键名错误不会在 Nix 求值阶段报错；
需同时设置 `DefaultIM` 和 `Items/0.Name` 才会默认启用 Rime。若完全使用图形界面管理
fcitx5 输入法分组，请不要保留这段声明式配置，以免覆盖图形界面中的修改。

## 使用

### NixOS Module

```nix
{
  inputs.nix-lab-packages.url = "github:ZSWyummy/nix-lab-packages";

  outputs = { self, nixpkgs, nix-lab-packages, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        nix-lab-packages.nixosModules.yuhao-rime
        {
          programs.yuhao-rime = {
            enable = true;
            schemes = [ "guanghua" "riyue" ];
            fcitx5 = {
              theme.enable = true;
              theme.name = "mellow-graphite-dark";
              font = "Sans 14";
              useDarkTheme = false;
              perScreenDpi = true;
              wheelForPaging = true;
              verticalCandidateList = true;
            };
            settings.candidateCount = 9;
            custom = {
              yulight_sc = {
                "switches/@0/reset" = 2;
              };
            };
          };
        }
      ];
    };
  };
}
```

NixOS 模块会：

- 启用 fcitx5（使用 `mkDefault`，已有其它配置时以你的配置为准）；
- 通过 `fcitx5-rime.override` 组合 `rime-data` 和勾选的宇浩方案；
- 在共享 Rime 数据中生成按所选方案排列的 `default.custom.yaml`；
- 根据 `settings.candidateCount` 和 `custom` 生成所选 schema 的 custom 配置；
- 启用主题时把主题设为 `fcitx5.theme.name`（默认 `plasma`）；如果 `fcitx5.theme.name` 是 Mellow 主题，则把默认 1x 的 `fcitx5-mellow-themes` 加入 fcitx5 addons；关闭主题时不修改 `Theme`；
- 将 `fcitx5.*` 选项写入 `i18n.inputMethod.fcitx5.settings.addons.classicui.globalSection`。

如果已经手动在 `i18n.inputMethod.fcitx5.addons` 里配置了另一个 `fcitx5-rime`，不要再
通过本模块重复添加，避免两个 `fcitx5-rime` addon 冲突。

### Home Manager Module

```nix
# 在 Home Manager 配置中
{
  imports = [
    inputs.nix-lab-packages.homeManagerModules.yuhao-rime
  ];

  programs.yuhao-rime = {
    enable = true;
    schemes = [ "guanghua" "riyue" ];
    fcitx5 = {
      theme.enable = true;
      theme.name = "mellow-graphite-dark";
      font = "Sans 14";
      useDarkTheme = false;
      perScreenDpi = true;
      wheelForPaging = true;
      verticalCandidateList = true;
    };
    settings.candidateCount = 9;
    custom.yulight_sc = {
      "switches/@0/reset" = 2;
    };
  };
}
```

Home Manager 模块会：

- 写入 `~/.local/share/fcitx5/rime/default.custom.yaml`（方案顺序）；
- 根据 `candidateCount` 和 `custom` 写入 `~/.local/share/fcitx5/rime/<schema>.custom.yaml`；
- 如果 Home Manager 的 `i18n.inputMethod` 已启用 fcitx5，则追加带有所选宇浩方案的
  `fcitx5-rime` addon；
- 如果 `fcitx5.theme.name` 是 Mellow 主题，把主题目录逐个软链到 `~/.local/share/fcitx5/themes/`，不使用 `home.packages`；
- 如果有 classicui 设置：当 Home Manager 的 `i18n.inputMethod` 已启用 fcitx5 时，合并到
  `i18n.inputMethod.fcitx5.settings.addons.classicui.globalSection`；否则写入
  `~/.config/fcitx5/conf/classicui.conf`；
- 写入 `.nix-rime-state` 并在配置变化时清理 Rime 编译缓存，避免 Nix store 固定时间戳
  导致 Rime 不重新部署。

如果 Home Manager 中已经手动配置了 `fcitx5-rime` addon，启用本模块时请移除手动配置，
避免重复添加。

Rime 用户目录中的同名 custom 文件优先级高于包内共享配置，所以这些生成的文件可以被
用户自己放在 `~/.local/share/fcitx5/rime/` 里的配置覆盖。

## 指定具体包

默认情况下，`programs.yuhao-rime` 为每个方案使用 `packages` 未覆盖时的默认包；
默认包对应 `pkgs/rime-yuhao/releases.nix` 的 `default` 版本。

`programs.yuhao-rime.packages` 可以按方案指定具体的 Rime 数据包：

```nix
programs.yuhao-rime = {
  enable = true;
  schemes = [ "guanghua" "riyue" ];
  packages = {
    guanghua = pkgs.rime-yuhao-guanghua_3_13_0;
  };
};
```

`packages` 的 key 必须是已知方案名；未在 `schemes` 中选择的方案，其覆盖项会被忽略。
value 必须是带 `passthru.yuhaoRime` 且 `passthru.yuhaoRime.name` 与 key 匹配的
`rime-yuhao-*` 包。可以配合 overlay 或 flake 输出使用：

```nix
# 使用 overlay：
nixpkgs.overlays = [ inputs.nix-lab-packages.overlays.rime-yuhao ];
programs.yuhao-rime.packages.guanghua = pkgs.rime-yuhao-guanghua_3_13_0;

# 或直接引用 flake packages（需要在模块作用域中能访问 inputs）：
programs.yuhao-rime.packages.guanghua =
  inputs.nix-lab-packages.packages.${pkgs.stdenv.hostPlatform.system}.rime-yuhao-guanghua_3_13_0;
```

也可以传入 `override` 后的自定义包，例如：

```nix
programs.yuhao-rime.packages.guanghua = pkgs.rime-yuhao-guanghua.override {
  customConfig = { ... };
};
```

可以按方案分别指定不同版本，例如：

```nix
programs.yuhao-rime = {
  enable = true;
  schemes = [ "guanghua" "riyue" ];
  packages = {
    guanghua = pkgs.rime-yuhao-guanghua_3_13_0;
    riyue = pkgs.rime-yuhao-riyue_3_14_beta_20261225;
  };
};
```

可用版本化包名见 [README.md](README.md) 的「版本选择」。

## 选项

| 选项 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `programs.yuhao-rime.enable` | bool | `false` | 是否启用模块 |
| `programs.yuhao-rime.schemes` | 非空列表 | `[ "guanghua" ]` | 可选 `guanghua`、`lingming`、`qingyun`、`riyue`、`xingchen` |
| `programs.yuhao-rime.packages` | attrsOf package | `{ }` | 按方案指定具体 Rime 数据包；键必须是已知方案名，包需与方案匹配 |
| `programs.yuhao-rime.fcitx5.theme.enable` | bool | `false` | 是否配置 `Theme`；`true` 时按 `fcitx5.theme.name` 设置，`false` 时不修改主题 |
| `programs.yuhao-rime.fcitx5.theme.name` | string | `"plasma"` | 主题目录名，可选 `plasma` 或下方 Mellow 主题之一；选 Mellow 时自动安装主题资源 |
| `programs.yuhao-rime.fcitx5.font` | string 或 `null` | `null` | classicui `Font`，为 `null` 时不修改 |
| `programs.yuhao-rime.fcitx5.useDarkTheme` | bool 或 `null` | `null` | classicui `UseDarkTheme`，为 `null` 时不修改 |
| `programs.yuhao-rime.fcitx5.perScreenDpi` | bool 或 `null` | `null` | classicui `PerScreenDPI`，为 `null` 时不修改 |
| `programs.yuhao-rime.fcitx5.wheelForPaging` | bool 或 `null` | `null` | classicui `WheelForPaging`，为 `null` 时不修改 |
| `programs.yuhao-rime.fcitx5.verticalCandidateList` | bool 或 `null` | `null` | classicui `Vertical Candidate List`，为 `null` 时不修改 |
| `programs.yuhao-rime.settings.candidateCount` | 正整数或 `null` | `null` | 写入 `menu/page_size`；`null` 使用 schema 默认值 |
| `programs.yuhao-rime.custom` | attrset | `{ }` | 按 schema_id 配置 Rime 补丁；值为 attrset 时生成 `patch:` YAML，为字符串时原样写入；未知 schema_id 会报错 |

如果 `custom` 也设置了某个 schema 的 `menu/page_size`，优先使用 `custom` 的内容。
`schemes` 中的顺序决定生成的 `schema_list` 顺序。

### 完整模板示例（日月 `yuming`）

下面列出日月·大明（`yuming`）的完整 Nix 配置模板，对应上游的
`custom/yuming.custom.yaml`（仓库内也保存在
`pkgs/rime-yuhao-riyue/custom-config.nix`）。不需要的键可以删除或注释，值可按需修改：

```nix
programs.yuhao-rime.custom.yuming = {
  # 方案名
  "schema/name" = "大明輸入法";

  # 候选数量
  "menu/page_size" = 4;

  # 外观与输入框
  "style/horizontal" = true;
  "style/candidate_list_layout" = "linear";
  "style/inline_preedit" = false;
  "style/preedit_type" = "preview";
  "style/inline_candidate" = true;
  "style/layout/margin_x" = -1;
  "style/alpha" = 0.01;
  "style/font_face" = "Yuniversus, WenJinMinchoP0-Regular, WenJinMinchoP2-Regular, WenJinMinchoP3-Regular, TH-Tshyn-P0, TH-Tshyn-P1, TH-Tshyn-P2";

  # 输入行为
  "speller/auto_select" = false;

  # 控制开关默认值
  "switches/@0/reset" = 1;  # [原始排序, 常用字優先]
  "switches/@1/reset" = 1;  # [全部漢字, 僅常用字, 僅簡化字, 僅傳統字]
  "switches/@2/reset" = 1;  # [字詞同出, 全碼出單]
  "switches/@3/reset" = 2;  # [隱藏注解, 二重注解, 多重註解]
  "switches/@4/reset" = 1;  # [預測提示, 精確匹配]
  "switches/@5/reset" = 1;  # [有空格簡, 無空格簡]
  "switches/@6/reset" = 1;  # [陸標拆分, 臺標拆分]
  "switches/@7/reset" = 1;  # [简保持, 简转繁]
  "switches/@8/reset" = 1;  # [繁保持, 繁轉簡]
  "switches/@9/reset" = 1;  # [中文, 西文]
  "switches/@10/reset" = 1;  # [半角, 全角]
  "switches/@11/reset" = 1;  # [。，, ．，]

  # 全码长度（例如改成六码）
  "speller/algebra" = [
    "xform/^([a-z]{1,6})[a-z]*$/$1/"
  ];
};
```

其它 schema 的完整模板位于各方案包的
`pkgs/rime-yuhao-<方案>/custom-config.nix`，可用字段和上面的例子相同。

### 带注释的模板（按需取消注释）

如果只想修改少量选项，可以从下面的注释版本开始，取消需要的那一行：

```nix
programs.yuhao-rime.custom.yuming = {
  # 方案名
  # "schema/name" = "大明輸入法";

  # 每页候选数量
  # "menu/page_size" = 6;

  # 外观与输入框
  # "style/horizontal" = true;  # Windows 横排候选栏
  # "style/candidate_list_layout" = "linear";  # macOS 横排候选栏
  # "style/inline_preedit" = false;  # 候选栏内置(true)还是独立(false)
  # "style/preedit_type" = "preview";  # composition 显示字母，preview 显示候选
  # "style/inline_candidate" = true;  # macOS 候选显示字母(false)还是候选(true)
  # "style/layout/margin_x" = -1;  # Windows 关闭候选栏
  # "style/alpha" = 0.01;  # macOS 隐藏候选栏
  # "style/font_face" = "Yuniversus, WenJinMinchoP0-Regular, WenJinMinchoP2-Regular, WenJinMinchoP3-Regular, TH-Tshyn-P0, TH-Tshyn-P1, TH-Tshyn-P2";

  # 自动选择唯一候选
  # "speller/auto_select" = false;

  # 控制开关默认值（0 为第一个，1 为第二个，2 为第三个）
  # "switches/@0/reset" = 1;  # [原始排序, 常用字優先]
  # "switches/@1/reset" = 1;  # [全部漢字, 僅常用字, 僅簡化字, 僅傳統字]
  # "switches/@2/reset" = 1;  # [字詞同出, 全碼出單]
  # "switches/@3/reset" = 2;  # [隱藏注解, 二重注解, 多重註解]
  # "switches/@4/reset" = 1;  # [預測提示, 精確匹配]
  # "switches/@5/reset" = 1;  # [有空格簡, 無空格簡]
  # "switches/@6/reset" = 1;  # [陸標拆分, 臺標拆分]
  # "switches/@7/reset" = 1;  # [简保持, 简转繁]
  # "switches/@8/reset" = 1;  # [繁保持, 繁轉簡]
  # "switches/@9/reset" = 1;  # [中文, 西文]
  # "switches/@10/reset" = 1;  # [半角, 全角]
  # "switches/@11/reset" = 1;  # [。，, ．，]

  # 全码长度（取消注释并改成六码示例）
  # "speller/algebra" = [
  #   "xform/^([a-z]{1,6})[a-z]*$/$1/"
  # ];
};
```

全部注释时不会生成 `yuming.custom.yaml`；取消注释任意键后只生成该 schema 的
custom 配置。

### 可用主题

`programs.yuhao-rime.fcitx5.theme.name` 可设为 `plasma`，或者以下默认 1x Mellow 主题目录名之一：

如果保持默认 `fcitx5.theme.name = "plasma"`，模块不会安装 Mellow 主题资源；只有在显式指定
Mellow 主题名时才会把主题包装进 fcitx5 addons / 软链到用户主题目录。

```text
mellow-youlan
mellow-youlan-dark
mellow-compact-youlan
mellow-compact-youlan-dark
mellow-graphite
mellow-graphite-dark
mellow-compact-graphite
mellow-compact-graphite-dark
mellow-sakura
mellow-sakura-dark
mellow-compact-sakura
mellow-compact-sakura-dark
mellow-vermilion
mellow-vermilion-dark
mellow-compact-vermilion
mellow-compact-vermilion-dark
mellow-wechat
mellow-wechat-dark
mellow-compact-wechat
mellow-compact-wechat-dark
```

如果需要使用其它 fcitx5 主题（不在上述列表中），请设置 `fcitx5.theme.enable = false`，并在自己的
`i18n.inputMethod.fcitx5.settings` 或图形界面里单独设置 `Theme`。
