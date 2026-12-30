#!/usr/bin/env bash
# 把 pkgs/workbuddy/default.nix 更新到官方最新版本。
#
# 依赖：curl、jq、nix（需要 nix hash convert）。
# 用法：./pkgs/workbuddy/update.sh
#
# 官方接口同时返回 version、deb 地址和 sha256，因此不需要下载 deb；
# 已是最新版本时不改动文件，退出码为 0。
set -euo pipefail

for cmd in curl jq nix sed; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "workbuddy: 缺少命令 $cmd" >&2
    exit 1
  fi
done

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
nix_file="$script_dir/default.nix"
api_url="${WORKBUDDY_UPDATE_URL:-https://www.workbuddy.cn/v2/update?platform=workbuddy-linux-x64-deb}"

current_version=$(sed -nE 's/^[[:space:]]*version = "([^"]+)".*/\1/p' "$nix_file" | head -n1)
if [ -z "$current_version" ]; then
  echo "workbuddy: 无法从 $nix_file 读取当前 version" >&2
  exit 1
fi

info=$(curl -fsSL "$api_url")
new_version=$(jq -er '.version' <<<"$info")
new_deb_url=$(jq -er '.url' <<<"$info")
new_sha256=$(jq -er '.sha256hash' <<<"$info")
new_hash=$(nix hash convert --hash-algo sha256 --to sri "$new_sha256")

if [ "$new_version" = "$current_version" ]; then
  echo "workbuddy: 已是最新版本 $current_version"
  exit 0
fi

# 官方 CDN 的 URL 里带着版本号和构建号/提交号：把版本号换回
# ${finalAttrs.version} 插值，只保留后半段后缀；格式不符时退回写完整 URL。
new_url_value="$new_deb_url"
if [[ "$new_deb_url" == *"/WorkBuddy-linux-x64-deb-${new_version}-"* ]]; then
  new_url_value=$(sed -e "s|WorkBuddy-linux-x64-deb-${new_version}-|WorkBuddy-linux-x64-deb-\${finalAttrs.version}-|" <<<"$new_deb_url")
fi

# 转义 sed 替换里的特殊字符（值里有 & 或分隔符 | 时会出问题）。
escape_sed() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

escaped_version=$(escape_sed "$new_version")
escaped_url=$(escape_sed "$new_url_value")
escaped_hash=$(escape_sed "$new_hash")

sed -i -E "s|^([[:space:]]*version = \")[^\"]*(\";)|\1${escaped_version}\2|" "$nix_file"
sed -i -E "s|^([[:space:]]*url = \")[^\"]*(\";)|\1${escaped_url}\2|" "$nix_file"
sed -i -E "s|^([[:space:]]*hash = \")[^\"]*(\";)|\1${escaped_hash}\2|" "$nix_file"

echo "workbuddy: $current_version -> $new_version"
echo "  url:  $new_deb_url"
echo "  hash: $new_hash"
