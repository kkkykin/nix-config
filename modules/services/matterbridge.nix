{
  lib,
  pkgs,
  config,
  secrets,
  ...
}: let
  mbDir = "/var/cache/matterbridge";
  persistDir = "${mbDir}/persist";
  tmpDir = "${mbDir}/media";
in {
  users.users.caddy.extraGroups = ["matterbridge"];

  systemd.tmpfiles.rules = [
    "d ${mbDir} 0750 matterbridge matterbridge -"
    "d ${persistDir} 0550 matterbridge matterbridge -"
    "d ${tmpDir} 2750 matterbridge matterbridge 7d"
  ];

  services.caddy.virtualHosts."*.${secrets.domain}".extraConfig = ''
    @mb-domain host mb.${secrets.domain}

    basic_auth @mb-domain argon2id {
      matterbridge {$MATTERBRIDGE_MEDIA_PASS}
    }

    webdav @mb-domain {
      root ${mbDir}
      prefix /dav
    }
  '';

  sops.templates."matterbridge.toml" = {
    owner = "matterbridge";
    content = ''
      [general]
      MediaDownloadPath = "${tmpDir}"
      MediaUploadPath = "${persistDir}"
      MediaServerDownload = "https://mb.${secrets.domain}"
      MediaDownloadSize=30000000
      RemoteNickFormat = ""

      [telegram.mytelegram]
      Token="${config.sops.placeholder.mb_tg_token}"
      MessageFormat="HTMLNick :"
      QuoteFormat="{MESSAGE} (re @{QUOTENICK}: {QUOTEMESSAGE})"
      QuoteLengthLimit=46 # Truncuate long quotes to prevent spammy bridged messages
      IgnoreMessages="^/"

      [discord.mydiscord]
      Token="${config.sops.placeholder.mb_dc_token}"
      Server="${config.sops.placeholder.mb_dc_server}"
      AllowMention=["everyone", "roles", "users"]
      ShowEmbeds=true
      EmbedFormat="\n# {TITLE} ({URL}) by {AUTHOR} ({AUTHORURL})\n{DESCRIPTION}\n{TIME}\n{FOOTER}"
      QuoteLengthLimit=46
      IgnoreMessages="^/"

      [irc.icu]
      Server="127.0.0.1:6667"
      Nick="mb-bot"
      NickServNick="mb-bot"
      NickServPassword="${config.sops.placeholder.mb_icu_pass}"
      UseSASL=true
      MessageDelay=600
      IgnoreMessages="^/"
      # UseRelayMsg = true
      RemoteNickFormat = "[{NICK}-{USERID}/{PROTOCOL}] "
      ForwardChannelTimeout = 86400
      ReverseMention = true
      BotMentionTarget = "${config.sops.placeholder.mb_icu_master}"
      MediaLinkAccounts = ["${config.sops.placeholder.mb_icu_master}"]
      MediaLinkToken = "${config.sops.placeholder.mb_icu_media_link_token}"
      MediaLinkHostRegex = '${config.sops.placeholder.mb_icu_media_link_host_regex}'
      MediaLinkTimeout = 60

      [qqofficial.qq]
      AppID = "${config.sops.placeholder.mb_qq_app_id}"
      AppSecret = "${config.sops.placeholder.mb_qq_app_secret}"
      Sandbox = false
      UseMarkdown = true
      PreserveThreading = true
      AllowMention = ["users"]
      PassiveReplyLimit = 50
      MediaDownloadSize=0


      [[gateway]]
      name="bridge-test"
      enable=true

      [[gateway.inout]]
      account="irc.icu"
      channel="#bridge-test"

      [[gateway.inout]]
      account="telegram.mytelegram"
      channel="-5321965798"

      [[gateway.inout]]
      account="discord.mydiscord"
      channel="bridge-test"

      [[gateway.inout]]
      account="qqofficial.qq"
      channel="${config.sops.placeholder.mb_qq_channel_test}"

      [[gateway]]
      name="brmk"
      enable=true

      [[gateway.inout]]
      account="irc.icu"
      channel="#brmk"

      [[gateway.inout]]
      account="qqofficial.qq"
      channel="${config.sops.placeholder.mb_qq_channel_brmk}"


      [[gateway]]
      name="catcat"
      enable=true

      [[gateway.inout]]
      account="irc.icu"
      channel="#catcat"

      [[gateway.inout]]
      account="qqofficial.qq"
      channel="${config.sops.placeholder.mb_qq_channel_catcat}"

    '';
  };
  services.matterbridge = {
    enable = true;
    package = pkgs.kkkykin.matterbridge;
    configPath = config.sops.templates."matterbridge.toml".path;
  };

  systemd.services.matterbridge.serviceConfig =
    pkgs.kkkykin.lib.serviceHardening
    // {
      CacheDirectory = "matterbridge";
      CacheDirectoryMode = "0750";
      ReadWritePaths = [tmpDir];
      ReadOnlyPaths = [persistDir];
      # Caddy serves media through the matterbridge group.
      UMask = "0027";
    };
}
