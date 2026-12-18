{
  config,
  lib,
  modulesPath,
  pkgs,
  settings,
  ...
}:
let
  inherit (config.services.finite.raspberryPi) username;
  sshPublicKey =
    if settings.SSH_PUBLIC_KEY != "" then
      settings.SSH_PUBLIC_KEY
    else
      builtins.getEnv "FINITE_SSH_PUBLIC_KEY";
in
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
  ];

  sdImage = {
    compressImage = false;
  };

  system = {
    stateVersion = settings.STATE_VERSION;
  };

  services = {
    finite = {
      enable = true;
      openFirewall = true;
      raspberryPi.username = lib.mkDefault settings.USERNAME;
      piHole = {
        timeZone = settings.TIMEZONE;
      };
      unbound = {
        address = settings.STATIC_IP;
        port = lib.toInt (toString settings.UNBOUND_PORT);
        accessControl = settings.UNBOUND_SUBNETS;
        forwardAddresses = settings.PRIVATE_DNS_SERVERS;
      };
    };
    unbound = {
      resolveLocalQueries = config.services.finite.piHole.dnsPort == 53;
    };
    resolved = {
      enable = false;
    };
    dnsmasq = {
      enable = lib.mkForce false;
    };
    timesyncd = {
      enable = true;
      servers = settings.TIMESYNCD_SERVERS;
    };
    displayManager = {
      enable = false;
    };
    openssh = {
      enable = true;
      ports = [ settings.SSH_PORT ];
      settings = {
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
      };
    };
  };

  networking = {
    hostName = "finite";
    nameservers = lib.mkDefault [ "127.0.0.1" ];
    useDHCP = lib.mkForce false;
    wireless = {
      enable = false;
    };
    defaultGateway = {
      address = settings.ROUTER_IP;
      interface = "eth0";
    };
    interfaces = {
      eth0 = {
        useDHCP = lib.mkForce false;
        ipv4 = {
          addresses = [
            {
              address = settings.STATIC_IP;
              prefixLength = 24;
            }
          ];
        };
      };
    };
    firewall = {
      enable = true;
      allowedTCPPorts = [ settings.SSH_PORT ];
      allowedUDPPorts = [ 67 ];
    };
  };

  virtualisation = {
    podman = {
      defaultNetwork = {
        settings = {
          dns_enabled = true;
        };
      };
    };
  };

  hardware = {
    bluetooth = {
      enable = false;
    };
    nvidia-container-toolkit = {
      suppressNvidiaDriverAssertion = config.boot.isContainer;
    };
    enableRedistributableFirmware = true;
  };

  # CVE-2026-111943: distrust roots that issued compromised eMudhra intermediates.
  security = {
    pki = {
      caCertificateBlacklist = [
        "Comodo AAA Services root"
        "emSign ECC Root CA - G3"
        "emSign Root CA - C1"
        "emSign ECC Root CA - C3"
      ];
    };
  };

  home-manager = {
    users = {
      ${username} = { pkgs, ... }: {
        home = {
          stateVersion = settings.STATE_VERSION;
          packages = [ pkgs.zsh ];
        };

        programs = {
          zsh = {
            enable = true;
            oh-my-zsh = {
              enable = true;
              theme = "robbyrussell";
              plugins = [
                "git"
                "dirhistory"
                "history"
              ];
            };
          };
        };
      };
    };
  };

  nix = {
    settings = {
      # You can use trusted keys for deployment for extra security trusted-public-keys = settings.TRUSTED_PUBLIC_KEYS;
      require-sigs = false;
      trusted-users = [
        "root"
        username
      ];
    };
  };

  nixpkgs = {
    hostPlatform = lib.mkDefault "aarch64-linux";
  };

  boot = {
    zfs.forceImportRoot = false;
    loader = {
      grub = {
        enable = false;
      };
      generic-extlinux-compatible = {
        enable = true;
      };
    };
  };

  assertions = [
    {
      assertion = sshPublicKey != "";
      message = "Set SSH_PUBLIC_KEY in settings.nix or use a make deploy target with a valid ~/.ssh/id_rsa.pub. SSH password login is disabled.";
    }
    {
      assertion =
        config.services.finite.piHole.dnsPort == 53
        || !(builtins.elem "127.0.0.1" config.networking.nameservers);
      message = "Finite: the Raspberry Pi uses Pi-hole as its local DNS resolver. Configure another networking.nameservers resolver before changing services.finite.piHole.dnsPort.";
    }
  ];

  users = {
    mutableUsers = true;
    users = {
      ${username} = {
        isNormalUser = true;
        password = settings.USER_PASSWORD;
        shell = pkgs.zsh;
        extraGroups = [
          "wheel"
          "input"
        ];
        openssh = {
          authorizedKeys = {
            keys = [ sshPublicKey ];
          };
        };
      };
    };
  };

  programs = {
    ssh = {
      startAgent = true;
    };
    zsh = {
      enable = true;
    };
  };

  console = {
    packages = [ pkgs.terminus_font ];
    font = "ter-v22n";
    keyMap = "us";
  };

  environment = {
    systemPackages = with pkgs; [
      git
      tmux
      nano
      neovim
      htop
      btop
      dig
      nmap
      nettools
      iputils
      unzip
      usbutils
    ];
  };

  i18n = {
    defaultLocale = lib.mkDefault config.services.finite.raspberryPi.defaultLocale;
    extraLocaleSettings = lib.genAttrs [
      "LC_ADDRESS"
      "LC_IDENTIFICATION"
      "LC_MEASUREMENT"
      "LC_MONETARY"
      "LC_NAME"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TELEPHONE"
      "LC_TIME"
      "LC_MESSAGES"
      "LC_COLLATE"
      "LANGUAGE"
      "LC_ALL"
      "LC_CTYPE"
    ] (_: config.i18n.defaultLocale);
  };
}
