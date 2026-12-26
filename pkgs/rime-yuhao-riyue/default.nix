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
    throw "rime-yuhao-riyue: 未知宇浩版本 `${version}`"
  );
  schemeRelease = release.schemes.riyue or (
    throw "rime-yuhao-riyue: 宇浩版本 `${version}` 不提供 riyue 方案"
  );

  defaultSchemas = [
    {
      schema = "yuming";
      label = "日月·大明";
    }
    {
      schema = "yuming_tw";
      label = "日月·传统";
    }
    {
      schema = "yuming_essence";
      label = "日月·整句";
    }
  ];

  resolvedHash = if hash != null then hash else schemeRelease.hash;
  resolvedOrder = if order != null then order else schemeRelease.order or 0;
  resolvedSchemas = if schemas != null then schemas else schemeRelease.schemas or defaultSchemas;
in
(import ../rime-yuhao/mk-scheme.nix {
  inherit lib stdenvNoCC fetchurl unzip;
}) {
  schemeName = "riyue";
  description = "Yuhao Riyue Chinese input method schema for Rime";
  inherit version customConfig;
  hash = resolvedHash;
  order = resolvedOrder;
  schemas = resolvedSchemas;
  customConfigFile = ./custom-config.nix;
}
