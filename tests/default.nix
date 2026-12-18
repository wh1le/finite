{
  nixpkgs,
  pkgs,
  finite,
}:
let
  failures = pkgs.lib.debug.runTests (import ./unit/options.nix { inherit (pkgs) lib; });
in
{
  unit =
    assert pkgs.lib.assertMsg (failures == [ ]) "Finite unit failures: ${builtins.toJSON failures}";
    pkgs.runCommand "finite-unit-tests" { } "touch $out";

  eval = import ./eval/services.nix { inherit nixpkgs pkgs finite; };

  build = import ./build/scripts.nix { inherit pkgs; };

  dns = pkgs.testers.runNixOSTest (import ./integration/dns.nix { inherit finite; });
}
