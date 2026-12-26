{ self, pkgs, cfg }:
let
  lib = pkgs.lib;
  system = pkgs.stdenv.hostPlatform.system;
  schemeNames = import ../../pkgs/rime-yuhao/scheme-names.nix;
  schemes = lib.unique cfg.schemes;

  selectedPackages = map (
    name:
    let
      chosen =
        if builtins.hasAttr name cfg.packages then
          cfg.packages.${name}
        else
          self.packages.${system}."rime-yuhao-${name}";
      rime = chosen.yuhaoRime or null;
    in
    if rime != null && rime.name == name then
      chosen
    else
      throw (
        "programs.yuhao-rime.packages.${name} 必须是 ${name} 方案的 rime-yuhao-* 包，"
        + "且需要带匹配的 passthru.yuhaoRime"
      )
  ) schemes;
  allSchemas = lib.concatMap (p: p.yuhaoRime.schemas) selectedPackages;
  schemaIds = map (s: s.schema) allSchemas;

  themePackage = self.packages.${system}.fcitx5-mellow-themes;

  installThemePackage = cfg.fcitx5.theme.enable && cfg.fcitx5.theme.name != "plasma";

  classicuiSettings =
    lib.optionalAttrs cfg.fcitx5.theme.enable { Theme = cfg.fcitx5.theme.name; }
    // lib.optionalAttrs (cfg.fcitx5.font != null) { Font = cfg.fcitx5.font; }
    // lib.optionalAttrs (cfg.fcitx5.useDarkTheme != null) {
      UseDarkTheme = cfg.fcitx5.useDarkTheme;
    }
    // lib.optionalAttrs (cfg.fcitx5.perScreenDpi != null) {
      PerScreenDPI = cfg.fcitx5.perScreenDpi;
    }
    // lib.optionalAttrs (cfg.fcitx5.wheelForPaging != null) {
      WheelForPaging = cfg.fcitx5.wheelForPaging;
    }
    // lib.optionalAttrs (cfg.fcitx5.verticalCandidateList != null) {
      "Vertical Candidate List" = cfg.fcitx5.verticalCandidateList;
    };

  formatIniValue = value: if builtins.isBool value then (if value then "True" else "False") else toString value;

  classicuiText =
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "${name}=${formatIniValue value}") classicuiSettings
    )
    + lib.optionalString (classicuiSettings != { }) "\n";

  invalidCustom = lib.filter (schema: !(lib.elem schema schemaIds)) (builtins.attrNames cfg.custom);

  unknownPackageSchemes = lib.filter (name: !(builtins.elem name schemeNames)) (
    builtins.attrNames cfg.packages
  );

  invalidPackages = lib.filter (
    name:
    builtins.elem name schemeNames
    && (
      let
        rime = cfg.packages.${name}.yuhaoRime or null;
      in
      rime == null || rime.name != name
    )
  ) (builtins.attrNames cfg.packages);

  candidatePatch = lib.optionalAttrs (cfg.settings.candidateCount != null) {
    "menu/page_size" = cfg.settings.candidateCount;
  };

  customTexts = lib.filterAttrs (_schema: text: text != "") (
    lib.genAttrs schemaIds (
      schema:
      let
        userPatch = cfg.custom.${schema} or null;
      in
      if builtins.isString userPatch then
        userPatch
      else
        let
          patch = candidatePatch // (if userPatch == null then { } else userPatch);
        in
        lib.optionalString (patch != { }) (self.lib.toRimeCustomYaml patch)
    )
  );
in
{
  inherit
    selectedPackages
    allSchemas
    schemaIds
    themePackage
    installThemePackage
    customTexts
    classicuiSettings
    classicuiText
    ;

  defaultCustomText = self.lib.toRimeCustomYaml {
    schema_list = map (s: { schema = s.schema; }) allSchemas;
  };

  assertions = [
    {
      assertion = cfg.schemes != [ ];
      message = "programs.yuhao-rime.schemes must not be empty.";
    }
    {
      assertion =
        !cfg.fcitx5.theme.enable
        || cfg.fcitx5.theme.name == "plasma"
        || lib.elem cfg.fcitx5.theme.name themePackage.themeDirs;
      message =
        "programs.yuhao-rime.fcitx5.theme.name `${cfg.fcitx5.theme.name}` is not `plasma` "
        + "or in fcitx5-mellow-themes.themeDirs; available: "
        + (lib.concatStringsSep ", " themePackage.themeDirs);
    }
    {
      assertion = invalidCustom == [ ];
      message =
        "programs.yuhao-rime.custom contains unknown schema_id: "
        + (lib.concatStringsSep ", " invalidCustom)
        + "; available: "
        + (lib.concatStringsSep ", " schemaIds);
    }
    {
      assertion = unknownPackageSchemes == [ ];
      message =
        "programs.yuhao-rime.packages contains unknown scheme(s): "
        + (lib.concatStringsSep ", " unknownPackageSchemes);
    }
    {
      assertion = invalidPackages == [ ];
      message =
        "programs.yuhao-rime.packages values must be rime-yuhao-* packages whose "
        + "passthru.yuhaoRime.name matches the key; invalid scheme(s): "
        + (lib.concatStringsSep ", " invalidPackages);
    }
  ];
}
