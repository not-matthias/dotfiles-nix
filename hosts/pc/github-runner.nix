{config, ...}: let
  name = "taskwarrior-web";
  workDir = "/var/lib/github-runner-work";
in {
  age.secrets.github-runner-token.file = ../../secrets/github-runner-token.age;

  users.users.github-runner = {
    isSystemUser = true;
    group = "github-runner";
    home = workDir;
    createHome = true;
  };
  users.groups.github-runner = {};

  # Jobs are not isolated in a VM: register private repositories only.
  services.github-runners.${name} = {
    enable = true;
    url = "https://github.com/not-matthias/${name}";
    tokenFile = config.age.secrets.github-runner-token.path;
    ephemeral = true;
    replace = true;
    extraLabels = ["nixos"];
    user = "github-runner";
    # The default is below /run, where build output would count towards MemoryMax.
    inherit workDir;
    serviceOverrides = {
      CPUQuota = "400%";
      MemoryMax = "8G";
      # Swap is zram here, so it would use RAM beyond MemoryMax.
      MemorySwapMax = 0;
      # Fail only the job. The default stops the service, which then stays offline.
      OOMPolicy = "continue";
    };
  };
}
