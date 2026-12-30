#!/usr/bin/env bash
# 把 pkgs/rime-yuhao/releases.nix 更新到上游最新正式版本。
#
# 只跟随正式 release：带 `-` / `+` 的预发布版本（beta、rc 等）会被跳过；
# 同时把 `default` 指向该最新正式版本，这样默认包
# （programs.yuhao-rime 等走默认版本的地方）拿到的就是最新版。
#
# 依赖：curl、jq、nix（nix store prefetch-file）。
# 用法：./pkgs/rime-yuhao/update.sh
#
# 各方案的 zip hash 用 `nix store prefetch-file` 现场算（输出 SRI），
# 并把 zip 存入本机 Nix store，后续 nix build 可以直接复用。
set -euo pipefail

for cmd in curl jq nix sed awk grep; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "rime-yuhao: 缺少命令 $cmd" >&2
    exit 1
  fi
done

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
nix_file="$script_dir/releases.nix"
scheme_names_file="$script_dir/scheme-names.nix"
repo="${YUHAO_REPO:-forfudan/yuhao-ime-release}"

mapfile -t schemes < <(sed -nE 's/^[[:space:]]*"([^"]+)"[[:space:]]*$/\1/p' "$scheme_names_file")
if [ "${#schemes[@]}" -eq 0 ]; then
  echo "rime-yuhao: 无法从 $scheme_names_file 读取方案列表" >&2
  exit 1
fi

current_default=$(sed -nE 's/^[[:space:]]*default = "([^"]+)".*/\1/p' "$nix_file" | head -n1)
if [ -z "$current_default" ]; then
  echo "rime-yuhao: 无法从 $nix_file 读取当前 default 版本" >&2
  exit 1
fi

# releases/latest 只指向正式 release（不包含 prerelease），
# 不需要调用 GitHub API，也不受未认证请求的频率限制。
latest_url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/${repo}/releases/latest")
latest_tag=$(sed -nE 's|.*/releases/tag/([^/?#]+).*|\1|p' <<<"$latest_url")
if [ -z "$latest_tag" ]; then
  echo "rime-yuhao: 无法从 $latest_url 解析最新版本号" >&2
  exit 1
fi
new_version="${latest_tag#v}"

# 双保险：即使上游把预发布版本标成了 latest，也跳过。
case "$new_version" in
  *-* | *+*)
    echo "rime-yuhao: 最新 release $latest_tag 是预发布版本，跳过"
    exit 0
    ;;
esac

entry_exists=false
if grep -qF "\"${new_version}\" = {" "$nix_file"; then
  entry_exists=true
fi

if [ "$entry_exists" = true ] && [ "$current_default" = "$new_version" ]; then
  echo "rime-yuhao: 已是最新正式版本 $new_version"
  exit 0
fi

escape_sed() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

set_default() {
  local escaped_version
  escaped_version=$(escape_sed "$1")
  sed -i -E "s|^([[:space:]]*default = \")[^\"]*(\";)|\1${escaped_version}\2|" "$nix_file"
}

if [ "$entry_exists" = true ]; then
  set_default "$new_version"
  echo "rime-yuhao: default $current_default -> $new_version（版本条目已存在）"
  exit 0
fi

# 从 release 页面读取资产列表，判断哪些方案在这一版有 zip。
assets_page=$(curl -fsSL "https://github.com/${repo}/releases/expanded_assets/${latest_tag}")
asset_names=$(grep -oE '/releases/download/[^"]+' <<<"$assets_page" | sed 's|.*/||' | sort -u)

present_schemes=()
for scheme in "${schemes[@]}"; do
  asset="${scheme}_v${new_version}.zip"
  if grep -Fxq "$asset" <<<"$asset_names"; then
    present_schemes+=("$scheme")
  else
    echo "rime-yuhao: 警告：${latest_tag} 没有 ${asset}，跳过该方案" >&2
  fi
done
if [ "${#present_schemes[@]}" -eq 0 ]; then
  echo "rime-yuhao: ${latest_tag} 没有找到任何方案的 zip" >&2
  exit 1
fi

block=$'\n'
block+="    \"${new_version}\" = {"$'\n'
block+="      schemes = {"$'\n'
for scheme in "${present_schemes[@]}"; do
  zip_url="https://github.com/${repo}/releases/download/v${new_version}/${scheme}_v${new_version}.zip"
  hash=$(nix store prefetch-file --json "$zip_url" | jq -er '.hash')
  block+="        ${scheme} = {"$'\n'
  block+="          hash = \"${hash}\";"$'\n'
  block+="        };"$'\n'
done
block+="      };"$'\n'
block+="    };"$'\n'

# 把新版本条目插在 releases = { ... } 的结束括号（缩进两格的 `};`）之前。
tmp_file=$(mktemp)
trap 'rm -f "$tmp_file"' EXIT
awk -v block="$block" '
  !inserted && /^  \};$/ {
    printf "%s", block
    inserted = 1
  }
  { print }
' "$nix_file" > "$tmp_file"
mv "$tmp_file" "$nix_file"

if [ "${#present_schemes[@]}" -eq "${#schemes[@]}" ]; then
  set_default "$new_version"
  echo "rime-yuhao: 新增版本 $new_version，default $current_default -> $new_version"
else
  echo "rime-yuhao: 新增版本 $new_version（方案不完整，default 保持 $current_default）"
fi
