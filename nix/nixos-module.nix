flake:
{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  cfg = config.services.dechat-rs;
in
{
  options.services.dechat-rs = {
    enable = lib.mkEnableOption "keyboard de-chattering";
    package = lib.mkOption {
      type = lib.types.package;
      default = flake.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "dechat-rs.packages.<system>.default";
      description = "The dechat-rs package to run.";
    };
    deviceName = lib.mkOption {
      type = lib.types.nonEmptyStr;
      example = "Framework Laptop 16 Keyboard Module - ANSI Keyboard";
      description = "Input device name as shown by dechat-rs list -n. Use the full name to avoid matching sibling interfaces.";
    };
    physicalPath = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      description = "Optional physical path filter for keyboards with identical names.";
    };
    timeouts = lib.mkOption {
      type = lib.types.nonEmptyListOf (lib.types.strMatching "[0-9]+:[0-9]+:[0-9]+");
      example = [ "0:240:50" ];
      description = "Inclusive key ranges with debounce times, each in start:end:milliseconds format.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.kernelModules = [ "uinput" ];
    environment.systemPackages = [ cfg.package ];
    systemd.services.dechat = {
      description = "Keyboard de-chattering";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStart = utils.escapeSystemdExecArgs (
          [ (lib.getExe' cfg.package "dechat-rs") "de-chatter" "--name" cfg.deviceName ]
          ++ lib.optionals (cfg.physicalPath != null) [ "--physical-path" cfg.physicalPath ]
          ++ lib.concatMap (range: [ "--timeouts" range ]) cfg.timeouts
        );
        Restart = "always";
        RestartSec = 10;
      };
    };
  };
}
