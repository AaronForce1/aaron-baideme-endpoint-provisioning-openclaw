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

    # OpenClaw AI bot runtime — enables scaffold files, env vars, and aliases
    openclaw = true;

    # Generate SSH ed25519 + GPG keys on first `home-manager switch`
    # Keys are written idempotently; public key is printed to stdout for
    # manual addition to secrets.nix after first activation.
    generateKeys = true;

    # Shell
    zsh = true;

    # User-specific packages for the AI bot runtime
    packages = pkgs:
      with pkgs; [
        nodejs_22 # OpenClaw requires Node.js 22+
        nodePackages.pnpm # pnpm for openclaw plugin management
        sqlite # OpenClaw memory backend
        ollama # Local LLM (offline / fallback inference)
        ffmpeg # Media pipeline (voice/audio skills)
        chromium # Headless browser skill
        tmux # Session management for long-running bot processes
        jq # JSON processing for API responses
        curl # HTTP requests for webhooks
        wget # File downloads
      ];

    ageIdentityPaths = ["~/.ssh/id_ed25519_homemanager"];
    session_recording = false;
  };
}