# 宇浩输入法各 Rime 方案包的公共构建逻辑。
# 每个方案目录只提供自己的版本、hash、schema 列表等元数据，
# 这里统一下载、安装和校验 customConfig。
{ lib, stdenvNoCC, fetchurl, unzip }:
{
  schemeName,
  order,
  version,
  hash,
  description,
  schemas,
  customConfig ? { },
  customConfigFile ? null,
}:
let
  schemeSchemaIds = map (s: s.schema) schemas;
  unknownSchemas = lib.filter (schema: !(builtins.elem schema schemeSchemaIds)) (
    builtins.attrNames customConfig
  );

  # customConfig 的值可以是属性集（自动生成 patch: YAML），
  # 也可以是完整的 custom YAML 文本。
  renderCustom =
    _schema: patch:
    if builtins.isString patch then patch else builtins.toJSON { patch = patch; } + "\n";

  customPatches =
    if unknownSchemas == [ ] then
      lib.mapAttrs renderCustom customConfig
    else
      throw (
        "rime-yuhao-${schemeName} 的 customConfig 含未知 schema_id："
        + "${lib.concatStringsSep "、" unknownSchemas}；"
        + "可选：${lib.concatStringsSep "、" schemeSchemaIds}"
      );

  schemaExample = lib.concatMapStrings (s: "    - schema: ${s.schema}\n") schemas;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rime-yuhao-${schemeName}";
  inherit version;

  src = fetchurl {
    url = "https://github.com/forfudan/yuhao-ime-release/releases/download/v${finalAttrs.version}/${schemeName}_v${finalAttrs.version}.zip";
    inherit hash;
  };

  nativeBuildInputs = [ unzip ];
  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    unzip -q $src -d source
    cd source

    # The release archive stores the Rime files in schema/; Rime expects them
    # directly in its data directory.
    mkdir -p $out/share/rime-data
    cp -r schema/. $out/share/rime-data/
    # This is a user-level configuration snippet. Shipping it as the shared
    # default.custom.yaml would conflict with other Rime data packages.
    rm -f $out/share/rime-data/default.custom.yaml

    # Optional Rime custom patches. With the default empty attribute set no
    # <schema>.custom.yaml is shipped, so Rime uses the schema defaults.
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        schema: content: ''
          printf '%s' ${lib.escapeShellArg content} > "$out/share/rime-data/${schema}.custom.yaml"
        ''
      ) customPatches
    )}

    # Keep platform-specific extras out of Rime's data directory.
    mkdir -p $out/share/yuhao-ime/${schemeName}
    cp readme.txt schema/default.custom.yaml $out/share/yuhao-ime/${schemeName}/
    for dir in custom fonts mabiao themes trime; do
      if [ -d "$dir" ]; then
        cp -r "$dir" $out/share/yuhao-ime/${schemeName}/
      fi
    done

    runHook postInstall
  '';

  passthru = {
    # rime.nix 等下游可以通过它自动得到方案顺序和 schema_list，
    # 不需要在消费端再手写一份方案表。
    yuhaoRime = {
      name = schemeName;
      inherit order schemas;
    };
  } // lib.optionalAttrs (customConfigFile != null) {
    # 该包的完整 customConfig Nix 模板。
    inherit customConfigFile;
  };

  meta = {
    inherit description;
    longDescription = ''
      ${description}.

      It includes ${lib.concatMapStringsSep ", " (s: s.schema) schemas}.

      Rime data is installed into `share/rime-data`; use it together with the
      `rime-data` package so shared files such as `symbols.yaml` are available.
      To enable the schemas, add them to your Rime `default.custom.yaml`, for
      example:

      ```yaml
      patch:
        schema_list:
      ${lib.removeSuffix "\n" schemaExample}
      ```

      Optional Rime custom patches can be supplied through the `customConfig`
      argument when overriding the package.

      The upstream example configuration, platform-specific tables, fonts and
      readme are installed under `share/yuhao-ime/${schemeName}`.
    '';
    homepage = "https://github.com/forfudan/yuhao-ime-release";
    downloadPage = "https://github.com/forfudan/yuhao-ime-release/releases";
    changelog = "https://github.com/forfudan/yuhao-ime-release/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.cc-by-nc-nd-40;
    platforms = lib.platforms.all;
  };
})
