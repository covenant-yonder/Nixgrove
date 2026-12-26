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
    throw "rime-yuhao-xingchen: 未知宇浩版本 `${version}`"
  );
  schemeRelease = release.schemes.xingchen or (
    throw "rime-yuhao-xingchen: 宇浩版本 `${version}` 不提供 xingchen 方案"
  );

  defaultSchemas = [
    {
      schema = "yustar";
      label = "星陈·繁简通打";
    }
    {
      schema = "yustar_sc";
      label = "星陈·陆标简码";
    }
    {
      schema = "yustar_tw";
      label = "星陈·台标简码";
    }
  ];

  resolvedHash = if hash != null then hash else schemeRelease.hash;
  resolvedOrder = if order != null then order else schemeRelease.order or 3;
  resolvedSchemas = if schemas != null then schemas else schemeRelease.schemas or defaultSchemas;
in
(import ../rime-yuhao/mk-scheme.nix {
  inherit lib stdenvNoCC fetchurl unzip;
}) {
  schemeName = "xingchen";
  description = "Yuhao Xingchen Chinese input method schema for Rime";
  inherit version customConfig;
  hash = resolvedHash;
  order = resolvedOrder;
  schemas = resolvedSchemas;
  customConfigFile = ./custom-config.nix;
}
