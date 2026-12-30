#!/usr/bin/env bash
# 把 pkgs/genoffice/default.nix 更新到 GitHub 上的最新 release。
#
# 依赖：curl、jq、nix（nix store prefetch-file）。
# 用法：./pkgs/genoffice/update.sh
#
# 版本号来自 releases/latest 的跳转地址；deb 的 hash 用
# `nix store prefetch-file` 计算（输出 SRI），同时会把文件放进本机 Nix store，
# 后续 nix build 可以直接复用，不会重复下载。
set -euo pipefail

for cmd in curl jq nix sed; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "genoffice: 缺少命令 $cmd" >&2
    exit 1
  fi
done

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
nix_file="$script_dir/default.nix"
repo="${GENOFFICE_REPO:-genspark-ai/genoffice}"

current_version=$(sed -nE 's/^[[:space:]]*version = "([^"]+)".*/\1/p' "$nix_file" | head -n1)
if [ -z "$current_version" ]; then
  echo "genoffice: 无法从 $nix_file 读取当前 version" >&2
  exit 1
fi

# releases/latest 会 302 到 /releases/tag/vX.Y.Z，这样不用调用 GitHub API，
# 也不受未认证请求的频率限制。
latest_url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/${repo}/releases/latest")
latest_tag=$(sed -nE 's|.*/releases/tag/([^/?#]+).*|\1|p' <<<"$latest_url")
if [ -z "$latest_tag" ]; then
  echo "genoffice: 无法从 $latest_url 解析最新版本号" >&2
  exit 1
fi
new_version="${latest_tag#v}"

if [ "$new_version" = "$current_version" ]; then
  echo "genoffice: 已是最新版本 $current_version"
  exit 0
fi

new_deb_url="https://github.com/${repo}/releases/download/v${new_version}/genoffice_${new_version}_amd64.deb"
new_hash=$(nix store prefetch-file --json "$new_deb_url" | jq -er '.hash')

# 转义 sed 替换里的特殊字符（值里有 & 或分隔符 | 时会出问题）。
escape_sed() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

escaped_version=$(escape_sed "$new_version")
escaped_hash=$(escape_sed "$new_hash")

sed -i -E "s|^([[:space:]]*version = \")[^\"]*(\";)|\1${escaped_version}\2|" "$nix_file"
sed -i -E "s|^([[:space:]]*hash = \")[^\"]*(\";)|\1${escaped_hash}\2|" "$nix_file"

echo "genoffice: $current_version -> $new_version"
echo "  url:  $new_deb_url"
echo "  hash: $new_hash"
