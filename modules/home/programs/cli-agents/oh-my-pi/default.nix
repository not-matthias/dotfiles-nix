{
  config,
  lib,
  pkgs,
  flakes,
  ...
}:
with lib; let
  cfg = config.programs.cli-agents.oh-my-pi;

  # The released `omp-linux-x64` binary bundles its own Bun runtime, so it does
  # not hit the nixpkgs Bun version check. Wrap it to source runtime env files
  # (e.g. agenix secrets) before launching, in the order configured.
  ompPkg = pkgs.oh-my-pi;
  envFilesScript =
    concatMapStringsSep "\n" (envFile: let
      path =
        concatMapStringsSep "\"$XDG_RUNTIME_DIR\"" escapeShellArg
        (splitString "\${XDG_RUNTIME_DIR}" envFile);
    in ''
      [ -f ${path} ] && set -a && . ${path} && set +a || true
    '')
    cfg.envFiles;
  wrappedOmp = pkgs.symlinkJoin {
    name = "oh-my-pi-wrapped";
    paths = [ompPkg];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = optionalString (cfg.envFiles != [] || cfg.environment != {}) ''
      wrapProgram $out/bin/omp ${escapeShellArgs (
        optionals (cfg.envFiles != []) ["--run" envFilesScript]
        ++ concatLists (mapAttrsToList (name: value: ["--set-default" name value]) cfg.environment)
      )}
    '';
  };

  agentSkillsFlat = import ../shared/skills.nix {
    inherit lib pkgs;
    programSkills = config.programs.cli-agents.programSkills;
  };

  # skills.customDirectories is derived from config.home.homeDirectory, so it
  # is merged into the hand-written config instead of being duplicated there.
  derivedConfig = pkgs.writeText "omp-config-derived.yml" (builtins.toJSON (recursiveUpdate {
      skills.customDirectories = [
        "${config.home.homeDirectory}/.omp/agent/skills"
        # CodSpeed skills (codspeed-notes, codspeed-wiki, ...) from the wgit dev-shell repo.
        "${config.home.homeDirectory}/Documents/work/wgit/skills"
      ];
    }
    cfg.settings));
  ompConfig = pkgs.runCommand "omp-config.yml" {nativeBuildInputs = [pkgs.yq-go];} ''
    yq -P eval-all 'select(fi == 0) * select(fi == 1)' ${./config.yml} ${derivedConfig} > $out
  '';
  # omp's task-agent frontmatter differs from Claude Code's: tool names are
  # lowercase, WebFetch doesn't exist (both WebFetch and WebSearch map to
  # web_search), model: "inherit" isn't valid (omit to inherit), and the
  # skills field is autoloadSkills. Transform the shared definitions so omp
  # can discover and dispatch them without breaking the other agents.
  ompSubAgents = pkgs.runCommand "omp-sub-agents" {} ''
    mkdir $out
    for f in ${../shared/sub-agents}/*.md; do
      sed \
        -e '/^tools:/s/Read/read/g' \
        -e '/^tools:/s/Grep/grep/g' \
        -e '/^tools:/s/Glob/glob/g' \
        -e '/^tools:/s/Bash/bash/g' \
        -e '/^tools:/s/Edit/edit/g' \
        -e '/^tools:/s/Write/write/g' \
        -e '/^tools:/s/WebFetch/web_search/g' \
        -e '/^tools:/s/WebSearch/web_search/g' \
        -e '/^tools:/s/\(web_search\), *web_search/\1/' \
        -e '/^model: inherit$/d' \
        -e 's/^skills:/autoloadSkills:/' \
        "$f" > "$out/$(basename "$f")"
    done
  '';
  compileExtension = args: pkgs.callPackage ../../../../../pkgs/pi-mono/extensions/compile-extension.nix args;
  plannotatorExt = compileExtension {src = ./extensions/plannotator-omp;};
  pluginFiles = import ./plugins.nix {inherit pkgs lib flakes;};
  # TOS-compliant Antigravity integration: wraps the unmodified `agy` CLI over ACP
  # without extracting OAuth tokens or injecting OMP's prompt/tools.
  ompAntigravitySrc = pkgs.fetchFromGitHub {
    owner = "carrion256";
    repo = "omp-antigravity";
    rev = "32d1b85c89ef8cdf533b03f570a0f03fcecce0a3";
    hash = "sha256-bxMleLnbnxPDgVYO/G5XV4j4iD7IGrBRU/YpPdkjPAo=";
  };
  ompAntigravityExt = pkgs.runCommand "omp-antigravity-extension" {} ''
    mkdir -p $out
    cp ${ompAntigravitySrc}/antigravity-subagent.ts $out/
    cp ${ompAntigravitySrc}/agy-acp.ts $out/
    cp ${ompAntigravitySrc}/omp-delegate-mcp.ts $out/
    cat > $out/package.json <<'EOF'
    {
      "omp": {
        "extensions": ["./antigravity-subagent.ts"]
      }
    }
    EOF
  '';
in {
  options.programs.cli-agents.oh-my-pi = {
    enable = mkEnableOption "oh-my-pi (omp) CLI agent";
    authBroker.enable = mkEnableOption "the omp auth broker on 127.0.0.1:8765, which shares this machine's logins with other omp clients";
    envFiles = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Environment files sourced in list order before launching omp, with variables exported. The literal \${XDG_RUNTIME_DIR} placeholder is expanded at launch; missing files and nonzero source results are ignored so omp still launches.";
    };
    environment = mkOption {
      type = types.attrsOf types.str;
      default = {};
      description = "Environment variables set for omp and the commands it runs, unless already set at launch.";
    };
    settings = mkOption {
      type = types.attrsOf types.anything;
      default = {};
      description = "Settings merged into the OMP configuration.";
    };
  };
  config = mkIf cfg.enable {
    programs.cli-agents.programSkills.omp-ttsr-rules = ./skills/omp-ttsr-rules;
    # The no-dotenv-* rules point agents at env-redact, so it has to be on PATH.
    home.packages = [wrappedOmp pkgs.env-redact];

    systemd.user.services.omp-auth-broker = mkIf cfg.authBroker.enable {
      Unit.Description = "omp auth broker";
      Service = {
        ExecStart = "${wrappedOmp}/bin/omp auth-broker serve --bind=127.0.0.1:8765 --no-extensions";
        Restart = "on-failure";
        # Killing an in-flight refresh loses the rotated token; omp waits up to 125 s.
        TimeoutStopSec = 130;
      };
      Install.WantedBy = ["default.target"];
    };

    home.file =
      {
        ".omp/agent/keybindings.yml".source = ./keybindings.yml;
        ".omp/agent/skills" = {
          source = agentSkillsFlat;
          recursive = true;
        };
        ".omp/agent/agents" = {
          source = ompSubAgents;
          recursive = true;
        };
        ".omp/agent/rules" = {
          source = ./rules;
          recursive = true;
        };
        ".omp/agent/AGENTS.md".source = ../shared/AGENTS.md;
        ".omp/agent/extensions/ask-open-question.ts".source = ./extensions/ask-open-question.ts;
        ".omp/agent/extensions/antigravity-prompt.ts".source = ./extensions/antigravity-prompt.ts;
        ".omp/agent/extensions/plannotator" = {
          source = plannotatorExt;
          recursive = true;
        };
        ".omp/agent/extensions/omp-antigravity" = {
          source = ompAntigravityExt;
          recursive = true;
        };
        # Replaces omp's built-in antigravity-cli provider, so it offers only the
        # plugin's four Gemini models instead of the built-in ones.
        ".omp/agent/extensions/pi-native-agy" = {
          source = pkgs.pi-native-agy;
          recursive = true;
        };
        ".omp/agent/extensions/atuin.ts".source = ./extensions/atuin.ts;
        ".omp/agent/extensions/deslop.ts".source = ./extensions/deslop.ts;
        ".omp/agent/extensions/direnv.ts".source = ./extensions/direnv.ts;
      }
      // pluginFiles;

    home.activation.ompConfig = (
      hm.dag.entryAfter ["writeBoundary"] ''
        target="$HOME/.omp/agent/config.yml"
        temp="$target.tmp"
        $DRY_RUN_CMD mkdir -p "$(dirname "$target")"
        $DRY_RUN_CMD install -m 0644 ${ompConfig} "$temp"
        $DRY_RUN_CMD mv -f "$temp" "$target"
      ''
    );
  };
}
