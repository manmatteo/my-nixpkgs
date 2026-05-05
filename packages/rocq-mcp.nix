{ pkgs, pytanque }:
let
  python = pkgs.python313;
in
python.pkgs.buildPythonApplication rec {
  pname = "rocq-mcp";
  version = "0.2.0";

  src = pkgs.fetchFromGitHub {
    owner = "LLM4Rocq";
    repo = "rocq-mcp";
    rev = "b8063888080a6360989efc43397bb112ac900123";
    sha256 = "sha256-nIbjWrNsZls5JZI6F7Vp1y9CmuIDYqmiHj3oX5TDaIs=";
  };

  pyproject = true;

  build-system = with python.pkgs; [
    setuptools
    wheel
  ];

  propagatedBuildInputs = with python.pkgs; [
    fastmcp
    pytanque
  ];
}
