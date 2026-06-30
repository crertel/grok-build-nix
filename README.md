# grok-build-nix

Nix flake packaging for the Grok Build CLI.

## Usage

```sh
NIXPKGS_ALLOW_UNFREE=1 nix run --impure github:YOUR_ORG/grok-build-nix
```

For a local checkout:

```sh
NIXPKGS_ALLOW_UNFREE=1 nix run --impure
```

Install through a NixOS or Home Manager flake input by adding
`inputs.grok-build-nix.url` and using `inputs.grok-build-nix.packages.${system}.default`.

## Packaged Version

This flake packages Grok Build `0.2.77`, the stable version reported by
`https://x.ai/cli/stable` on 2026-06-30.

Supported upstream artifacts:

| Nix system | Upstream platform |
| --- | --- |
| `x86_64-linux` | `linux-x86_64` |
| `aarch64-linux` | `linux-aarch64` |
| `x86_64-darwin` | `macos-x86_64` |
| `aarch64-darwin` | `macos-aarch64` |

The package installs both `grok` and `agent`; `agent` is a symlink to the same
upstream binary, matching the upstream installer behavior.

## Installer Analysis

The upstream install script at `https://x.ai/cli/install.sh`:

- resolves the current version from `https://x.ai/cli/${GROK_CHANNEL:-stable}`;
- selects `linux`, `macos`, or `windows` and `x86_64` or `aarch64` from
  `uname`;
- downloads a native binary named `grok-$version-$platform`;
- validates the downloaded Unix binary by running `--version`;
- writes binaries into `~/.grok/downloads` and symlinks or copies `grok` and
  `agent` into `~/.grok/bin`;
- generates shell completions into user configuration directories;
- writes `~/.grok/config.toml`;
- may fetch deployment configuration when `GROK_DEPLOYMENT_KEY` is set; and
- modifies shell startup files so `~/.grok/bin` is on `PATH`.

Those side effects are normal for a curl-pipe installer, but they are not Nix
customs. This flake does not run the installer. It fetches the exact upstream
binary with fixed-output hashes, installs it into the Nix store, and generates
completions during the build. User auth state, deployment config, updates, and
shell startup files remain outside the package.

Because xAI distributes this as prebuilt native code and no source license was
published with the installer, the derivation marks the package as
`unfreeRedistributable`. Depending on your Nixpkgs policy, you may need to allow
unfree packages to build it.

## Updating

1. Check `https://x.ai/cli/stable` for the new version.
2. Download each `grok-$version-$platform` artifact.
3. Replace `version` and the hashes in `flake.nix`.
4. Run:

```sh
NIXPKGS_ALLOW_UNFREE=1 nix flake check --impure
```

Prefer updating this flake over using `grok update`, since the latter is outside
Nix's immutable-store model.
