{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../modules/home-manager/sops.nix
  ];
  home.stateVersion = "26.05";
  home.username = "sops-user";
  home.homeDirectory = "/home/sops-user";
  home.enableNixpkgsReleaseCheck = false;

  sops.age.generateKey = true;
  sops.age.keyFile = "${config.home.homeDirectory}/.age-key.txt";
  sops.secrets.test_key = { };
  sops.templates."template.toml".content = ''
    password = "${config.sops.placeholder.test_key}";
  '';
  sops.defaultSopsFile = ../pkgs/sops-install-secrets/test-assets/secrets.yaml;

  # An entry that depends on sops-nix can pull it ahead of reloadSystemd in the
  # activation script unless that ordering is explicit.
  home.activation.afterSopsNix = lib.hm.dag.entryAfter [ "sops-nix" ] "";
  assertions = [
    {
      assertion =
        let
          order = map (entry: entry.name) (lib.hm.dag.topoSort config.home.activation).result;
          index = name: lib.lists.findFirstIndex (n: n == name) null order;
        in
        pkgs.stdenv.hostPlatform.isLinux -> index "reloadSystemd" < index "sops-nix";
      message = "sops-nix must be activated after reloadSystemd";
    }
  ];
}
