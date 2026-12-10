{ self, inputs, ... }: {
  flake.nixosModules.home-manager = { pkgs, lib, config, ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = false;
      users.${config.myUser} = { pkgs, config, ... }: {
        home.stateVersion = "26.05";
        home.packages = with pkgs; [
        # audio
          clementine

        # developer 
          boxbuddy         
          gitkraken
          jetbrains.idea
          nodejs
          opencode
          pencil

        # editors
          sublime4

        # files
          nemo
          tree

        # internet
          brave
          discord
          google-chrome
          motrix
          nicotine-plus
          telegram-desktop
          tixati
          uget

        # security
          authenticator
          bitwarden-desktop

        # system
          engrampa
          kitty
          ghostty
          xarchiver

        # video
          haruna
          vlc

        # shell
          # Wrapped Noctalia v5. Exposes `noctalia` on PATH with
          # NOCTALIA_CONFIG_HOME pointing at the config baked from
          # modules/features/noctalia.toml. Use this binary (not the plain
          # nixpkgs one) for `noctalia config export`, otherwise the export
          # misses the declarative layer.
          self.packages.${pkgs.stdenv.hostPlatform.system}.myNoctalia
        ];

        # Manual IDE install launcher (see ~/Applications/idea)
        xdg.desktopEntries.jetbrains-idea = {
          name = "udea";
          comment = "Capable and Ergonomic Java IDE";
          exec = "${config.home.homeDirectory}/Applications/idea/bin/idea %u";
          icon = "${config.home.homeDirectory}/Applications/idea/bin/idea.png";
          terminal = false;
          type = "Application";
          categories = [ "Development" "IDE" ];
          settings = { StartupWMClass = "jetbrains-idea"; };
        };
      };
    };
  };
}