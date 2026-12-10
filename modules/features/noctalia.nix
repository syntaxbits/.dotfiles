{ self, inputs, ... }: {
  perSystem = { pkgs, ... }: {
    packages.myNoctalia = inputs.wrapper-modules.wrappers.noctalia.wrap {
      inherit pkgs; # THIS PART IS VERY IMPORTAINT, I FORGOT IT IN THE VIDEO!!!
      # Noctalia v5 reads TOML from $NOCTALIA_CONFIG_HOME/noctalia/. The wrapper
      # generates that file from this attribute set and points NOCTALIA_CONFIG_HOME
      # at the wrapped output.
      settings = builtins.fromTOML (builtins.readFile ./noctalia.toml);
    };
  };
}

# Noctalia v5 has two config layers:
#   1. This file, baked into the package (read-only, lowest precedence).
#   2. ~/.local/state/noctalia/settings.toml, written by the Settings UI and
#      IPC (highest precedence).
#
# `myNoctalia` is installed via home-manager, so `noctalia` on PATH is the
# wrapped binary and sees both layers. Use it for all CLI/IPC work:
#
#   noctalia msg settings-open          # customize the GUI
#   noctalia config validate            # check merged config
#   noctalia config export > /tmp/noctalia-export.toml
#   noctalia config export full > /tmp/noctalia-full.toml
#
# After exporting, prune runtime-only sections (for example a setup-wizard
# wallpaper path pointing into /nix/store), merge into this file, rebuild, and
# move the stale state overrides aside so this file becomes authoritative:
#
#   mv ~/.local/state/noctalia/settings.toml \
#      ~/.local/state/noctalia/settings.toml.bak
