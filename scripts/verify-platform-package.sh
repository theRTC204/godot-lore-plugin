#!/usr/bin/env bash
# Verifies that a godot-lore-plugin platform directory (staged build output,
# or an assembled release package's per-platform subfolder) contains the
# expected files: the plugin's own build output and Lore's native shared
# library. Filename-agnostic on both counts, since a single-arch macOS build
# isn't named the same as the universal release artifact, and the Lore
# library's filename differs per platform (lore.dll / liblore.so /
# liblore.dylib).
#
# Usage: verify-platform-package.sh <platform_dir>
set -euo pipefail

platform_dir="$1"

test -n "$(find "$platform_dir" -maxdepth 1 -iname 'godot-lore-plugin*' -print -quit)"
test -n "$(find "$platform_dir" -maxdepth 1 \( -iname 'lore.dll' -o -iname 'liblore.*' \) -print -quit)"

# Lore's own build.rs embeds the soname (Linux) / install name (macOS) that
# lets consumers resolve liblore via RPATH rather than a baked-in path (the
# Linux/macOS load failure fixed in #10). Check it survived the build, and on
# macOS the lipo merge of the per-arch builds.
if [ -f "$platform_dir/liblore.so" ]; then
  soname="$(readelf -d "$platform_dir/liblore.so" | sed -n 's/.*(SONAME).*\[\(.*\)\]/\1/p')"
  if [ "$soname" != "liblore.so" ]; then
    echo "liblore.so SONAME is '$soname', expected 'liblore.so'" >&2
    exit 1
  fi
fi
if [ -f "$platform_dir/liblore.dylib" ]; then
  install_name="$(otool -D "$platform_dir/liblore.dylib" | tail -n 1)"
  if [ "$install_name" != "@rpath/liblore.dylib" ]; then
    echo "liblore.dylib install name is '$install_name', expected '@rpath/liblore.dylib'" >&2
    exit 1
  fi
fi
