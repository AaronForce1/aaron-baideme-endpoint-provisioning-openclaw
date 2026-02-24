{
  inputs,
  cell,
}: let
  inherit (inputs) nixpkgs;
in {
  nixTools = user: let
    userPackages =
      if builtins.hasAttr "packages" user
      then user.packages nixpkgs
      else [];
    # k3d = import ./packages/k3d.nix {inherit inputs cell;};
    # open-interpreter = import ./packages/open-interpreter.nix {inherit inputs cell;};
  in
    with nixpkgs;
      [
        ansible
        awscli2
        bat
        buf
        cachix
        delve
        direnv
        dive
        envsubst
        fd
        fastfetch
        gh
        git-open
        gnupg
        go
        go-tools
        (google-cloud-sdk.withExtraComponents [google-cloud-sdk.components.gke-gcloud-auth-plugin])
        gopls
        grpcurl
        helmfile
        htop
        inetutils
        istioctl
        jq
        jsonnet
        just
        k3d
        kind
        krew
        kubectl
        kubectx
        (wrapHelm kubernetes-helm {plugins = [kubernetes-helmPlugins.helm-secrets kubernetes-helmPlugins.helm-diff];})
        kustomize
        lorri
        mitmproxy
        nixfmt-classic
        openssl
        pkg-config
        poetry
        protobuf_28
        pv
        (python313.withPackages (ps:
          with ps; [
            pip
          ]))
        rustup
        shellcheck
        smartmontools
        sops
        starship
        terraform
        tflint
        tmux
        tree
        uv
        yarn
        yq-go
        zsh-autosuggestions
        zsh-syntax-highlighting

        # OpenClaw AI Agent runtime dependencies
        nodejs_22 # OpenClaw requires Node.js 22+
        nodePackages.pnpm # Primary package manager for OpenClaw
        sqlite # OpenClaw memory/storage backend
        ollama # Local LLM support (optional, for offline inference)
        ffmpeg # Media pipeline for voice/audio capabilities
        chromium # Browser automation / headless browser skill
        wget
        curl

        # from inputs
        inputs.agenix.packages.agenix
        inputs.std.std.cli.std
      ]
      ++ userPackages;
}