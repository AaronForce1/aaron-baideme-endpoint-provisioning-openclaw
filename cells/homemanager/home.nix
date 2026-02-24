{
  inputs,
  cell,
}: let
  inherit (inputs) nixpkgs;
  nixTools = cell.packages.nixTools;
in {
  home = {
    config,
    user,
    options,
    ...
  }: let
    homeDirPrefix =
      if nixpkgs.stdenv.hostPlatform.isDarwin
      then "/Users"
      else "/home";
    homeDirectory = "${homeDirPrefix}/${user.username}";
    packages = nixTools user;
    userAgeIdentityPaths =
      if builtins.hasAttr "ageIdentityPaths" user
      then
        map (path: builtins.replaceStrings ["~"] [homeDirectory] path)
        user.ageIdentityPaths
      else [];
    sopsAgeKeyPath =
      if nixpkgs.stdenv.hostPlatform.isDarwin
      then "${homeDirectory}/Library/Application Support/sops/age/keys.txt"
      else "${homeDirectory}/.config/sops/age/keys.txt";
    getPkgOutPath = {
      pkgs,
      name,
      dev ? null,
    }: let
      pkg = builtins.head (builtins.filter (pkg: builtins.match (".*" + name + ".*") pkg.name != null) pkgs);
    in
      if pkg == null
      then ""
      else if dev == null
      then pkg.outPath
      else pkg.dev.outPath;
    openclawEnabled = user.openclaw or false;
    openclawDir = "${homeDirectory}/.openclaw";
  in {
    home = {
      inherit homeDirectory packages;
      username = user.username;
      stateVersion = "25.05"; # See https://nixos.org/manual/nixpkgs/stable for most recent version
      enableNixpkgsReleaseCheck = false;
      sessionVariables =
        {
          PKG_CONFIG_PATH = "${(getPkgOutPath {
            pkgs = packages;
            name = "openssl";
            dev = "dev";
          })}/lib/pkgconfig";
        }
        // nixpkgs.lib.optionalAttrs openclawEnabled {
          OPENCLAW_HOME = openclawDir;
          OPENCLAW_LOG_LEVEL = "info";
          # Set ANTHROPIC_API_KEY (or other LLM provider key) via agenix secret, not here
        };
      shellAliases =
        {update = "home-manager switch";}
        // nixpkgs.lib.optionalAttrs openclawEnabled {
          oclaw = "openclaw";
          oclaw-start = "openclaw start";
          oclaw-stop = "openclaw stop";
          oclaw-logs = "openclaw logs --follow";
          oclaw-config = "openclaw config";
          oclaw-status = "openclaw status";
        };

      file =
        {
          ".config/nixpkgs/config.nix".text = ''
            {
              allowUnfree = true;
              allowUnfreePredicate = (_: true);
              allowUnsupportedSystem = true;
            }
          '';

          ".config/fzf-git.sh".text = builtins.readFile (builtins.fetchurl {
            url = "https://raw.githubusercontent.com/junegunn/fzf-git.sh/master/fzf-git.sh";
            sha256 = "00n22b86lr02pgipadnv7rmqklrcdz3pydc7py8zjffzzdwa24ia";
          });
        }
        # OpenClaw scaffold files — only written when user.openclaw = true
        // nixpkgs.lib.optionalAttrs openclawEnabled {
          ".openclaw/HEARTBEAT.md" = {
            text = ''
              # OpenClaw Heartbeat Checklist

              ## Proactive Checks (run on each heartbeat tick, default every 30 minutes)

              - [ ] Review any pending messages across connected channels
              - [ ] Check system health: disk, CPU, memory
              - [ ] Verify active agent sessions are healthy
              - [ ] Report any anomalies via the primary notification channel

              ## Notes
              - Edit this file to customise proactive tasks
              - The agent reads this file on each heartbeat and acts if needed
            '';
          };

          ".openclaw/AGENTS.md" = {
            text = ''
              # OpenClaw Agent Capabilities

              ## Identity
              - **Name**: ${user.name}
              - **Role**: Autonomous AI bot for endpoint management and operations
              - **Host**: macOS (provisioned via Nix home-manager)

              ## Enabled Skills
              - `browser` — Headless browser automation via Chromium/Playwright
              - `shell`   — Execute terminal commands on the host machine
              - `files`   — Read and write local files
              - `cron`    — Scheduled/heartbeat task execution
              - `nodes`   — Multi-agent coordination

              ## LLM Configuration
              - Provider: Claude (Anthropic) — primary
              - Fallback: Ollama (local) — offline / low-latency tasks

              ## Channels
              Configure channels with:
                openclaw config set channel.<name>.<key> <value>

              Supported: Telegram, Slack, Discord, WhatsApp, iMessage (BlueBubbles)

              ## Security
              - Agent runs as unprivileged user `${user.username}`
              - Credentials stored in `~/.openclaw/credentials/` (agenix-encrypted)
              - No shell commands execute without an LLM instruction or heartbeat trigger
            '';
          };

          ".openclaw/config.yaml.example" = {
            text = ''
              # OpenClaw configuration example
              # Copy to ~/.openclaw/config.yaml and fill in real values,
              # or provision secrets via agenix (see cells/homemanager/home.nix).

              gateway:
                mode: local

              llm:
                provider: anthropic        # openai | ollama | deepseek | gemini
                # model: claude-opus-4-6   # override default model
                # apiKey sourced from $ANTHROPIC_API_KEY environment variable

              channels:
                # telegram:
                #   token: $TELEGRAM_BOT_TOKEN
                # slack:
                #   token: $SLACK_BOT_TOKEN
                # discord:
                #   token: $DISCORD_BOT_TOKEN

              heartbeat:
                intervalMinutes: 30
                checklistFile: ~/.openclaw/HEARTBEAT.md

              browser:
                executable: chromium
                headless: true

              memory:
                backend: sqlite
                path: ~/.openclaw/memory.db
            '';
          };
        };
    };

    programs = cell.programs.default homeDirectory user;

    # ---------------------------------------------------------------------------
    # Key generation activation script
    # Runs at `home-manager switch` time — NOT during nix build (deterministic).
    # Idempotent: skips generation if keys already exist.
    # Gated on user.generateKeys = true so it only applies to users that need it.
    # ---------------------------------------------------------------------------
    home.activation = nixpkgs.lib.optionalAttrs (user.generateKeys or false) {
      generateSshKey = nixpkgs.lib.hm.dag.entryAfter ["writeBoundary"] ''
        SSH_KEY="${homeDirectory}/.ssh/${user.username}_ed25519"
        if [ ! -f "$SSH_KEY" ]; then
          $DRY_RUN_CMD mkdir -p "${homeDirectory}/.ssh"
          $DRY_RUN_CMD chmod 700 "${homeDirectory}/.ssh"
          $DRY_RUN_CMD ${nixpkgs.openssh}/bin/ssh-keygen \
            -t ed25519 \
            -C "${user.email}" \
            -f "$SSH_KEY" \
            -N ""
          echo ""
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          echo "  SSH key generated for ${user.username}"
          echo "  Public key (add to secrets.nix for agenix access):"
          echo ""
          cat "$SSH_KEY.pub"
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        else
          echo "SSH key already exists at $SSH_KEY — skipping generation."
        fi
      '';

      generateGpgKey = nixpkgs.lib.hm.dag.entryAfter ["writeBoundary"] ''
        GNUPGHOME="${homeDirectory}/.gnupg"
        GPG_KEY_EXISTS=$(${nixpkgs.gnupg}/bin/gpg \
          --homedir "$GNUPGHOME" \
          --list-secret-keys \
          --with-colons 2>/dev/null | grep -c "^sec" || true)

        if [ "$GPG_KEY_EXISTS" -eq 0 ]; then
          $DRY_RUN_CMD mkdir -p "$GNUPGHOME"
          $DRY_RUN_CMD chmod 700 "$GNUPGHOME"

          # Write batch parameter file
          GPG_BATCH_FILE=$(mktemp)
          cat > "$GPG_BATCH_FILE" <<GPGEOF
%no-protection
Key-Type: ed25519
Key-Usage: sign
Subkey-Type: cv25519
Subkey-Usage: encrypt
Name-Real: ${user.name}
Name-Email: ${user.email}
Expire-Date: 0
%commit
GPGEOF

          $DRY_RUN_CMD ${nixpkgs.gnupg}/bin/gpg \
            --homedir "$GNUPGHOME" \
            --batch \
            --gen-key "$GPG_BATCH_FILE"

          rm -f "$GPG_BATCH_FILE"

          # Export the fingerprint
          GPG_FPR=$(${nixpkgs.gnupg}/bin/gpg \
            --homedir "$GNUPGHOME" \
            --list-secret-keys \
            --with-colons 2>/dev/null \
            | awk -F: '/^fpr/{print $10; exit}')

          echo ""
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          echo "  GPG key generated for ${user.username}"
          echo "  Fingerprint: $GPG_FPR"
          echo ""
          echo "  Public key (armored):"
          ${nixpkgs.gnupg}/bin/gpg \
            --homedir "$GNUPGHOME" \
            --armor \
            --export "$GPG_FPR"
          echo ""
          echo "  Add the fingerprint to users.nix as gitSigningKey."
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        else
          echo "GPG key already exists for ${user.username} — skipping generation."
        fi
      '';
    };

    age.identityPaths = userAgeIdentityPaths;

    # don't create age and sops secrets if no age key identity paths are provided to avoid errors
    age.secrets =
      if builtins.length config.age.identityPaths > 0
      then {
        ssh-config = {
          file = ./secrets/ssh-config.age;
          path = "${homeDirectory}/.ssh/config";
        };
        nix-config = {
          file = ./secrets/nix.conf.age;
          path = "${homeDirectory}/.config/nix/nix.conf";
        };
        sops-age-key = {
          file = ./secrets/sops-age-key.age;
          path = sopsAgeKeyPath;
        };
      }
      else {};

    sops =
      if builtins.length config.age.identityPaths > 0
      then {
        age.keyFile = config.age.secrets.sops-age-key.path;
        defaultSopsFile = ./secrets/secrets.yaml;
        secrets.mysecret = {
          path = "${homeDirectory}/.config/mysecret";
        };
      }
      else {};

    nixpkgs = {
      config = {
        allowUnfree = true;
        allowUnfreePredicate = _: true;
        allowUnsupportedSystem = true;
      };
    };
  };
}