# Endpoint Provisioning — OpenClaw AI

Declarative macOS endpoint provisioning built on [Nix Flakes](https://nixos.wiki/wiki/Flakes) and [Home Manager](https://nix-community.github.io/home-manager/). Provisions a fresh Mac (MacBook or Mac Mini) with all tools required to run **[OpenClaw](https://github.com/openclaw/openclaw)** as an autonomous AI bot, operated by the `jadziaaillm` user profile.

---

## Overview

| Layer | Technology |
|---|---|
| Package management | Nix Flakes + nixpkgs 25.05 |
| Home environment | Home Manager 25.05 |
| Secrets | agenix + SOPS (age encryption) |
| Shell | Zsh + Oh-My-Zsh + Starship |
| AI runtime | OpenClaw (Node.js 22+) |
| LLM providers | Anthropic Claude (primary), Ollama (local fallback) |
| Browser skill | Chromium (headless) |

---

## Users

| Username | Role | OpenClaw |
|---|---|---|
| `aaronbaideme` | Human operator / developer | No |
| `jadziaaillm` | Autonomous AI bot | **Yes** |

---

## Prerequisites

### 1. Install Nix

```sh
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

Restart your shell after installation.

### 2. Enable Nix Flakes (if not using Determinate Nix)

```sh
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

### 3. Install Home Manager (standalone)

```sh
nix-channel --add https://github.com/nix-community/home-manager/archive/release-25.05.tar.gz home-manager
nix-channel --update
nix-shell '<home-manager>' -A install
```

---

## Quick Start

### Clone and enter the dev shell

```sh
git clone https://github.com/aaronforce1/aaron-baideme-endpoint-provisioning-openclaw
cd aaron-baideme-endpoint-provisioning-openclaw
# direnv will automatically activate the flake dev shell if you have direnv installed
direnv allow
# or manually:
nix develop
```

### Apply your home configuration

**For the human operator user (`aaronbaideme`):**

```sh
home-manager switch --flake .#aaronbaideme
```

**For the AI bot user (`jadziaaillm`):**

```sh
home-manager switch --flake .#jadziaaillm
```

After activation, run `update` at any time to re-apply the latest configuration:

```sh
update   # alias for: home-manager switch
```

---

## Setting Up OpenClaw

OpenClaw is not yet in nixpkgs, so it is installed as a global npm package. The Nix configuration provisions all **runtime dependencies** (Node.js 22, pnpm, SQLite, Chromium, ffmpeg, Ollama) declaratively.

### Step 1 — Install the OpenClaw runtime

```sh
# Helper shell function provisioned by zsh.nix
openclaw-install

# Or directly:
npm install -g openclaw@latest
```

### Step 2 — Set your LLM API key

OpenClaw needs access to an LLM. Set the key in your shell profile (or provision it via agenix — see [Secrets](#secrets)):

```sh
# Anthropic Claude (recommended)
export ANTHROPIC_API_KEY="sk-ant-..."

# Or OpenAI
export OPENAI_API_KEY="sk-..."

# Or use Ollama for fully local inference (no API key required)
ollama pull llama3
```

### Step 3 — Configure OpenClaw

```sh
# Copy the example config scaffold written by home-manager
cp ~/.openclaw/config.yaml.example ~/.openclaw/config.yaml
# Edit with your channel tokens and LLM settings
$EDITOR ~/.openclaw/config.yaml

# Set local gateway mode
openclaw config set gateway.mode local
```

### Step 4 — Connect a messaging channel

Choose one or more channels. Each requires a bot token from the respective platform.

```sh
# Telegram
openclaw config set channel.telegram.token "$TELEGRAM_BOT_TOKEN"

# Slack
openclaw config set channel.slack.token "$SLACK_BOT_TOKEN"

# Discord
openclaw config set channel.discord.token "$DISCORD_BOT_TOKEN"
```

### Step 5 — Start the agent

```sh
openclaw start
# or using the provisioned alias:
oclaw-start
```

Check health:

```sh
openclaw-doctor   # verifies Node, pnpm, openclaw, ollama, sqlite, chromium
openclaw status   # live agent status
```

---

## OpenClaw Architecture

```
┌──────────────────────────────────────────────────────────────┐
│  Messaging Channel (Telegram / Slack / Discord / iMessage)   │
└────────────────────────┬─────────────────────────────────────┘
                         │
                         ▼
┌──────────────────────────────────────────────────────────────┐
│  OpenClaw Gateway  (Node.js 22 — runs on macOS as jadziaaillm│
│  ~/.openclaw/  │  SQLite memory  │  HEARTBEAT.md scheduler   │
└────────────────────────┬─────────────────────────────────────┘
                         │
              ┌──────────┴──────────┐
              ▼                     ▼
   ┌─────────────────┐    ┌─────────────────────┐
   │  LLM Brain      │    │  Skills / Toolbox   │
   │  Claude Opus 4.6│    │  • browser (Chromium│
   │  (or Ollama)    │    │  • shell            │
   └─────────────────┘    │  • files            │
                          │  • cron / heartbeat │
                          └─────────────────────┘
```

### Heartbeat

The agent polls `~/.openclaw/HEARTBEAT.md` every 30 minutes (configurable). Edit this file to add proactive tasks the bot should perform automatically.

### AGENTS.md

`~/.openclaw/AGENTS.md` is the agent capability manifest, read at startup. It describes the bot's identity, enabled skills, and channel configuration.

Both files are scaffold-written by Home Manager when `openclaw = true` in the user profile.

---

## Key Generation (AI Bot User)

SSH and GPG keys for `jadziaaillm` are generated **automatically at activation time** — not during the Nix build (which is deterministic and cannot produce random secrets).

This is implemented via a `home.activation` script that runs on every `home-manager switch`, but is fully **idempotent** — keys are only generated if they do not already exist.

### What gets generated

| Key | Path | Algorithm | Purpose |
|---|---|---|---|
| SSH | `~/.ssh/jadziaaillm_ed25519` | Ed25519 | agenix identity, git auth |
| GPG | `~/.gnupg/` | Ed25519 (sign) + Cv25519 (encrypt) | Git commit signing |

### First activation

```sh
# Apply the AI bot configuration — keys are generated automatically
home-manager switch --flake .#jadziaaillm
```

The activation script prints both public keys to stdout:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  SSH key generated for jadziaaillm
  Public key (add to secrets.nix for agenix access):

  ssh-ed25519 AAAAC3Nza... jadziaaillm@...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  GPG key generated for jadziaaillm
  Fingerprint: ABCD1234...
  Add the fingerprint to users.nix as gitSigningKey.
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

### After first activation — wire the keys in

**1. Add the SSH public key to `secrets.nix`:**

```nix
# secrets.nix
jadziaaillm = "ssh-ed25519 AAAAC3Nza... jadziaaillm@...";  # paste from output
```

**2. Add the GPG fingerprint to `users.nix`:**

```nix
# cells/users/users.nix — jadziaaillm block
gitSigningKey = "ABCD1234...";  # paste from output
```

**3. Re-encrypt any secrets the AI user needs access to:**

```sh
# Example: grant jadziaaillm access to the shared API keys secret
agenix -e cells/homemanager/secrets/openclaw-api-keys.age -i ~/.ssh/id_ed25519_homemanager
```

**4. Re-apply to pick up the new `gitSigningKey`:**

```sh
home-manager switch --flake .#jadziaaillm
```

### Subsequent activations

Keys already exist → the activation script skips generation silently. This is safe to run repeatedly.

---

## Secrets Management

Secrets are encrypted with [agenix](https://github.com/ryantm/agenix) using your SSH key. The following secrets are supported:

| Secret file | Purpose |
|---|---|
| `cells/homemanager/secrets/ssh-config.age` | Decrypted to `~/.ssh/config` |
| `cells/homemanager/secrets/nix.conf.age` | Decrypted to `~/.config/nix/nix.conf` |
| `cells/homemanager/secrets/sops-age-key.age` | SOPS age key |

### Adding a new secret (e.g., LLM API key)

```sh
# Edit the agenix secrets manifest
$EDITOR secrets.nix

# Encrypt a new secret
echo "sk-ant-my-key" | agenix -e cells/homemanager/secrets/anthropic-api-key.age

# Reference it in home.nix under age.secrets
```

---

## Repository Structure

```
.
├── flake.nix                         # Flake entrypoint
├── secrets.nix                       # agenix public-key manifest
├── treefmt.toml                      # Code formatter config
└── cells/
    ├── _automation/
    │   ├── configs.nix               # treefmt / lefthook / SOPS configs
    │   └── devshells.nix             # Dev shell with fmt + lefthook
    ├── homemanager/
    │   ├── configurations.nix        # Builds homeConfigurations per user
    │   ├── home.nix                  # Core home environment + OpenClaw files
    │   ├── packages.nix              # Global package list (incl. OpenClaw deps)
    │   ├── programs.nix              # Program config loader
    │   ├── packages/
    │   │   ├── canton.nix            # Digital Asset Canton
    │   │   ├── daml.nix              # DAML SDK
    │   │   └── k3d.nix               # k3d override
    │   ├── programs/
    │   │   ├── java.nix
    │   │   ├── openclaw.nix          # OpenClaw program-level config (extensible)
    │   │   ├── starship.nix
    │   │   ├── vscode.nix
    │   │   └── zsh.nix               # Shell with openclaw helpers
    │   └── secrets/                  # Age-encrypted secret files
    └── users/
        └── users.nix                 # User profiles (aaronbaideme, jadziaaillm)
```

---

## Key Shell Aliases (OpenClaw users)

| Alias | Command |
|---|---|
| `oclaw` | `openclaw` |
| `oclaw-start` | `openclaw start` |
| `oclaw-stop` | `openclaw stop` |
| `oclaw-logs` | `openclaw logs --follow` |
| `oclaw-config` | `openclaw config` |
| `oclaw-status` | `openclaw status` |
| `openclaw-install` | Install/upgrade openclaw via npm |
| `openclaw-doctor` | Verify all runtime dependencies |

---

## Development

### Format code

```sh
fmt       # alejandra formatter on all .nix files
fmt-ci    # same, exits non-zero if changes needed (for CI)
```

### Pre-commit hooks

Lefthook runs formatting checks on staged `.nix` files automatically.

### Updating flake inputs

```sh
nix flake update
```

---

## Security Considerations

- The AI bot (`jadziaaillm`) runs as an **unprivileged macOS user** — never root
- API keys and channel tokens are stored in `~/.openclaw/credentials/` and should be encrypted at rest via agenix secrets
- OpenClaw is susceptible to **prompt injection** via message content — review channel access carefully and restrict to trusted senders
- Chromium headless browser skill is sandboxed; disable if not needed via `config.yaml`
- Network egress should be firewall-restricted to LLM provider APIs and messaging platform endpoints

---

## References

- [OpenClaw GitHub](https://github.com/openclaw/openclaw)
- [OpenClaw npm package](https://www.npmjs.com/package/openclaw)
- [Home Manager Manual](https://nix-community.github.io/home-manager/)
- [Nix Flakes](https://nixos.wiki/wiki/Flakes)
- [agenix](https://github.com/ryantm/agenix)
- [Ollama](https://ollama.com) — local LLM runtime
