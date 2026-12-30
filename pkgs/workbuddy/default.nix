# WorkBuddy（腾讯云 CodeBuddy 的 AI Agent 办公桌面端）官方只发布 deb / rpm / dmg / exe
# 预编译包，这里解包官方 x86_64 deb 后重新打包成 Nix 包，得到 pkgs.workbuddy。
#
# 上游下载信息来自官方接口：
#   https://www.workbuddy.cn/v2/update?platform=workbuddy-linux-x64-deb
# 返回 JSON 里的 `version` / `url` / `sha256hash`，升级版本时改 version、url 和 hash
# （hash 直接由返回的 sha256hash 转成 SRI，或用 lib.fakeHash 构建一次抄报错里的 hash）。
#
# 注意：官方 CDN 上的文件名带构建号和提交号，旧版本文件会被移走，
# 因此升级时 url 里的那两个后缀也要一起改。
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libayatana-appindicator,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libuuid,
  libxkbcommon,
  nspr,
  nss,
  pango,
  systemd,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxrandr,
  libxrender,
  libxscrnsaver,
  libxshmfence,
  libxtst,
  xdg-utils,
}:

let
  runtimeLibs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libayatana-appindicator
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libsecret
    libuuid
    libxkbcommon
    nspr
    nss
    pango
    systemd
    libx11
    libxscrnsaver
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxtst
    libxcb
    libxshmfence
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "workbuddy";
  version = "5.11.8.45417984";

  src = fetchurl {
    url = "https://download.codebuddy.cn/workbuddy/saas/linux-x64-deb/WorkBuddy-linux-x64-deb-${finalAttrs.version}-2cb2a2cb.deb";
    hash = "sha256-kW0ajgjzOwtjdtb+mdMP4+FbpoCgP36+UCN+6NdXaiI=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  # Electron 应用常见的直接依赖；autopatchelf 会据此补 RPATH。
  buildInputs = runtimeLibs;

  # 捆绑的 koffi 里带了一份 musl 预编译二进制（musl_x64/koffi.node），
  # 它依赖 libc.musl-x86_64.so.1。NixOS 是 glibc，运行时会用 glibc_x64 那份，
  # 这里直接忽略这条依赖即可。
  autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

  # 只解包 deb 的数据文件，不执行 maintainer scripts
  # （上游 postinst 会去 chmod /opt/WorkBuddy/chrome-sandbox 并写 /etc，Nix 里不需要）。
  unpackCmd = "dpkg-deb --fsys-tarfile $curSrc | tar -x --no-same-owner";
  # deb 解包后顶层是 opt/、usr/ 等多个目录，直接在当前目录构建。
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # 通过 resources/app.asar 定位应用根目录，避免硬编码大小写。
    asar=$(find opt -type f -path '*/resources/app.asar' -print -quit)
    if [ -z "$asar" ]; then
      echo "workbuddy: 找不到 resources/app.asar，deb 目录结构可能已变化" >&2
      exit 1
    fi
    appDir=$(dirname "$(dirname "$asar")")

    mkdir -p "$out/opt" "$out/bin" "$out/share"
    cp -r "$appDir" "$out/opt/WorkBuddy"

    exe="$out/opt/WorkBuddy/workbuddy"
    if [ ! -x "$exe" ]; then
      echo "workbuddy: 找不到可执行文件 $exe" >&2
      exit 1
    fi

    # chrome-sandbox 需要 setuid root 才能启用沙箱，Nix store 里无法满足，
    # 交给系统自带的 userns 沙箱路径；同时补上 LD_LIBRARY_PATH 和 xdg-open。
    makeWrapper "$exe" "$out/bin/workbuddy" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"

    # 桌面文件与图标。
    desktop=$(find usr/share/applications -type f -name '*.desktop' -print -quit)
    if [ -n "$desktop" ]; then
      install -Dm444 "$desktop" "$out/share/applications/workbuddy.desktop"
      # 上游桌面文件写的是 /opt/WorkBuddy/workbuddy，换成包装出来的 workbuddy。
      sed -i 's|^Exec=.*|Exec=workbuddy %U|' "$out/share/applications/workbuddy.desktop"
    fi

    for dir in usr/share/icons usr/share/pixmaps usr/share/mime usr/share/metainfo; do
      if [ -d "$dir" ]; then
        cp -r "$dir" "$out/share/"
      fi
    done

    # 保留 deb 内的第三方组件许可声明，便于公开分发构建产物时满足许可证要求。
    licDir="$out/share/licenses/workbuddy"
    for f in \
      "$out/opt/WorkBuddy/LICENSE.electron.txt" \
      "$out/opt/WorkBuddy/LICENSES.chromium.html" \
      "$out/opt/WorkBuddy/resources/THIRD-PARTY-NOTICES.txt"; do
      if [ -f "$f" ]; then
        install -m 444 -D "$f" "$licDir/$(basename "$f")"
      fi
    done

    runHook postInstall
  '';

  meta = {
    description = "WorkBuddy desktop, an AI agent office application from Tencent CodeBuddy";
    longDescription = ''
      WorkBuddy is a desktop AI agent application from Tencent Cloud CodeBuddy.
      Upstream only ships prebuilt deb/rpm/dmg/exe packages; this derivation
      unpacks and patches the official x86_64 deb package.
    '';
    homepage = "https://www.workbuddy.cn";
    downloadPage = "https://www.workbuddy.cn/#download-section";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "workbuddy";
  };
})
