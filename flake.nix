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
          in
          {
            inherit pytanque rocq-mcp;
          });

      overlays.default = final: prev:
        let
          pytanque = import ./packages/pytanque.nix { pkgs = prev; };
          rocq-mcp = import ./packages/rocq-mcp.nix {
            pkgs = prev;
            inherit pytanque;
          };
        in
        {
          inherit pytanque rocq-mcp;
        };
    };
}
