{
  unstable,
  stable,
  domain,
  config,
  lib,
  ...
}: let
  cfg = config.services.karakeep;
in {
  config = lib.mkIf cfg.enable {
    services.karakeep = {
      package = unstable.karakeep;
      extraEnvironment = rec {
        PORT = "9999";

        # TODO: Setup AI tagging
        # https://docs.karakeep.app/configuration/#inference-configs-for-automatic-tagging
        OLLAMA_BASE_URL = "http://127.0.0.1:11434";
        OLLAMA_KEEP_ALIVE = "5m";

        CRAWLER_FULL_PAGE_SCREENSHOT = "true";
        CRAWLER_FULL_PAGE_ARCHIVE = "false"; # Enable on-demand for now

        INFERENCE_CONTEXT_LENGTH = "8192";
        INFERENCE_EMBEDDING_MODEL = "nomic-embed-text";
        INFERENCE_IMAGE_MODEL = "gemma3n:e4b";
        INFERENCE_TEXT_MODEL = "gemma3n:e4b";
        INFERENCE_JOB_TIMEOUT_SEC = "600";
        INFERENCE_ENABLE_AUTO_SUMMARIZATION = "false";
        INFERENCE_ENABLE_AUTO_TAGGING = "true";
        INFERENCE_LANG = "english";

        CRAWLER_VIDEO_DOWNLOAD = "true";
        CRAWLER_VIDEO_DOWNLOAD_MAX_SIZE = "-1";

        # Fix cache directory issue: Next.js needs a writable cache directory
        NEXTJS_CACHE_DIR = "/var/lib/karakeep/.next/cache";
      };
      browser.enable = true;
      meilisearch.enable = true;
    };

    services.meilisearch.package = stable.meilisearch;
    services.meilisearch.settings = lib.mkForce {
      db_path = "/var/lib/meilisearch";
      dump_dir = "/var/lib/meilisearch/dumps";
      http_addr = "localhost:7700";
      no_analytics = true;
      snapshot_dir = "/var/lib/meilisearch/snapshots";
      upgrade_db = true;
    };

    services.caddy.virtualHosts."links.${domain}".extraConfig = ''
      encode zstd gzip
      reverse_proxy http://127.0.0.1:9999
    '';

    services.restic = {
      paths = ["/var/lib/karakeep"];
      excludes = ["/var/lib/karakeep/assets"];
    };
  };
}
