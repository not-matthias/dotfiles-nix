{...}: {
  home.file.".ssh/sockets/.keep".text = "";

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      compression = true;
      addKeysToAgent = "yes";
      controlMaster = "auto";
      controlPath = "~/.ssh/sockets/%C";
      controlPersist = "10m";
      hashKnownHosts = true;
    };
    # Termux sshd on the Boox Palma, used by hosts/palma.
    settings."palma palma-3" = {
      HostName = "palma-3";
      Port = 8022;
      IdentityFile = "~/.ssh/id_ed25519";
      IdentitiesOnly = true;
    };
    settings."boox boox.ide-snares.ts.net" = {
      HostName = "boox.ide-snares.ts.net";
      Port = 2222;
      IdentityFile = "~/.ssh/id_ed25519";
      IdentitiesOnly = true;
    };
    # CodSpeed macro runners. AddKeysToAgent must stay off: adding this key
    # to the agent hangs ssh right after "Server accepts key".
    settings."84.32.176.*" = {
      User = "root";
      IdentityFile = "~/.ssh/codspeed-runners";
      IdentitiesOnly = true;
      AddKeysToAgent = "no";
    };
    extraConfig = ''
      StrictHostKeyChecking accept-new
    '';
  };
}
