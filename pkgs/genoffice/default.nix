# GenOffice（Genspark 的开源 AI Office 套件）官方只发布 AppImage / deb / rpm
# 预编译包，这里解包官方 x86_64 deb 后重新打包成 Nix 包，得到 pkgs.genoffice。
#
# 上游：https://github.com/genspark-ai/genoffice （Apache-2.0，Electron 外壳）
# 升级版本：同时改 version 和 hash，hash 可以用
#   nix store prefetch-file --json <url> | jq -r .hash
# 或者直接写 lib.fakeHash 构建一次，从报错里抄 hash。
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
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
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
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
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
  pname = "genoffice";
  version = "0.15.1296";

  src = fetchurl {
    url = "https://github.com/genspark-ai/genoffice/releases/download/v${finalAttrs.version}/genoffice_${finalAttrs.version}_amd64.deb";
    hash = "sha256-dWnbi3DBhEh8qvAGjOZn2Ti4sSy89iHV6Zfo8mL830A=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  # Electron 应用常见的直接依赖；autopatchelf 会据此补 RPATH。
  buildInputs = runtimeLibs;

  # 只解包 deb 的数据文件，不执行 maintainer scripts。
  unpackCmd = "dpkg-deb --fsys-tarfile $curSrc | tar -x --no-same-owner";
  # deb 解包后顶层是 opt/、usr/ 等多个目录，直接在当前目录构建。
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # electron-builder 的 deb 通常把应用放在 opt/GenOffice（大小写可能不同）。
    # 通过 resources/app.asar 定位应用根目录，避免硬编码目录名。
    asar=$(find opt -type f -path '*/resources/app.asar' -print -quit)
    if [ -z "$asar" ]; then
      echo "genoffice: 找不到 resources/app.asar，deb 目录结构可能已变化" >&2
      exit 1
    fi
    appDir=$(dirname "$(dirname "$asar")")

    mkdir -p "$out/opt" "$out/bin" "$out/share"
    cp -r "$appDir" "$out/opt/GenOffice"

    exe="$out/opt/GenOffice/genoffice"
    if [ ! -x "$exe" ]; then
      echo "genoffice: 找不到可执行文件 $exe" >&2
      exit 1
    fi

    makeWrapper "$exe" "$out/bin/genoffice" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"

    # 桌面文件与图标。
    desktop=$(find usr/share/applications -type f -name '*.desktop' -print -quit)
    if [ -n "$desktop" ]; then
      install -Dm444 "$desktop" "$out/share/applications/genoffice.desktop"
      # 上游桌面文件写的是 /opt/GenOffice/genoffice，换成包装出来的 genoffice。
      sed -i 's|^Exec=.*|Exec=genoffice %U|' "$out/share/applications/genoffice.desktop"
    fi

    for dir in usr/share/icons usr/share/pixmaps usr/share/mime usr/share/metainfo; do
      if [ -d "$dir" ]; then
        cp -r "$dir" "$out/share/"
      fi
    done

    # 保留上游 LICENSE / NOTICE 以及 deb 内的第三方组件许可声明，
    # 便于公开分发构建产物时满足许可证要求。
    licDir="$out/share/licenses/genoffice"
    install -m 444 -D ${./LICENSE} "$licDir/LICENSE"
    install -m 444 -D ${./NOTICE} "$licDir/NOTICE"
    for f in \
      "$out/opt/GenOffice/LICENSE.electron.txt" \
      "$out/opt/GenOffice/LICENSES.chromium.html" \
      "$out/opt/GenOffice/resources/THIRD-PARTY-NOTICES.txt"; do
      if [ -f "$f" ]; then
        install -m 444 -D "$f" "$licDir/$(basename "$f")"
      fi
    done

    runHook postInstall
  '';

  meta = {
    description = "Open-source AI office suite with Docs, Sheets, Slides, PDF and Markdown editors";
    longDescription = ''
      GenOffice is an Electron-based office suite from Genspark that edits native
      Office formats (docx/xlsx/pptx) in place and keeps AI edits reversible.
      Upstream only ships prebuilt AppImage/deb/rpm packages; this derivation
      unpacks and patches the official x86_64 deb package.
    '';
    homepage = "https://github.com/genspark-ai/genoffice";
    downloadPage = "https://github.com/genspark-ai/genoffice/releases";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "genoffice";
  };
})
