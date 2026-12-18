{
  config,
  lib,
  modulesPath,
  pkgs,
  settings,
  ...
}:
let
  defaultLocale = "en_US.UTF-8";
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
      ${settings.USERNAME} = { pkgs, ... }: {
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
        settings.USERNAME
      ];
    };
  };

  nixpkgs = {
    hostPlatform = lib.mkDefault "aarch64-linux";
  };

  boot = {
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
      assertion = settings.SSH_PUBLIC_KEY != "";
      message = "settings.nix: set SSH_PUBLIC_KEY to your own key, ssh password login is disabled";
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
      ${settings.USERNAME} = {
        isNormalUser = true;
        password = settings.USER_PASSWORD;
        shell = pkgs.zsh;
        extraGroups = [
          "wheel"
          "input"
        ];
        openssh = {
          authorizedKeys = {
            keys = [ settings.SSH_PUBLIC_KEY ];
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
    inherit defaultLocale;
    extraLocales = [ "en_US.UTF-8/UTF-8" ];
    extraLocaleSettings = {
      LC_ADDRESS = defaultLocale;
      LC_IDENTIFICATION = defaultLocale;
      LC_MEASUREMENT = defaultLocale;
      LC_MONETARY = defaultLocale;
      LC_NAME = defaultLocale;
      LC_NUMERIC = defaultLocale;
      LC_PAPER = defaultLocale;
      LC_TELEPHONE = defaultLocale;
      LC_TIME = defaultLocale;
      LC_MESSAGES = defaultLocale;
      LC_COLLATE = defaultLocale;
      LANGUAGE = defaultLocale;
      LC_ALL = defaultLocale;
      LC_CTYPE = defaultLocale;
    };
  };
}
