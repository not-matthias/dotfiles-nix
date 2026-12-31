{
  config,
  lib,
  ...
}: let
  # Jobs are not isolated in a VM: list private repositories only.
  repos = ["language-study" "matej" "taskwarrior-web"];
  workDir = repo: "/var/lib/github-runner-work/${repo}";
in {
  age.secrets.github-runner-token.file = ../../secrets/github-runner-token.age;

  users.users.github-runner = {
    isSystemUser = true;
    group = "github-runner";
  };
  users.groups.github-runner = {};
  systemd.tmpfiles.rules = map (repo: "d ${workDir repo} 0700 github-runner github-runner -") repos;

  # All runners share these limits.
  systemd.slices.github-runners.sliceConfig = {
    CPUQuota = "400%";
    MemoryMax = "8G";
    # Swap is zram here, so it would use RAM beyond MemoryMax.
    MemorySwapMax = 0;
  };

  services.github-runners = lib.genAttrs repos (repo: {
    enable = true;
    url = "https://github.com/not-matthias/${repo}";
    tokenFile = config.age.secrets.github-runner-token.path;
    ephemeral = true;
    replace = true;
    extraLabels = ["nixos"];
    user = "github-runner";
    # The default is below /run, where build output would count towards MemoryMax.
    workDir = workDir repo;
    # Survives between jobs, unlike workDir. Nix and Cargo keep their downloads here.
    extraEnvironment.XDG_CACHE_HOME = "/var/cache/github-runner/${repo}";
    serviceOverrides = {
      CacheDirectory = "github-runner/${repo}";
      Slice = "github-runners.slice";
      # Fail only the job. The default stops the service, which then stays offline.
      OOMPolicy = "continue";
      # A /tmp in RAM. Tests create many small databases, and time out when the disk is busy.
      PrivateTmp = "disconnected";
      # Chromium drops its capabilities with capset and is killed if the call is blocked.
      SystemCallFilter = ["capset"];
    };
  });
}
