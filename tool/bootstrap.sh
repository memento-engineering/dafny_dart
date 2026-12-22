#!/usr/bin/env bash
# Downloads the pinned toolchain into .tools/ (gitignored). Nothing is installed system-wide.
#   .tools/dafny   Dafny 4.11.0 release (ships its own Z3)
#   .tools/dotnet  .NET 8 SDK
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tools="$root/.tools"
dafny_version=4.11.0
dotnet_channel=8.0

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)  asset="dafny-$dafny_version-arm64-macos-13.zip";   sha=c90c75e7d5db9c6ccbb7127840dfe43f0ac938b039a7ebed146d8ead383a572f ;;
  Darwin-x86_64) asset="dafny-$dafny_version-x64-macos-13.zip";     sha=5fc0de946c5b2fad33f16bd22a5b06f4fd0dfa7f6d770284237e3f1f3ca9f73d ;;
  Linux-x86_64)  asset="dafny-$dafny_version-x64-ubuntu-22.04.zip"; sha=a46a9ff7cdd720f7955854c78e95df13f4cfe6b80691b05f8654fe19e8267179 ;;
  *) echo "bootstrap: no pinned Dafny release for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

sha256() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

mkdir -p "$tools"
if [ ! -x "$tools/dafny/dafny" ]; then
  zip="$tools/$asset"
  curl -fsSL -o "$zip" "https://github.com/dafny-lang/dafny/releases/download/v$dafny_version/$asset"
  got="$(sha256 "$zip")"
  if [ "$got" != "$sha" ]; then echo "bootstrap: $asset has sha256 $got, expected $sha" >&2; exit 1; fi
  rm -rf "$tools/dafny" && unzip -q "$zip" -d "$tools" && rm "$zip"
  # A downloaded release is quarantined on macOS; clear it so dafny and z3 can run.
  if [ "$(uname -s)" = Darwin ]; then xattr -dr com.apple.quarantine "$tools/dafny" 2>/dev/null || true; fi
fi

if [ ! -x "$tools/dotnet/dotnet" ]; then
  # Microsoft's installer script verifies the SDK archive it downloads.
  curl -fsSL -o "$tools/dotnet-install.sh" https://dot.net/v1/dotnet-install.sh
  bash "$tools/dotnet-install.sh" --channel "$dotnet_channel" --install-dir "$tools/dotnet" --no-path
  rm "$tools/dotnet-install.sh"
fi

"$tools/dotnet/dotnet" --version
DOTNET_ROOT="$tools/dotnet" PATH="$tools/dotnet:$PATH" "$tools/dafny/dafny" --version
