{ pkgs, pytanque }:
let
  # On x86_64-darwin, arrow-cpp-23.0.0 is marked broken in this nixpkgs
  # revision, causing Nix to refuse evaluation even though arrow-cpp is
  # never actually built (it's only a transitive test dep of py-key-value-aio
  # via duckdb → pyarrow). Unflag it on this platform so evaluation proceeds.
  pkgs' = if pkgs.stdenv.hostPlatform.isx86_64
    then pkgs.extend (_: prev: {
      arrow-cpp = prev.arrow-cpp.overrideAttrs (old: {
        meta = old.meta // { broken = false; };
      });
    })
    else pkgs;
  python = pkgs'.python313;
  pythonPkgs = python.pkgs.overrideScope (final: prev: {
    # fastmcp pulls lupa; with this nixpkgs pin, lupa references luajit_2_0,
    # which is marked unsupported on aarch64-darwin. Use luajit_2_1 instead.
    lupa = final.callPackage (pkgs.path + "/pkgs/development/python-modules/lupa/default.nix") {
      luajit_2_0 = pkgs.luajit_2_1;
    };
  });
in
pythonPkgs.buildPythonApplication rec {
  pname = "rocq-mcp";
  version = "0.2.2";

  src = pkgs.fetchFromGitHub {
    owner = "LLM4Rocq";
    repo = "rocq-mcp";
    rev = "4d76657d9af0dfc474c7e1eecc8434bf25d22b76";
    sha256 = "sha256-S+uDDNz2Mefif81JgL0R4bu6E0PmoJ8xVYPREubxvpo=";
  };

  pyproject = true;

  build-system = with pythonPkgs; [
    setuptools
    wheel
  ];

  propagatedBuildInputs = with pythonPkgs; [
    fastmcp
    psutil
    pytanque
  ];
}
