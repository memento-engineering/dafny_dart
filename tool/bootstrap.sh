#!/usr/bin/env bash
# Puts the pinned toolchain into .tools/ (gitignored). Nothing is installed system-wide.
# A tool the shared directory holds in the pinned version is linked from there. Any other is downloaded.
#   tool/bootstrap.sh            sets up this checkout
#   tool/bootstrap.sh --shared   fills the shared directory, and leaves this checkout as it is
# The shared directory is ${XDG_CACHE_HOME:-~/.cache}/dafny_dart/toolchain, a directory for each version.
#   .tools/dafny     Dafny 4.11.0 release (ships its own Z3)
#   .tools/dotnet    .NET 8 SDK, pinned by version and checksum below
#   .tools/dart-sdk  Dart SDK. This is the one place its version is written.
set -euo pipefail
mode=checkout
if [ "$#" -eq 1 ] && [ "$1" = --shared ]; then mode=shared
elif [ "$#" -ne 0 ]; then echo "usage: tool/bootstrap.sh [--shared]" >&2; exit 64
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tools="$root/.tools"
dafny_version=4.11.0
dotnet_version=8.0.428
dart_version=3.14.5

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    asset="dafny-$dafny_version-arm64-macos-13.zip"
    sha=c90c75e7d5db9c6ccbb7127840dfe43f0ac938b039a7ebed146d8ead383a572f
    dotnet_asset="dotnet-sdk-$dotnet_version-osx-arm64.tar.gz"
    dotnet_sha=c2930ce6363417165142e5610992df1430b1cf93f4b5ac31027da611a6bc089a73e7062eed0200be3e4a32db893a92c86fc27816a53521e5b041aafba0aa1215
    dart_asset=dartsdk-macos-arm64-release.zip
    dart_sha=d2d889b38065b497a713ec766c88c73e2f057a3f47b0217b003e3aadcecbb57f ;;
  Darwin-x86_64)
    asset="dafny-$dafny_version-x64-macos-13.zip"
    sha=5fc0de946c5b2fad33f16bd22a5b06f4fd0dfa7f6d770284237e3f1f3ca9f73d
    dotnet_asset="dotnet-sdk-$dotnet_version-osx-x64.tar.gz"
    dotnet_sha=273bfca1f5b5019d4dbec47dce3543ebe825510934e2fb86f5433ca32e0690a824261d1e561a9d3140b8f806048dc1a280c979058de0a966c1acc672abf7c0bb
    dart_asset=dartsdk-macos-x64-release.zip
    dart_sha=3a5bac17aa214cbfa33a0a8ece6152c81a17c39ecb92e1c783c852f6f66fde3c ;;
  Linux-x86_64)
    asset="dafny-$dafny_version-x64-ubuntu-22.04.zip"
    sha=a46a9ff7cdd720f7955854c78e95df13f4cfe6b80691b05f8654fe19e8267179
    dotnet_asset="dotnet-sdk-$dotnet_version-linux-x64.tar.gz"
    dotnet_sha=33212bb99a2bf003973d41106c7e8fe94208a12958ff601d4a476be379403c85a7dc9183a6ec64dfb44ded7102965be09f35add1758e68e9251bae7891d7b7bf
    dart_asset=dartsdk-linux-x64-release.zip
    dart_sha=a3adc63537fd9b84a3cc53bd3efff002f9360afb73ca9da6c43e1295e1b1051c ;;
  *) echo "bootstrap: no pinned Dafny, .NET and Dart releases for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

sha256() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
sha512() { if command -v sha512sum >/dev/null; then sha512sum "$1" | cut -d' ' -f1; else shasum -a 512 "$1" | cut -d' ' -f1; fi; }

shared="${XDG_CACHE_HOME:-$HOME/.cache}/dafny_dart/toolchain"

# Downloads an archive and checks it: download <asset> <url> <sha256|sha512> <expected> <directory>
download() {
  local asset="$1" url="$2" algorithm="$3" expected="$4" into="$5" got
  curl -fsSL -o "$into/$asset" "$url"
  got="$("$algorithm" "$into/$asset")"
  if [ "$got" != "$expected" ]; then
    rm -f "$into/$asset"
    echo "bootstrap: $asset has $algorithm $got, expected $expected" >&2
    exit 1
  fi
}
# Downloads a zip, checks it and unpacks it: fetch_zip <asset> <url> <sha256> <directory>
fetch_zip() {
  download "$1" "$2" sha256 "$3" "$4"
  unzip -q "$4/$1" -d "$4"
  rm "$4/$1"
}
# A downloaded release is quarantined on macOS; clear it so its programs can run.
unquarantine() { if [ "$(uname -s)" = Darwin ]; then xattr -dr com.apple.quarantine "$1" 2>/dev/null || true; fi; }

# Each puts its tool at <directory>/<name>, where <name> is dafny, dotnet or dart-sdk.
fetch_dafny() {
  fetch_zip "$asset" "https://github.com/dafny-lang/dafny/releases/download/v$dafny_version/$asset" "$sha" "$1"
}
fetch_dotnet() {
  download "$dotnet_asset" "https://builds.dotnet.microsoft.com/dotnet/Sdk/$dotnet_version/$dotnet_asset" \
    sha512 "$dotnet_sha" "$1"
  # The archive has no top directory of its own.
  mkdir "$1/dotnet"
  tar -xzf "$1/$dotnet_asset" -C "$1/dotnet"
  rm "$1/$dotnet_asset"
}
fetch_dart_sdk() {
  fetch_zip "$dart_asset" \
    "https://storage.googleapis.com/dart-archive/channels/stable/release/$dart_version/sdk/$dart_asset" "$dart_sha" "$1"
}

# The name of a tool's copy in the shared directory. The version is in it, so another one never matches.
shared_name() {
  case "$1" in
    dafny) echo "dafny-$dafny_version" ;;
    dotnet) echo "dotnet-$dotnet_version" ;;
    dart-sdk) echo "dart-sdk-$dart_version" ;;
  esac
}
# Whether <directory> holds the tool <name>: holds <name> <directory>
holds() {
  case "$1" in
    dafny) [ -x "$2/dafny" ] ;;
    # The version too, not just the binary: a raised pin replaces the .NET or Dart SDK that is there.
    dotnet) [ -x "$2/dotnet" ] && [ -d "$2/sdk/$dotnet_version" ] ;;
    dart-sdk) [ -x "$2/bin/dart" ] && [ "$(cat "$2/version" 2>/dev/null)" = "$dart_version" ] ;;
  esac
}
# Downloads a tool in a directory of its own and moves it to <target> whole: install_tool <name> <target>
install_tool() {
  local name="$1" target="$2"
  mkdir -p "$(dirname "$target")"
  partial="$(mktemp -d "$(dirname "$target")/.partial.XXXXXX")"
  "fetch_${name//-/_}" "$partial"
  unquarantine "$partial/$name"
  rm -rf "$target"
  mv "$partial/$name" "$target"
  rm -rf "$partial"
}
partial=""
trap 'if [ -n "$partial" ]; then rm -rf "$partial"; fi' EXIT

for name in dafny dotnet dart-sdk; do
  copy="$shared/$(shared_name "$name")"
  if [ "$mode" = shared ]; then
    holds "$name" "$copy" || install_tool "$name" "$copy"
    continue
  fi
  at="$tools/$name"
  # Only the link is removed: what it leads to is shared.
  if [ -L "$at" ] && { [ "$(readlink "$at")" != "$copy" ] || ! holds "$name" "$at"; }; then rm "$at"; fi
  if holds "$name" "$at"; then continue; fi
  if holds "$name" "$copy"; then
    mkdir -p "$tools"
    rm -rf "$at"
    ln -s "$copy" "$at"
  else
    install_tool "$name" "$at"
  fi
done
if [ "$mode" = shared ]; then echo "bootstrap: the shared toolchain is in $shared"; exit; fi

. "$root/tool/env.sh"
dart --version
dotnet --version
dafny --version
