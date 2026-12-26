{ lib, ... }:
let
  schemeNames = import ../../pkgs/rime-yuhao/scheme-names.nix;
in
{
  options.programs.yuhao-rime = {
    enable = lib.mkEnableOption "Yuhao Rime input method integration";

    schemes = lib.mkOption {
      type = lib.types.nonEmptyListOf (lib.types.enum schemeNames);
      default = [ "guanghua" ];
      description = ''
        Yuhao Rime schemes to install. Available values:
        `guanghua`, `lingming`, `qingyun`, `riyue`, `xingchen`.
      '';
    };

    packages = lib.mkOption {
      type = lib.types.attrsOf lib.types.package;
      default = { };
      example = lib.literalExpression ''
        {
          guanghua = pkgs.rime-yuhao-guanghua_3_13_0;
        }
      '';
      description = ''
        Per-scheme Rime data package overrides, keyed by scheme name. Keys
        must be known scheme names; overrides for unselected schemes are
        ignored. Values must be `rime-yuhao-*` packages whose
        `passthru.yuhaoRime.name` matches the key. When omitted, the default
        package from the flake is used.
      '';
    };

    fcitx5 = {
      theme = {
        enable = lib.mkEnableOption ''
          the fcitx5 Mellow theme. When enabled, sets the fcitx5 theme to
          `fcitx5.theme.name`; if the name is a Mellow theme, also installs the
          default 1x Mellow theme resources. When disabled, the Theme setting
          is left untouched (for example, Plasma or the system default remains
          in use)
        '';

        name = lib.mkOption {
          type = lib.types.str;
          default = "plasma";
          example = "mellow-graphite-dark";
          description = ''
            fcitx5 theme directory name to use. Either `plasma`, or one of the
            directories provided by the default 1x `fcitx5-mellow-themes`
            package.
          '';
        };
      };

      font = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "Sans 14";
        description = ''
          fcitx5 classicui candidate panel font (`Font`). When null, the value
          is left untouched.
        '';
      };

      useDarkTheme = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = ''
          fcitx5 classicui `UseDarkTheme`. When null, the value is left
          untouched.
        '';
      };

      perScreenDpi = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = ''
          fcitx5 classicui `PerScreenDPI`. When null, the value is left
          untouched.
        '';
      };

      wheelForPaging = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = ''
          fcitx5 classicui `WheelForPaging`. When null, the value is left
          untouched.
        '';
      };

      verticalCandidateList = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = ''
          fcitx5 classicui `Vertical Candidate List`. When null, the value is
          left untouched.
        '';
      };
    };

    settings = {
      candidateCount = lib.mkOption {
        type = lib.types.nullOr lib.types.ints.positive;
        default = null;
        example = 9;
        description = ''
          Rime `menu/page_size` value applied to the selected schemas.
          When null, Rime's schema defaults are used. If `custom` also sets
          `menu/page_size` for a schema, `custom` takes precedence.
        '';
      };
    };

    custom = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.either (lib.types.attrsOf lib.types.anything) lib.types.str
      );
      default = { };
      example = lib.literalExpression ''
        {
          yulight_sc = {
            "menu/page_size" = 7;
            "switches/@0/reset" = 2;
          };
        }
      '';
      description = ''
        Per-schema Rime custom patches, keyed by schema_id. Values can be an
        attribute set (rendered as `patch:` YAML) or a complete custom YAML
        string. Schema ids must belong to the selected `schemes`. A string value
        replaces the generated candidateCount patch for that schema.
      '';
    };
  };
}
