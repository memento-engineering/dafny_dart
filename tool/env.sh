# Source this to put the pinned toolchain on PATH: `. tool/env.sh`
_dd_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
export DAFNY_DART_ROOT="$_dd_root"
export DOTNET_ROOT="$_dd_root/.tools/dotnet"
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1
export PATH="$_dd_root/.tools/dart-sdk/bin:$_dd_root/.tools/dotnet:$_dd_root/.tools/dafny:$PATH"
# The .NET CLI stops where it cannot write to its home, as in a sandbox. It then gets a directory of its own.
if [ -z "${DOTNET_CLI_HOME:-}" ] && [ ! -w "$HOME" ]; then
  export DOTNET_CLI_HOME="${TMPDIR:-/tmp}/dafny_dart-dotnet-$(id -u)"
  export NUGET_PACKAGES="$DOTNET_CLI_HOME/packages"
  mkdir -p "$NUGET_PACKAGES"
fi
unset _dd_root
