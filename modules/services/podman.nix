{
  username,
  pkgs,
  secrets,
  ...
}: let
  mirrorHost = "hub.${secrets.domain}";
in {
  virtualisation = {
    containers = {
      enable = true;
      registries.settings = {
        unqualified-search-registries = [
          "docker.io"
          "ghcr.io"
        ];
        registry = [
          {
            prefix = "docker.io";
            location = "docker.io";
            mirror = [
              {location = mirrorHost;}
            ];
          }
          {
            prefix = "ghcr.io";
            location = "ghcr.io";
            mirror = [
              {location = "${mirrorHost}/ghcr.io";}
            ];
          }
        ];
      };
    };
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
  };

  environment = {
    shellAliases = {
      docker-compose = "podman-compose";
    };
    systemPackages = [
      pkgs.podman-compose
    ];
  };

  users.users."${username}" = {
    extraGroups = [
      "podman"
    ];
  };
}
