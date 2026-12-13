{ ... }:
{
  flake.modules.nixos.strata = # Strata local inference server.
#
# Runs the Strata Terminal (official prebuilt release) as a system service so
# Qwen4-35B-A3B "Balanced" is served on boot. The engine and the model files are
# not part of this package: Strata downloads them into the user's data folder
# (~/.local/share/strata) on the first start, and reuses them afterwards.
#
# NixOS note: the engine is a prebuilt CUDA binary that dlopens libcuda.so.1.
# nix-ld does not expose the NVIDIA driver path, so every `strata` invocation
# (and everything it spawns) needs LD_LIBRARY_PATH=/run/opengl-driver/lib. The
# wrapper below sets it, which is why the service works without extra env.
{ config, lib, pkgs, ... }:

let
  cfg = config.services.strata;

  homeDir = if cfg.home == null then "/home/${cfg.user}" else cfg.home;

  # Official Linux Terminal build. It ships its own relocatable CPython runtime
  # (see python/ in the archive), so nothing from nixpkgs is needed at runtime.
  strataTerminal = pkgs.stdenvNoCC.mkDerivation {
    pname = "strata-terminal";
    version = "0.2.29";

    src = pkgs.fetchurl {
      url = "https://github.com/Niko1221/Strata/releases/download/v${cfg.release}/strata-control-0.1.78-linux-x86_64.tar.gz";
      hash = "sha256-WyQKY7ME7xX10C63mX/0o6WKqgFnW0Et50JD2fFp6qg=";
    };

    nativeBuildInputs = [ pkgs.makeWrapper ];

    dontConfigure = true;
    dontBuild = true;
    # The archive has several top-level entries (bin/, python/, strata_cli/, ...),
    # so Nix's unpacker cannot pick a single source root: extract it ourselves.
    dontUnpack = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/strata
      tar -xzf $src -C $out/share/strata
      mkdir -p $out/bin
      # LD_LIBRARY_PATH is needed for libcuda.so.1 (and libnvidia-ml.so.1) on NixOS.
      makeWrapper $out/share/strata/bin/strata $out/bin/strata \
        --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib
      runHook postInstall
    '';

    meta = {
      description = "Strata inference engine terminal (Qwen4 / Flash-Next / Hy4 models)";
      homepage = "https://github.com/Niko1221/Strata";
      license = lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = "strata";
    };
  };
in
{
  options.services.strata = {
    enable = lib.mkEnableOption "the Strata local inference server";

    release = lib.mkOption {
      type = lib.types.str;
      default = "0.2.29";
      description = "Strata release tag to fetch the Terminal from.";
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = strataTerminal;
      description = "Package providing the `strata` command.";
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "botmain";
      description = "User that owns the model files and runs the server.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "users";
      description = "Group the service runs under.";
    };

    home = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Home directory holding Strata's data folder (default: /home/<user>).";
    };

    family = lib.mkOption {
      type = lib.types.str;
      default = "qwen4-35b-a3b";
      description = "Strata model family (`strata launch --family`).";
    };

    pack = lib.mkOption {
      type = lib.types.str;
      default = "balanced";
      description = "Quantization pack to serve: compact, balanced or ultra.";
    };

    context = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1048576;
      description = ''
        Context window in tokens. Qwen4-35B-A3B is native 1M, but Strata warns
        that above 256K it adds experimental rope scaling, which can make
        answers less reliable.
      '';
    };

    kv = lib.mkOption {
      type = lib.types.enum [
        "int8"
        "q4_0"
        "k8v4"
        "fp16"
      ];
      default = "int8";
      description = "Key/value cache format. 1M context maps ~11 GiB of KV at int8.";
    };

    vision = lib.mkOption {
      type = lib.types.enum [
        "off"
        "on"
        "gpu"
        "cpu"
      ];
      default = "off";
      description = "Picture reading. Off saves VRAM/RAM for a 16 GiB card.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port for the OpenAI/Anthropic-compatible API.";
    };

    access = lib.mkOption {
      type = lib.types.enum [
        "local"
        "lan"
        "address"
        "cloudflare"
        "tailscale"
      ];
      default = "local";
      description = ''
        Who may reach the server. "lan" listens on 0.0.0.0 (all interfaces) and
        enables an API key, which Strata generates once and stores in its run
        config; read it with
        `strata launch --show-key --preset <presetName>`.
      '';
    };

    listen = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.168.1.10";
      description = "With access = \"address\": the one address to bind.";
    };

    presetName = lib.mkOption {
      type = lib.types.str;
      default = "Strata Balanced 1M";
      description = ''
        Name the launch settings are saved under. It is also what
        `strata launch --show-key --preset <name>` reads the API key from.
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.nullOr lib.types.bool;
      default = null;
      description = "Open the API port in the firewall (default: on unless access is local).";
    };

    gpu = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "0,1";
      description = "Cards to use (`--gpu`). Null lets Strata pick (card 0).";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra arguments passed to `strata launch`.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    networking.firewall.allowedTCPPorts = lib.mkIf (
      if cfg.openFirewall == null then cfg.access != "local" else cfg.openFirewall
    ) [ cfg.port ];

    assertions = [
      {
        assertion = config.programs.nix-ld.enable;
        message = "services.strata: the prebuilt Strata runtime needs programs.nix-ld.enable = true.";
      }
    ];

    systemd.services.strata = {
      description = "Strata inference server (${cfg.family} ${cfg.pack}, ${toString cfg.context} ctx)";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [
        "network-online.target"
        "nvidia-persistenced.service"
      ];

      # launcher, downloader and health check
      path = with pkgs; [
        coreutils
        curl
      ];

      environment = {
        HOME = homeDir;
        # nix-ld does not carry the NVIDIA driver; the engine dlopens libcuda.
        LD_LIBRARY_PATH = "/run/opengl-driver/lib";
      };

      serviceConfig = {
        # `strata launch --no-tui` prepares/downloads, loads the model and then
        # returns while the engine keeps serving, so this is a oneshot that
        # stays "active" for the lifetime of the service.
        Type = "oneshot";
        RemainAfterExit = true;

        User = cfg.user;
        Group = cfg.group;
        SupplementaryGroups = [ "video" ];
        WorkingDirectory = homeDir;

        # First boot may download ~35 GB (engine + Balanced pack + PLE table).
        TimeoutStartSec = "infinity";
        TimeoutStopSec = 120;

        ExecStart = lib.escapeShellArgs (
          [
            "${cfg.package}/bin/strata"
            "launch"
            "--family"
            cfg.family
            "--model"
            cfg.pack
            "--context"
            (toString cfg.context)
            "--kv"
            cfg.kv
            "--vision"
            cfg.vision
            "--port"
            (toString cfg.port)
            "--access"
            cfg.access
            "--save-preset"
            cfg.presetName
            "--yes"
            "--no-tui"
          ]
          ++ lib.optionals (cfg.gpu != null) [ "--gpu" cfg.gpu ]
          ++ lib.optionals (cfg.listen != null) [ "--listen" cfg.listen ]
          ++ cfg.extraArgs
        );

        ExecStartPost = "${pkgs.curl}/bin/curl -fsS --retry 15 --retry-delay 2 --retry-connrefused http://127.0.0.1:${toString cfg.port}/health";

        ExecStop = "${cfg.package}/bin/strata launch --stop";
      };
    };
  };
}
;
}
