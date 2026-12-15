# zig.nix
{ pkgs ? import <nixpkgs> {} }:

let
  zig = pkgs.stdenv.mkDerivation {
    pname = "zig";
    version = "master";

    src = pkgs.fetchurl {
      url = "https://ziglang.org/builds/zig-x86_64-linux-0.18.0-dev.1708+99ab0934a.tar.xz";
      sha256 = "sha256-DgxUELv0vcAdtT0+SMIIniVZJ0NLjzrt0i2TZ1Xb+Xk=";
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
