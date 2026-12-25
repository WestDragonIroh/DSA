# zig.nix
{ pkgs ? import <nixpkgs> {} }:

let
  zig = pkgs.stdenv.mkDerivation {
    pname = "zig";
    version = "master";

    src = pkgs.fetchurl {
      url = "https://ziglang.org/builds/zig-x86_64-linux-0.18.0-dev.1936+475c4cee8.tar.xz";
      sha256 = "sha256-Fa2OBwNsZ8TGTGr7FJcFcOMRPAT9JU5iu3g3YQJFXfk=";
    };


    installPhase = ''
      mkdir -p $out/bin
      cp -r ./ $out/bin
    '';

  };
in
  pkgs.mkShell {
    buildInputs = [ zig ];

    packages = with pkgs; [
      gdb
    ];

    shellHook = ''
    echo "Development environment ready with Zig 0.18.0!"
    '';
  }
