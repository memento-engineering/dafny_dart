#!/usr/bin/env bash
# Downloads the pinned toolchain into .tools/ (gitignored). Nothing is installed system-wide.
#   .tools/dafny     Dafny 4.11.0 release (ships its own Z3)
#   .tools/dotnet    .NET 8 SDK
#   .tools/dart-sdk  Dart SDK. This is the one place its version is written.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tools="$root/.tools"
dafny_version=4.11.0
dotnet_channel=8.0
dart_version=3.14.5

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    asset="dafny-$dafny_version-arm64-macos-13.zip"
    sha=c90c75e7d5db9c6ccbb7127840dfe43f0ac938b039a7ebed146d8ead383a572f
    dart_asset=dartsdk-macos-arm64-release.zip
    dart_sha=d2d889b38065b497a713ec766c88c73e2f057a3f47b0217b003e3aadcecbb57f ;;
  Darwin-x86_64)
    asset="dafny-$dafny_version-x64-macos-13.zip"
    sha=5fc0de946c5b2fad33f16bd22a5b06f4fd0dfa7f6d770284237e3f1f3ca9f73d
    dart_asset=dartsdk-macos-x64-release.zip
    dart_sha=3a5bac17aa214cbfa33a0a8ece6152c81a17c39ecb92e1c783c852f6f66fde3c ;;
  Linux-x86_64)
    asset="dafny-$dafny_version-x64-ubuntu-22.04.zip"
    sha=a46a9ff7cdd720f7955854c78e95df13f4cfe6b80691b05f8654fe19e8267179
    dart_asset=dartsdk-linux-x64-release.zip
    dart_sha=a3adc63537fd9b84a3cc53bd3efff002f9360afb73ca9da6c43e1295e1b1051c ;;
  *) echo "bootstrap: no pinned Dafny and Dart releases for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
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

# The version file, not just the binary: a raised pin replaces the SDK that is there.
if [ ! -x "$tools/dart-sdk/bin/dart" ] || [ "$(cat "$tools/dart-sdk/version" 2>/dev/null)" != "$dart_version" ]; then
  zip="$tools/$dart_asset"
  curl -fsSL -o "$zip" "https://storage.googleapis.com/dart-archive/channels/stable/release/$dart_version/sdk/$dart_asset"
  got="$(sha256 "$zip")"
  if [ "$got" != "$dart_sha" ]; then echo "bootstrap: $dart_asset has sha256 $got, expected $dart_sha" >&2; exit 1; fi
  rm -rf "$tools/dart-sdk" && unzip -q "$zip" -d "$tools" && rm "$zip"
  if [ "$(uname -s)" = Darwin ]; then xattr -dr com.apple.quarantine "$tools/dart-sdk" 2>/dev/null || true; fi
fi

"$tools/dart-sdk/bin/dart" --version
"$tools/dotnet/dotnet" --version
DOTNET_ROOT="$tools/dotnet" PATH="$tools/dotnet:$PATH" "$tools/dafny/dafny" --version
