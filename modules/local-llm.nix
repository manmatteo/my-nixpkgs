# home-manager module: installs serve-llm and claude-local, and the direnv function
# `use_local_llm` (direnv loads ~/.config/direnv/lib/*.sh by itself). See
# ../packages/local-llm/default.nix. Built from the host's own pkgs, so llama.cpp is the
# one from the system nixpkgs and not a second copy.
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.local-llm;
  llm = import ../packages/local-llm { inherit pkgs; };
in
{
  options.programs.local-llm.enable =
    lib.mkEnableOption "the local llama.cpp server for Claude Code (serve-llm, claude-local, `use local_llm` for direnv)";

  config = lib.mkIf cfg.enable {
    home.packages = [ llm.serve-llm llm.claude-local ];
    xdg.configFile."direnv/lib/local-llm.sh".source = llm.direnv-lib;
  };
}
