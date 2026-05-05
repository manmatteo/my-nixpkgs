{ pkgs, pytanque }:
let
  python = pkgs.python313;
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
  version = "0.2.0";

  src = pkgs.fetchFromGitHub {
    owner = "LLM4Rocq";
    repo = "rocq-mcp";
    rev = "b8063888080a6360989efc43397bb112ac900123";
    sha256 = "sha256-nIbjWrNsZls5JZI6F7Vp1y9CmuIDYqmiHj3oX5TDaIs=";
  };

  pyproject = true;

  build-system = with pythonPkgs; [
    setuptools
    wheel
  ];

  propagatedBuildInputs = with pythonPkgs; [
    fastmcp
    pytanque
  ];
}
