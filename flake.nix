{
  description = "Local AI stack with web search";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    lib = pkgs.lib;

    host = "127.0.0.1";
    llamaPort = 8080;
    searxPort = 8888;
    searxUrl = "http://${host}:${toString searxPort}";

    searxSettings = (pkgs.formats.yaml {}).generate "searxng.yml" {
      # disable engines that don't work, because e.g. Tor needed, bots not allowed, etc.
      use_default_settings.engines.remove = ["ahmia" "torch" "wikidata"];
      engines = [
        {
          name = "brave";
          disabled = true;
        }
        {
          name = "duckduckgo";
          disabled = true;
        }
      ];
      server = {
        bind_address = host;
        port = searxPort;
        limiter = false; # no bot protection
      };
      search.formats = ["html" "json"]; # the model needs json
    };

    mcp = (pkgs.formats.json {}).generate "mcp.json" {
      mcpServers.web = {
        command = lib.getExe pkgs.mcp-searxng;
        args = [];
        env = {
          SEARXNG_URL = searxUrl;
          URL_READ_MAX_CHARS = "20000"; # roughly 5k - 7k tokens per page
          SEARXNG_MAX_RESULT_CHARS = "500"; # per search result snippet
        };
        timeout_ms = 30000;
      };
    };
  in {
    packages.${system}.default = pkgs.writeShellApplication {
      name = "ai";
      runtimeInputs = with pkgs; [llama-cpp-vulkan searxng coreutils curl];
      text = ''
        SEARXNG_SECRET="$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')"
        export SEARXNG_SECRET
        export SEARXNG_SETTINGS_PATH=${searxSettings}

        searxng-run &
        searx=$!
        trap 'kill "$searx" 2>/dev/null || true' EXIT

        # Wait until search is ready; stop if it creashes or hangs
        tries=0
        until curl -sf ${searxUrl}/healthz >/dev/null; do
          tries=$((tries + 1))
          if ! kill -0 "$searx" 2>/dev/null || [ "$tries" -ge 60 ]; then
            echo "SearXNG crashed or didn't start within 30 seconds" >&2
            exit 1
          fi
          sleep 0.5
        done

        llama-server \
          --models-preset "''${AI_MODELS:-${./models.ini}}" \
          --models-max 1 \
          --mcp-servers-config ${mcp} \
          --jinja \
          --host ${host} --port ${toString llamaPort} "$@"
      '';
    };
  };
}
