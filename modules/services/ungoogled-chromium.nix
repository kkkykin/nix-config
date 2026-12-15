{
  config,
  pkgs,
  lib,
  utils,
  ...
}: let
  ungoogledChromiumUser = "ungoogled-chromium";
  stateDir = "/var/lib/ungoogled-chromium";
  xvfbCommand = lib.concatStringsSep " " [
    "${pkgs.xvfb}/bin/Xvfb"
    "-screen 0 8192x4096x24"
    "+extension GLX +extension RANDR +extension RENDER"
    "+extension Composite -extension DOUBLE-BUFFER"
    "-nolisten tcp -noreset -auth $XAUTHORITY"
  ];
in {
  users.groups.${ungoogledChromiumUser} = {};

  users.users.${ungoogledChromiumUser} = {
    isSystemUser = true;
    group = ungoogledChromiumUser;
    home = stateDir;
    createHome = true;
  };

  environment.systemPackages = with pkgs; [
    xpra
    ungoogled-chromium
  ];

  systemd.services.ungoogled-chromium = {
    description = "Ungoogled Chromium inside Xpra";

    wantedBy = ["multi-user.target"];
    after = [
      "network.target"
    ];

    environment.XDG_RUNTIME_DIR = "/run/ungoogled-chromium";

    serviceConfig =
      pkgs.kkkykin.lib.serviceHardening
      // {
        Type = "simple";

        User = ungoogledChromiumUser;
        Group = ungoogledChromiumUser;
        SupplementaryGroups = [
          "render"
          "video"
        ];
        # Chromium's own sandbox uses namespaces; Xpra/Chromium use the GPU.
        RestrictNamespaces = false;
        PrivateDevices = false;
        DevicePolicy = "closed";
        DeviceAllow = ["char-drm rw"];

        EnvironmentFile =
          config.sops.secrets."ungoogled-chromium".path;

        WorkingDirectory = stateDir;

        Restart = "always";
        RestartSec = 5;

        StateDirectory = "ungoogled-chromium";
        RuntimeDirectory = "ungoogled-chromium";
        RuntimeDirectoryMode = "0700";

        # Xpra's default /etc/profile sourcing resets PATH on NixOS.
        ExecStart = ''
          ${pkgs.xpra}/bin/xpra start :100 \
            --daemon=no \
            --source= \
            --xvfb=${utils.escapeSystemdExecArg xvfbCommand} \
            --html=on \
            --bind-tcp=127.0.0.1:14500 \
            --mdns=no \
            --pulseaudio=no \
            --notifications=no \
            --exit-with-children=yes \
            --start-child="${pkgs.ungoogled-chromium}/bin/chromium \
              --user-data-dir=${stateDir}/profile-0 \
              --no-first-run \
              --remote-debugging-address=127.0.0.1 \
              --remote-debugging-port=9222 \
              --ignore-gpu-blocklist \
              --no-default-browser-check"
        '';

        NoNewPrivileges = true;

        ProtectSystem = "strict";

        ReadWritePaths = [
          stateDir
        ];

        PrivateTmp = true;
      };
  };
}
