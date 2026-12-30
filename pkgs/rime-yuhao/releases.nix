# 宇浩输入法版本注册表。
#
# `default` 是所有方案的默认包使用的版本，必须是 `releases` 的 key，并且该版本
# 必须包含五个方案的 hash。修改 `default` 即可统一切换五个方案的默认版本。
#
# `releases.<version>.suffix` 是生成带版本号包名时使用的后缀，例如
# `rime-yuhao-guanghua_3_13_0`；省略时使用版本号把 `.` 和 `-`
# 替换成 `_` 的结果。
#
# `releases.<version>.schemes.<scheme>` 中：
# - `hash` 必填，是上游 release zip 的 SRI hash；
# - `schemas` / `order` 可选，用于覆盖该版本下该方案与 default.nix 不同的元数据。
#
# 某个方案在某个版本没有发布 zip 时，不写该方案的条目即可；但 `default`
# 指向的版本必须包含所有方案。
{
  default = "3.13.0";

  releases = {
    "3.13.0" = {
      suffix = "3_13_0";
      schemes = {
        guanghua = {
          hash = "sha256-UNx0pbOcppnqVPwxu1uNSRx1qZrTpcseL8cAo85xTsA=";
        };
        lingming = {
          hash = "sha256-PMQB1Di/fPaaQbCem3TyzqQ/gX46vTgGT93u12Eod4M=";
        };
        qingyun = {
          hash = "sha256-llMeUCtdtg8aeSerUADNNctmmk1IpNB9WrBgLBr5B4A=";
        };
        riyue = {
          hash = "sha256-XyaGa6I7ieSFga7JqG7NvjanqtuW8FkRRxtU5KGWR4A=";
        };
        xingchen = {
          hash = "sha256-Y9WQiDy/I1cipHAjanC+vFRA6ZkbMKooQXarT1cdrNA=";
        };
      };
    };
  };
}
