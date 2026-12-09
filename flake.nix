{
  description = "Shared Nix packages for personal projects";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs, ... }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = f:
        nixpkgs.lib.genAttrs systems (system: f system);
    in
    {
      lib = {
        mkRocqScope = import ./lib/mk-rocq-scope.nix;
        mkCommonDevShell = import ./lib/mk-common-dev-shell.nix;
      };

      packages = forAllSystems
        (system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            pytanque = import ./packages/pytanque.nix { inherit pkgs; };
            rocq-mcp = import ./packages/rocq-mcp.nix {
              inherit pkgs pytanque;
            };
            gapt = import ./packages/gapt.nix { inherit pkgs; };
            local-llm = import ./packages/local-llm { inherit pkgs; };
          in
          {
            inherit pytanque rocq-mcp gapt;
            inherit (local-llm) serve-llm claude-local;
            local-llm-direnv-lib = local-llm.direnv-lib;
          });

      # home-manager: `programs.local-llm.enable = true;`
      homeManagerModules.local-llm = ./modules/local-llm.nix;

      overlays.default = final: prev:
        let
          pytanque = import ./packages/pytanque.nix { pkgs = prev; };
          rocq-mcp = import ./packages/rocq-mcp.nix {
            pkgs = prev;
            inherit pytanque;
          };
          gapt = import ./packages/gapt.nix { pkgs = prev; };
          local-llm = import ./packages/local-llm { pkgs = prev; };
        in
        {
          inherit pytanque rocq-mcp gapt;
          inherit (local-llm) serve-llm claude-local;
          local-llm-direnv-lib = local-llm.direnv-lib;
        };
    };
}
