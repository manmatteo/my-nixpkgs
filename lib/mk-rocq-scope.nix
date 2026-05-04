{ nixpkgs
, opam-nix
, opam-repository
, system
, query ? {
    coq-lsp = "*";
    elpi = "*";
  }
, extraRepos ? [ ]
, rocqOpamRev ? "2848a7701bf24771a8d8491cdf8cdebcc624f4eb"
, rocqOpamSha256 ? "PcbKXEZkYHiJrmZQB67wtMYmkRHv7AtIR8Q7jsgA7AI="
}:
let
  pkgs = nixpkgs.legacyPackages.${system};
  opam-rocq = pkgs.fetchFromGitHub {
    owner = "rocq-prover";
    repo = "opam";
    rev = rocqOpamRev;
    sha256 = rocqOpamSha256;
    fetchSubmodules = true;
  };
  inherit (opam-nix.lib.${system}) queryToScope;
in
queryToScope {
  repos = [
    "${opam-repository}"
    "${opam-rocq}/released"
  ] ++ extraRepos;
} query
