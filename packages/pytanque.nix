{ pkgs }:
let
  python = pkgs.python313;
in
python.pkgs.buildPythonPackage rec {
  pname = "pytanque";
  version = "0.2.2";

  src = pkgs.fetchFromGitHub {
    owner = "LLM4Rocq";
    repo = "pytanque";
    rev = "4092b12";
    sha256 = "sha256-1Hae21BuMdE6MjRdiBO7fcsuS4HzahOdLLhynAUox3I=";
  };

  pyproject = true;

  build-system = with python.pkgs; [
    setuptools
    wheel
    typing-extensions
    requests
  ];

  propagatedBuildInputs = with python.pkgs; [
    requests
  ];
}
