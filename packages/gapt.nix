{ pkgs
, jdk ? pkgs.jdk
  # The upstream tarball ships 1.0G of scaladoc against 65M for the jar itself,
  # so the API docs are opt-in.
, withApiDocs ? false
}:
let
  inherit (pkgs) lib;
in
pkgs.stdenv.mkDerivation (finalAttrs: {
  pname = "gapt";
  version = "2.19.0";

  # gapt builds with sbt, which wants network access for its Coursier cache.
  # Upstream's own release process (`releaseDist` in build.sbt) publishes the
  # assembled fat jar plus launchers, so use that rather than vendoring the
  # whole Scala dependency set.
  src = pkgs.fetchurl {
    url = "https://www.logic.at/gapt/downloads/gapt-${finalAttrs.version}.tar.gz";
    hash = "sha256-SMuje94W0VcbK1eZtI+sv4P6QS6TA21WAoK+V8cpmyA=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/gapt $out/share/doc/gapt

    install -Dm644 gapt-${finalAttrs.version}.jar $out/share/gapt/gapt.jar
    cp -r examples $out/share/gapt/
    install -Dm644 README user_manual.pdf COPYING -t $out/share/doc/gapt
    ${lib.optionalString withApiDocs "cp -r apidocs $out/share/doc/gapt/"}

    # Upstream's include.sh derives everything from $0's directory; we inline
    # the store paths instead so the launchers work from anywhere on PATH.
    # The leading "." on the classpath is deliberate: gapt loads .scala files
    # from the working directory.
    mkLauncher() {
      local name="$1" mainClass="$2"
      echo '#!/usr/bin/env bash' > "$out/bin/$name"
      cat >> "$out/bin/$name" <<'LAUNCHER'
      exec ${jdk}/bin/java \
        -Xmx"''${GAPT_HEAP:-2g}" \
        -Xss"''${GAPT_STACK:-20m}" \
        -cp ".:${placeholder "out"}/share/gapt/gapt.jar" \
    LAUNCHER
      echo "  $mainClass \"\$@\"" >> "$out/bin/$name"
      chmod +x "$out/bin/$name"
    }

    mkLauncher escargot gapt.provers.escargot.Escargot
    mkLauncher viper    gapt.provers.viper.Viper
    mkLauncher slakje   gapt.provers.slakje.Slakje

    # The CLI additionally honours upstream's -m flag for heap size.
    cat > $out/bin/gapt <<'LAUNCHER'
    #!/usr/bin/env bash
    heap_size="''${GAPT_HEAP:-2g}"

    while getopts "hm:" FLAG; do
      case $FLAG in
        m) heap_size="$OPTARG" ;;
        *)
          echo "GAPT Command Line Interface"
          echo ""
          echo "usage: gapt [-h] [-m MEM]"
          echo ""
          echo "   -h : Prints usage information."
          echo "   -m : give MEM amount of memory to the java virtual machine (default: 2g)"
          exit 1
          ;;
      esac
    done
    shift $((OPTIND - 1))

    exec ${jdk}/bin/java \
      -Xmx"$heap_size" \
      -Xss"''${GAPT_STACK:-20m}" \
      -cp ".:${placeholder "out"}/share/gapt/gapt.jar" \
      gapt.cli.CLIMain "$@"
    LAUNCHER
    chmod +x $out/bin/gapt

    runHook postInstall
  '';

  meta = {
    description = "General Architecture for Proof Theory";
    longDescription = ''
      GAPT is a proof theory framework containing data structures, algorithms,
      parsers and other components common in proof theory and automated
      deduction. In contrast to automated and interactive theorem provers,
      whose focus is the construction of proofs, GAPT concentrates on the
      transformation and further processing of proofs.

      Besides the `gapt` command line interface, this package provides the
      bundled provers `escargot`, `viper` and `slakje`.
    '';
    homepage = "https://logic.at/gapt/";
    downloadPage = "https://github.com/gapt/gapt";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    platforms = lib.platforms.unix;
    mainProgram = "gapt";
  };
})
