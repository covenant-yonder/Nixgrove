let
  releases = import ../rime-yuhao/releases.nix;
in
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  customConfig ? { },
  version ? releases.default,
  hash ? null,
  order ? null,
  schemas ? null,
}:
let
  release = releases.releases.${version} or (
    throw "rime-yuhao-lingming: 未知宇浩版本 `${version}`"
  );
  schemeRelease = release.schemes.lingming or (
    throw "rime-yuhao-lingming: 宇浩版本 `${version}` 不提供 lingming 方案"
  );

  defaultSchemas = [
    {
      schema = "yuling";
      label = "灵明";
    }
    {
      schema = "yuling_fluency";
      label = "灵明·语流";
    }
    {
      schema = "yuling_essence";
      label = "灵明·纯净";
    }
    {
      schema = "yuling_pop";
      label = "灵明·顶真";
    }
    {
      schema = "yuling_extreme";
      label = "灵明·五行";
    }
  ];

  resolvedHash = if hash != null then hash else schemeRelease.hash;
  resolvedOrder = if order != null then order else schemeRelease.order or 1;
  resolvedSchemas = if schemas != null then schemas else schemeRelease.schemas or defaultSchemas;
in
(import ../rime-yuhao/mk-scheme.nix {
  inherit lib stdenvNoCC fetchurl unzip;
}) {
  schemeName = "lingming";
  description = "Yuhao Lingming Chinese input method schema for Rime";
  inherit version customConfig;
  hash = resolvedHash;
  order = resolvedOrder;
  schemas = resolvedSchemas;
  customConfigFile = ./custom-config.nix;
}
