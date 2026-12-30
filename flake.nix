{
  description = "Personal Nix packages: Yuhao input method Rime schemas, fcitx5 themes, GenOffice and WorkBuddy";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      lib = nixpkgs.lib;
      forAllSystems = lib.genAttrs lib.systems.flakeExposed;

      yuhaoSchemeNames = import ./pkgs/rime-yuhao/scheme-names.nix;
      yuhaoReleases = import ./pkgs/rime-yuhao/releases.nix;

      versionAttr = version: builtins.replaceStrings [ "." "-" ] [ "_" "_" ] version;

      yuhaoPackageForRelease =
        pkgs: scheme: version: entry:
        pkgs.callPackage (./pkgs + "/rime-yuhao-${scheme}") (
          entry // { inherit version; }
        );

      # 生成宇浩方案包：无版本号默认包 + 版本注册表中所有方案的版本化包。
      # 包名只从 releases.nix 的纯数据计算，不读取 derivation 的 meta/version，
      # 避免 overlay 在 nixpkgs fixed point 中求值 derivation 时递归。
      rimePackagesFor =
        pkgs:
        let
          perScheme = lib.genAttrs yuhaoSchemeNames (
            scheme:
            let
              schemeDir = ./pkgs + "/rime-yuhao-${scheme}";
              releaseEntries = lib.filterAttrs (
                _version: release: builtins.hasAttr scheme release.schemes
              ) yuhaoReleases.releases;
              releasePackages = lib.mapAttrs' (
                version: release:
                lib.nameValuePair (
                  "rime-yuhao-${scheme}_${release.suffix or (versionAttr version)}"
                ) (yuhaoPackageForRelease pkgs scheme version release.schemes.${scheme})
              ) releaseEntries;
            in
            {
              "rime-yuhao-${scheme}" =
                pkgs.callPackage schemeDir { version = yuhaoReleases.default; };
            }
            // releasePackages
          );
        in
        lib.foldl' (acc: entry: acc // entry) { } (lib.attrValues perScheme);

      mellowThemesFor =
        pkgs:
        {
          fcitx5-mellow-themes = pkgs.callPackage ./pkgs/fcitx5-mellow-themes { };
        };

      # GenOffice 和 WorkBuddy 打包的是 Linux deb 包，只在 Linux 上提供。
      genofficePackagesFor =
        pkgs:
        nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          genoffice = pkgs.callPackage ./pkgs/genoffice { };
        };

      workbuddyPackagesFor =
        pkgs:
        nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          workbuddy = pkgs.callPackage ./pkgs/workbuddy { };
        };

      packagesFor =
        pkgs:
        rimePackagesFor pkgs
        // mellowThemesFor pkgs
        // genofficePackagesFor pkgs
        // workbuddyPackagesFor pkgs;

      rimeOverlay = final: _prev: rimePackagesFor final;
      mellowOverlay = final: _prev: mellowThemesFor final;
      # 不在 overlay 里读取 final.stdenv（会与 overlays.default 反复求值），用 prev 判断平台。
      genofficeOverlay = final: prev: lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
        genoffice = final.callPackage ./pkgs/genoffice { };
      };
      workbuddyOverlay = final: prev: lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
        workbuddy = final.callPackage ./pkgs/workbuddy { };
      };

      pkgsFor = system: import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      # The Rime data is unfree (CC BY-NC-ND 4.0), so allow it for the
      # packages exposed by this flake. Consumers using the overlay still
      # need their own `allowUnfree` setting.
      packages = forAllSystems (system: packagesFor (pkgsFor system));

      # `overlays.default` adds everything; the smaller overlays are for
      # consumers that only want a subset (and avoid overriding nixpkgs' own
      # fcitx5-mellow-themes when not needed).
      overlays = {
        default =
          final: prev:
          rimeOverlay final prev
          // mellowOverlay final prev
          // genofficeOverlay final prev
          // workbuddyOverlay final prev;
        rime-yuhao = rimeOverlay;
        fcitx5-mellow-themes = mellowOverlay;
        genoffice = genofficeOverlay;
        workbuddy = workbuddyOverlay;
      };

      lib = {
        # Render a Rime `patch` mapping as YAML that Rime can consume.
        # JSON is used because it is valid YAML and avoids a build-time
        # YAML generator dependency.
        toRimeCustomYaml = settings: builtins.toJSON { patch = settings; } + "\n";
      };

      nixosModules.yuhao-rime = import ./modules/nixos/yuhao-rime.nix { inherit self; };
      homeManagerModules.yuhao-rime = import ./modules/home-manager/yuhao-rime.nix { inherit self; };
    };
}
