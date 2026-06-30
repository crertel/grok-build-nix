{
  description = "Nix flake for the Grok Build CLI";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      version = "0.2.77";

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs systems;

      artifacts = {
        x86_64-linux = {
          platform = "linux-x86_64";
          hash = "sha256-mmczoW7vRpLYMLFGyd7IBCzcEkqXvIzAEWly92d+RnA=";
        };
        aarch64-linux = {
          platform = "linux-aarch64";
          hash = "sha256-SRPCW4Zc4n9cv2UgSkg8ErHnRF4xKOjL28qycq4yhDc=";
        };
        x86_64-darwin = {
          platform = "macos-x86_64";
          hash = "sha256-Jib5AzB2cfOwFE1UT0XPLUmZ/08cUCHPIgWPkIHoY0k=";
        };
        aarch64-darwin = {
          platform = "macos-aarch64";
          hash = "sha256-quSSDDlSyX4ScZAjZCfd29dnjYXQmlOoHP1wgHLkH9k=";
        };
      };
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          artifact = artifacts.${system};
        in
        {
          grok-build = pkgs.stdenvNoCC.mkDerivation {
            pname = "grok-build";
            inherit version;

            src = pkgs.fetchurl {
              url = "https://x.ai/cli/grok-${version}-${artifact.platform}";
              inherit (artifact) hash;
            };

            dontUnpack = true;

            nativeBuildInputs = [ pkgs.installShellFiles ];

            installPhase = ''
              runHook preInstall

              install -Dm755 "$src" "$out/bin/grok"
              ln -s grok "$out/bin/agent"

              installShellCompletion --cmd grok \
                --bash <("$out/bin/grok" completions bash) \
                --fish <("$out/bin/grok" completions fish) \
                --zsh <("$out/bin/grok" completions zsh)

              runHook postInstall
            '';

            doInstallCheck = pkgs.stdenvNoCC.hostPlatform.isLinux;
            installCheckPhase = ''
              runHook preInstallCheck
              "$out/bin/grok" --version | grep -F "grok ${version}"
              test "$(readlink "$out/bin/agent")" = grok
              runHook postInstallCheck
            '';

            meta = {
              description = "Grok Build command-line coding agent";
              homepage = "https://docs.x.ai/build/overview";
              sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
              license = lib.licenses.unfreeRedistributable;
              mainProgram = "grok";
              platforms = builtins.attrNames artifacts;
              maintainers = [ ];
            };
          };

          default = self.packages.${system}.grok-build;
        }
      );

      apps = forAllSystems (system: {
        grok-build = {
          type = "app";
          program = "${self.packages.${system}.grok-build}/bin/grok";
          meta = {
            description = "Run the Grok Build CLI";
          };
        };
        default = self.apps.${system}.grok-build;
      });

      devShells = forAllSystems (system: {
        default =
          let
            pkgs = nixpkgs.legacyPackages.${system};
          in
          pkgs.mkShell {
            packages = [ self.packages.${system}.grok-build ];
          };
      });

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
