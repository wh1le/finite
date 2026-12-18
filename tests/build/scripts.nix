{ pkgs }:
pkgs.runCommand "finite-script-tests"
  {
    nativeBuildInputs = [
      pkgs.bash
      pkgs.gzip
      pkgs.unzip
    ];
  }
  ''
    bash -n ${../../.github/scripts/nvd-mirror.sh}
    bash -n ${../../.github/scripts/nvd-mirror-test.sh}
    cp ${../../.github/scripts/nvd-mirror.sh} nvd-mirror.sh
    cp ${../../.github/scripts/nvd-mirror-test.sh} nvd-mirror-test.sh
    bash nvd-mirror-test.sh
    touch "$out"
  ''
