{config, ...}: {
  services.lucky-lillia-bot = {
    enable = true;
    plugins = [
      "@luckylillia-dev/plugin-nt-protocol"
      "@luckylillia-dev/plugin-onebot11"
      "@luckylillia-dev/plugin-ntqq-offline-email"
      "@luckylillia-dev/plugin-ffmpeg"
    ];
    environmentFile = config.sops.secrets.llbot.path;
  };
}
