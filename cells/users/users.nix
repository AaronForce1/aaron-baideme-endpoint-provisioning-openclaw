{
  inputs,
  cell,
}: let
  canton = import ../homemanager/packages/canton.nix {inherit inputs cell;};
  daml = import ../homemanager/packages/daml.nix {inherit inputs cell;};
in {
  aaronbaideme = {
    email = "avbaideme@proton.me";
    gitSigningKey = "F8E491D4A73CE5B2";
    name = "Aaron Baideme";
    username = "aaronbaideme";
    github_username = "aaronforce1";
    packages = pkgs:
      with pkgs; [
        argocd
        discord
        iterm2
        monitorcontrol
        nodejs_22
        raycast
        lima
        utm
      ]; # user specific packages
    ageIdentityPaths = ["~/.ssh/id_ed25519_homemanager"];
    zsh = true; # programs
    java = true;
    session_recording = false;
  };
  jadziaaillm = {
    email = "avbaideme+jadziaaillm@proton.me";
    name = "Jadzia AIllm";
    username = "jadziaaillm";
    github_username = "jadziaaillm";
  };
}