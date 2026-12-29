{
  description = "Local AI stack";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    packages.${system}.default = pkgs.writeShellApplication {
      name = "ai";
      runtimeInputs = [pkgs.llama-cpp-vulkan];
      text = ''
        exec llama-server \
        --models-preset "''${AI_MODELS:-${./models.ini}}" \
        --models-max 1 \
        --host 127.0.0.1 --port 8080 "$@"
      '';
    };
  };
}
