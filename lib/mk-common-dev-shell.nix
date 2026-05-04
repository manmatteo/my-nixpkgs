{ pkgs
, extraBuildInputs ? [ ]
, withBasicTools ? true
}:
pkgs.mkShell {
  buildInputs =
    (if withBasicTools then [
      pkgs.tectonic
      pkgs.git
    ] else [ ])
    ++ extraBuildInputs;
}
