{ pkgs, pytanque }:
let
  python = pkgs.python312;
in
python.pkgs.buildPythonApplication rec {
  pname = "rocq-mcp";
  version = "0.1.0";

  src = pkgs.fetchFromGitHub {
    owner = "LLM4Rocq";
    repo = "rocq-mcp";
    rev = "00684cb";
    sha256 = "sha256-EO7M6x/rboC41aYcyQbcJymqlYbIxir2P9Ib1CIO3kE=";
  };

  pyproject = true;

  build-system = with python.pkgs; [
    setuptools
    wheel
  ];

  propagatedBuildInputs = with python.pkgs; [
    mcp
    pytanque
  ];
}
