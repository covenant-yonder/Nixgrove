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
    throw "rime-yuhao-qingyun: 未知宇浩版本 `${version}`"
  );
  schemeRelease = release.schemes.qingyun or (
    throw "rime-yuhao-qingyun: 宇浩版本 `${version}` 不提供 qingyun 方案"
  );

  defaultSchemas = [
    {
      schema = "yujoy";
      label = "卿云·繁简通打";
    }
    {
      schema = "yujoy_sc";
      label = "卿云·陆标简码";
    }
    {
      schema = "yujoy_tw";
      label = "卿云·台标简码";
    }
    {
      schema = "yujoy_fluency";
      label = "卿云·全码连打";
    }
    {
      schema = "yujoy_full";
      label = "卿云·全码单字";
    }
  ];

  resolvedHash = if hash != null then hash else schemeRelease.hash;
  resolvedOrder = if order != null then order else schemeRelease.order or 2;
  resolvedSchemas = if schemas != null then schemas else schemeRelease.schemas or defaultSchemas;
in
(import ../rime-yuhao/mk-scheme.nix {
  inherit lib stdenvNoCC fetchurl unzip;
}) {
  schemeName = "qingyun";
  description = "Yuhao Qingyun Chinese input method schema for Rime";
  inherit version customConfig;
  hash = resolvedHash;
  order = resolvedOrder;
  schemas = resolvedSchemas;
  customConfigFile = ./custom-config.nix;
}
