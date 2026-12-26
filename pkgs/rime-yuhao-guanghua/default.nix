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
    throw "rime-yuhao-guanghua: 未知宇浩版本 `${version}`"
  );
  schemeRelease = release.schemes.guanghua or (
    throw "rime-yuhao-guanghua: 宇浩版本 `${version}` 不提供 guanghua 方案"
  );

  defaultSchemas = [
    {
      schema = "yulight_sc";
      label = "光华·陆标简码";
    }
    {
      schema = "yulight_tc";
      label = "光华·古籍简码";
    }
    {
      schema = "yulight_tw";
      label = "光华·台标简码";
    }
  ];

  resolvedHash = if hash != null then hash else schemeRelease.hash;
  resolvedOrder = if order != null then order else schemeRelease.order or 4;
  resolvedSchemas = if schemas != null then schemas else schemeRelease.schemas or defaultSchemas;
in
(import ../rime-yuhao/mk-scheme.nix {
  inherit lib stdenvNoCC fetchurl unzip;
}) {
  schemeName = "guanghua";
  description = "Yuhao Guanghua Chinese input method schema for Rime";
  inherit version customConfig;
  hash = resolvedHash;
  order = resolvedOrder;
  schemas = resolvedSchemas;
  customConfigFile = ./custom-config.nix;
}
