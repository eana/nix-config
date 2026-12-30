{
  username = "jonas";

  home = {
    module.git = {
      identity = "personal";
      identities.personal = {
        name = "Jonas Eana";
        email = "jonas@eana.ro";
        key = "C01D2E8FCFCB6358";
        sshKey = "~/.ssh/id_ed25519";
      };
    };
  };

  darwin = {
    module = {
      aerospace = {
        enable = true;
        modifier = "cmd";
      };
      karabiner.enable = true;
    };
  };
}
