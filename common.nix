{ config, pkgs, lib, nixpkgs-unstable, luciole, ... }:

{
  imports = [ ./modules/kitty.nix ./modules/printing.nix ./modules/gitleaks-hook.nix ];

  nixpkgs.overlays = [
    (final: prev: { skykeep = prev.callPackage ./pkgs/skykeep.nix {}; })
    (final: prev:
      let
        unstable = import nixpkgs-unstable {
          system = prev.stdenv.hostPlatform.system;
          config.allowUnfree = true;
        };
      in {
        fluxer-bin = unstable.fluxer-bin;
        claude-code = unstable.claude-code;
      })
  ];

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.users.prime = { ... }: {
    home.stateVersion = "26.05";

    home.packages = [
      (pkgs.writeShellApplication {
          name = "share";
          runtimeInputs = with pkgs; [ rclone zip ];
          text = builtins.readFile ./dotfiles/scripts/share.sh;
        })
      (pkgs.writeShellApplication {
          name = "ns";
          runtimeInputs = with pkgs; [ fzf nix-search-tv ];
          text = builtins.readFile "${pkgs.nix-search-tv.src}/nixpkgs.sh";
        })
      (pkgs.qutebrowser.override { enableWideVine = true; })
    ];

    home.pointerCursor = {
      package = pkgs.adwaita-icon-theme;
      name = "Adwaita";
      size = 24;
      enable = true;
    };

    systemd.user.services.hyprpolkitagent = {
      Unit = {
        Description = "Hyprland Polkit Authentication Agent";
        PartOf = [ "graphical-session.target"];
        After = [ "graphical-session.target" ]; 
        };
        Service = {
          ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
          Slice = "session.slice";
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

    home.sessionVariables = {
      GTK_THEME = "Adwaita:dark";
      QT_STYLE_OVERRIDE = "kvantum";
    };

    qt = {
        enable = true;
        platformTheme.name = "qtct";
        style.name = "kvantum";
      };

    gtk = {
      enable = true;
      theme = {
        name = "Adwaita";
        package = pkgs.gnome-themes-extra;
      };
      gtk3.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };

      gtk4.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };

    dconf.settings = {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
      };
    };

    programs.zsh = {
        enable = true;
        oh-my-zsh.enable = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;
        shellAliases = {
          cat = "bat";
          lsbc = "bat -l conf -p";
          img = "imv";
          ff = "jq -s '.[0] * .[1]' $HOME/.config/fastfetch/config.jsonc $HOME/.config/fastfetch/themes/noctalia.jsonc | fastfetch -c -";
          update-thinkcentre = "nixos-rebuild switch --flake ~/.nixos-config#thinkcentre --target-host thinkcentre --build-host thinkcentre --ask-sudo-password";
          update-titan = "nixos-rebuild switch --flake ~/.nixos-config#titan --target-host titan --ask-sudo-password";
          update-cheryl = "nixos-rebuild switch --flake ~/.nixos-config#cheryl-laptop --target-host root@cheryl-laptop";
          update-vps = "nixos-rebuild switch --flake ~/.nixos-config#vps --target-host vps";
          gta6 = "shell nixpkgs#appimage-run nixpkgs#git nixpkgs#cargo nixpkgs#rustc nixpkgs#gcc -c appimage-run ./VILauncher_2.2.1_amd64.AppImage";
          jarvis = "ssh -t vps jarvis";
        };
        initContent = lib.mkMerge [
          (lib.mkOrder 100 ''
            if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
              source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
            fi
          '')
          (lib.mkOrder 1000 ''
            # kitty ssh kitten everywhere except OverTheWire (read-only homes break its file copy)
            ssh() {
              if [[ "$*" == *overthewire.org* ]]; then
                command ssh "$@"
              else
                kitty +kitten ssh "$@"
              fi
            }
            source ${pkgs.zsh-powerlevel10k}/share/zsh/themes/powerlevel10k/powerlevel10k.zsh-theme
            [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
          '')
        ];
    };

    programs.nix-search-tv = {
        enable = true;
        settings.indexes = [ "nixpkgs" "nixos" "home-manager" "noogle" ];
    };


    xdg.configFile."noctalia/user-templates.toml".source = ./dotfiles/noctalia/user-templates.toml;
    xdg.configFile."noctalia/qutebrowser-start.css".source = ./dotfiles/noctalia/qutebrowser-start.css;
    xdg.configFile."qutebrowser/config.py".source = ./dotfiles/qutebrowser/config.py;
    xdg.configFile."qutebrowser/start.html".source = ./dotfiles/qutebrowser/start.html;
    xdg.configFile."kitty/kitty.conf".source = ./dotfiles/kitty/kitty.conf;
    xdg.configFile."kitty/font-size.conf".text = "font_size ${toString config.myconfig.kittyFontSize}";
    xdg.configFile."niri/config.kdl" = {
      source =  ./dotfiles/niri/config.kdl;
      force = true;
    };
    xdg.configFile."fastfetch/config.jsonc" = {
      source = ./dotfiles/fastfetch/config.jsonc;
      force = true;
    };
    xdg.configFile."nvim" = {
      source = ./dotfiles/nvim;
      recursive = true;
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "image/png" = "imv.desktop";
        "image/jpeg" = "imv.desktop";
        "image/jpg" = "imv.desktop";
        "image/gif" = "imv.desktop";
        "image/bmp" = "imv.desktop";
        "image/webp" = "imv.desktop";
        "image/tiff" = "imv.desktop";
        "image/avif" = "imv.desktop";
        "image/jxl" = "imv.desktop";
        "image/qoi" = "imv.desktop";
        "image/svg+xml" = "imv.desktop";

        "application/pdf" = "org.pwmt.zathura.desktop";
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "onlyoffice-desktopeditors.desktop";
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = "onlyoffice-desktopeditors.desktop";
        "application/vnd.openxmlformats-officedocument.presentationml.presentation" = "onlyoffice-desktopeditors.desktop";
        "application/msword" = "onlyoffice-desktopeditors.desktop";
        "application/vnd.ms-excel" = "onlyoffice-desktopeditors.desktop";
        "application/vnd.ms-powerpoint" = "onlyoffice-desktopeditors.desktop";

        "text/html" = "org.qutebrowser.qutebrowser.desktop";
        "application/xhtml+xml" = "org.qutebrowser.qutebrowser.desktop";
        "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
        "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
        "x-scheme-handler/about" = "org.qutebrowser.qutebrowser.desktop";
        "x-scheme-handler/unknown" = "org.qutebrowser.qutebrowser.desktop";

        "x-scheme-handler/bitwarden" = "bitwarden.desktop";
        "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
        "x-scheme-handler/discord" = "vesktop.desktop";
        "x-scheme-handler/mailto" = "userapp-Thunderbird-G3BEX3.desktop";
        "x-scheme-handler/mid" = "userapp-Thunderbird-G3BEX3.desktop";
        "message/rfc822" = "userapp-Thunderbird-G3BEX3.desktop";
        "x-scheme-handler/news" = "userapp-Thunderbird-AZOEX3.desktop";
        "x-scheme-handler/snews" = "userapp-Thunderbird-AZOEX3.desktop";
        "x-scheme-handler/nntp" = "userapp-Thunderbird-AZOEX3.desktop";
        "x-scheme-handler/feed" = "userapp-Thunderbird-QQ0EX3.desktop";
        "application/rss+xml" = "userapp-Thunderbird-QQ0EX3.desktop";
        "application/x-extension-rss" = "userapp-Thunderbird-QQ0EX3.desktop";
        "x-scheme-handler/webcal" = "userapp-Thunderbird-W3HFX3.desktop";
        "x-scheme-handler/webcals" = "userapp-Thunderbird-W3HFX3.desktop";
        "text/calendar" = "userapp-Thunderbird-W3HFX3.desktop";
        "application/x-extension-ics" = "userapp-Thunderbird-W3HFX3.desktop";
        "x-scheme-handler/net.thunderbird" = "userapp-Thunderbird-KRZFX3.desktop";
      };
    };

    xdg.configFile."mimeapps.list".force = true;
  };

  # Enable networking
  networking.networkmanager.enable = true;

  fileSystems."/mnt/shared_files" = {
      device = "//10.99.0.2/shared_files";
      fsType = "cifs";
      options = [
        "credentials=/etc/samba/smb-creds"
        "uid=1000"
        "gid=100"
        "_netdev"
        "nofail"
        "x-systemd.automount"
        "x-systemd.idle-timeout=60"
        "x-systemd.mount-timeout=10s"
      ];
    };

  # Needed for home-manager's dconf.settings (GTK4/libadwaita dark mode)
  programs.dconf.enable = true;
  environment.variables = {
    MANPAGER = "sh -c 'bat -l man -p'";
  };
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
    pinentryPackage = pkgs.pinentry-qt;
  };

  # Services
  
  services.syncthing = {
      enable = true;
      user = "prime";
      dataDir = "/home/prime";
      openDefaultPorts = true;
    };

  services.gnome.gcr-ssh-agent.enable = false;

  services.gvfs.enable = true;
  nix.settings = {
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
  };
  services.pcscd.enable = true;
  services.upower.enable = true;
  services.greetd = {
      enable = true;
      settings.default_session.command = "${pkgs.noctalia-greeter}/bin/noctalia-greeter-session";
  };

  # -----TAILSCALE-----
  services.tailscale = {
      enable = true;
      openFirewall = true;
      extraSetFlags = [ "--accept-dns=false" ];
    };

  systemd.tmpfiles.packages = [ pkgs.noctalia-greeter ];

  # Let gpu-screen-recorder's KMS capture helper run as root without a
  # password prompt every time — it needs root to read the DRM framebuffer
  # directly, matched by binary name (not the Nix store path) so it
  # survives package updates.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.policykit.pkexec.run-command" &&
          action.lookup("program").match(/\/gsr-kms-server$/) &&
          subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });

    // Noctalia greeter appearance sync (wallpaper/theme) without a password.
    // Scoped to this one action; the policy pins the helper binary and --sync.
    polkit.addRule(function(action, subject) {
      if (action.id == "org.noctalia.greeter.sync-appearance" &&
          subject.isInGroup("wheel") &&
          subject.local && subject.active) {
        return polkit.Result.YES;
      }
    });
  '';

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Configure keymap in X12
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.openssh = {
      enable = true;
      settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
      };
  };

  # Nerd Fonts: FantasqueSansM for kitty, JetBrainsMono for yambar icons
  fonts.packages = with pkgs; [
    nerd-fonts.fantasque-sans-mono
    nerd-fonts.jetbrains-mono
  ];

  # LocalSend discovery (UDP) + transfer (TCP)
  networking.firewall = {
    allowedTCPPorts = [ 53317 22];
    allowedUDPPorts = [ 53317 ];
  };

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users."prime" = {
    isNormalUser = true;
    description = "prime";
    shell = pkgs.zsh;
    extraGroups = [ "networkmanager" "wheel" "scanner" ];
    packages = with pkgs; [];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  system.stateVersion = "26.05";

  # EXPERIMENTAL FEATURES
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.trusted-users = [ "root" "prime" ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
    };

  # PACKAGES
  
  programs.niri.enable = true;

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      command_timeout = 1300;
    };
  };


  programs.neovim = {
    enable = true;
    defaultEditor = true; # sets EDITOR=nvim
  };

  programs.zsh.enable = true;
  programs.direnv.enable = true;

  # ENVIRONMENT / systempackages
  environment.systemPackages = with pkgs; [
    git
    kitty
    firefox
    fastfetch
    jq
    noctalia
    luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    yazi
    claude-code
    bitwarden-desktop
    ripgrep
    fd
    gcc
    nodejs
    zsh-powerlevel10k
    wireguard-tools
    localsend
    skykeep
    lxqt.pcmanfm-qt
    gvfs
    cifs-utils
    kdePackages.qt6ct
    kdePackages.qtstyleplugin-kvantum
    papirus-icon-theme
    xwayland-satellite
    noctalia-greeter
    hyprpolkitagent
    wl-clipboard
    btop
    onlyoffice-desktopeditors
    thunderbird
    seafile-client
    rclone
    pass
    yubikey-manager
    bat
    vesktop
    fluxer-bin
    nmap
    imv
    gimp
    kdePackages.kdenlive
    tree
    telegram-desktop
    calibre
    zathura
    yubioath-flutter
    weechat
    rustdesk
    eddie
    qFlipper
    backblaze-b2
    cisco-packet-tracer_9
    slack
    gparted



    # Rust toolchain so blink.cmp can build its own native fuzzy-matcher lib
    cargo
    rustc

    # LazyVim tooling - Nix packages instead of Mason-downloaded binaries
    stylua
    lua-language-server
    marksman
    markdownlint-cli2
    markdown-toc
    shellcheck
    shfmt
    tree-sitter
    bash-language-server
  ];
}
