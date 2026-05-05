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
    sha256 = "sha256-6VrxjL7vib8NUSzkveaFTGB2k4ysipTJzI6QgFEkKpA=";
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
