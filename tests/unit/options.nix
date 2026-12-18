{ lib }:
let
  options =
    (lib.evalModules {
      modules = [ ../../modules/options.nix ];
    }).options.services.finite;
  accepts = option: values: map option.type.check values;
in
{
  testDataDirectory = {
    expr = accepts options.piHole.dataDir [
      "/var/lib/pi-hole"
      "/finite_data/v1.0"
      "relative"
      "/"
      "/var/../etc"
      "/var/./data"
      "/var/lib/data;touch"
      "/var/lib/data space"
      "/var/lib/data/"
    ];
    expected = [
      true
      true
      false
      false
      false
      false
      false
      false
      false
    ];
  };
  testDnsPort = {
    expr = accepts options.piHole.dnsPort [
      0
      1
      53
      65535
      65536
    ];
    expected = [
      false
      true
      true
      true
      false
    ];
  };
  testHttpPort = {
    expr = accepts options.piHole.httpPort [
      0
      80
      443
      8080
      65536
    ];
    expected = [
      false
      true
      false
      true
      false
    ];
  };
  testCpuLimit = {
    expr = accepts options.piHole.cpuLimit [
      (-1)
      0
      0.5
      2
    ];
    expected = [
      false
      false
      true
      true
    ];
  };
  testPrivacyLevel = {
    expr = accepts options.piHole.privacyLevel [
      (-1)
      0
      3
      4
    ];
    expected = [
      false
      true
      true
      false
    ];
  };
  testUpstreams = {
    expr = accepts options.unbound.forwardAddresses [
      [ ]
      [ "192.0.2.1@853#dns.example" ]
    ];
    expected = [
      false
      true
    ];
  };
}
