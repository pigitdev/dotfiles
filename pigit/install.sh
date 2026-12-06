#!/bin/sh
# Installs PiGit's current build from pigit.dev:
#
#     curl -fsSL https://pigit.dev/install.sh | sh
#
# Linux on x86_64: pigit in ~/.local/bin, with its launcher and icons under
# ~/.local/share. macOS on Apple silicon: PiGit.app in /Applications, or in
# ~/Applications when /Applications cannot be written, and pigit in ~/.local/bin.
# Each download is checked against its published SHA-256 before anything is
# installed. Running it again installs the current build over the last one.
#
# PIGIT_INSTALL_DIR sets where pigit goes, PIGIT_DOWNLOAD where builds come from.
set -eu

download=${PIGIT_DOWNLOAD:-https://pigit.dev/download}
bin_dir=${PIGIT_INSTALL_DIR:-${HOME:?HOME is not set}/.local/bin}

say() { printf '%s\n' "$*"; }
fail() {
    printf 'PiGit was not installed: %s\n' "$*" >&2
    exit 1
}

command -v curl >/dev/null 2>&1 || fail "curl is needed to download it."
fetch() { curl -fsSL --retry 2 -o "$2" "$1"; }

work=$(mktemp -d "${TMPDIR:-/tmp}/pigit-install.XXXXXX")
trap 'rm -rf -- "$work"' EXIT HUP INT TERM

fetch "$download/latest.json" "$work/latest.json" || fail "$download/latest.json could not be read."
# latest.json holds one field to a line: "name": "value",
field() { sed -n "s/^ *\"$1\": *\"\([^\"]*\)\".*/\1/p" "$work/latest.json" | head -n 1; }
version=$(field version)
ends=$(field ends)
[ -n "$version" ] || fail "$download/latest.json names no build."

case "$(uname -s)/$(uname -m)" in
    Linux/x86_64 | Linux/amd64) platform=linux ;;
    Darwin/arm64) platform=macos ;;
    Linux/*) fail "PiGit is built for Linux on x86_64; this machine is $(uname -m)." ;;
    Darwin/*) fail "PiGit is built for Macs with Apple silicon; this Mac is $(uname -m)." ;;
    *) fail "PiGit is built for Linux and macOS; this is $(uname -s)." ;;
esac
if [ "$platform" = linux ]; then
    # the Linux build links glibc 2.35, as Ubuntu 22.04 has it
    glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | sed -n 's/^glibc //p')
    [ -n "$glibc" ] || fail "PiGit needs the GNU C library, 2.35 or newer, which this system does not use."
    major=${glibc%%.*}
    minor=${glibc#*.}
    minor=${minor%%.*}
    if [ "$major" -lt 2 ] || { [ "$major" -eq 2 ] && [ "$minor" -lt 35 ]; }; then
        fail "PiGit needs glibc 2.35 or newer, as in Ubuntu 22.04, Debian 12 or Fedora 36; this system has $glibc."
    fi
    command -v xz >/dev/null 2>&1 || fail "xz is needed to unpack the download; install xz-utils or xz."
fi
path=$(field "$platform")
[ -n "$path" ] || fail "PiGit $version has no $platform build yet."
file=$work/${path##*/}

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum -- "$1" | cut -d ' ' -f 1
    else
        shasum -a 256 -- "$1" | cut -d ' ' -f 1
    fi
}

say "Downloading PiGit $version"
fetch "$download/$path" "$file" || fail "$download/$path could not be downloaded."
fetch "$download/$path.sha256" "$work/sum" || fail "$download/$path.sha256 could not be downloaded."
expected=$(cut -d ' ' -f 1 "$work/sum")
[ -n "$expected" ] && [ "$(sha256 "$file")" = "$expected" ] ||
    fail "the download does not match its published SHA-256."

mkdir -p -- "$bin_dir"
bin_dir=$(CDPATH='' cd -- "$bin_dir" && pwd -P)

# Replaces $2 with $1 by a rename, so a running pigit keeps its old file.
place() {
    temporary=$(mktemp "$(dirname -- "$2")/.pigit.XXXXXX")
    cp -- "$1" "$temporary"
    chmod "$3" -- "$temporary"
    mv -f -- "$temporary" "$2"
}

install_linux() {
    mkdir -- "$work/unpacked"
    tar -xJf "$file" -C "$work/unpacked" || fail "the download could not be unpacked."
    executable=$(find "$work/unpacked" -type f -name pigit | head -n 1)
    [ -n "$executable" ] || fail "the download holds no pigit."
    place "$executable" "$bin_dir/pigit" 755
    say "Installed pigit at $bin_dir/pigit"
    # the launcher names the executable by its full path: a desktop session's
    # PATH often lacks ~/.local/bin
    entry=$(find "$work/unpacked" -type f -name pigit.desktop | head -n 1)
    [ -n "$entry" ] || return 0
    case $bin_dir in
        *[\"\`\$\\]*)
            say "The launcher was left out: $bin_dir holds a quote, a backtick, a dollar sign or a backslash."
            return 0
            ;;
    esac
    share=${XDG_DATA_HOME:-$HOME/.local/share}
    mkdir -p -- "$share/applications"
    while IFS= read -r line || [ -n "$line" ]; do
        case $line in
            Exec=pigit*)
                printf 'Exec="%s"%s\n' "$bin_dir/pigit" "${line#Exec=pigit}"
                printf 'TryExec=%s\n' "$bin_dir/pigit"
                ;;
            *) printf '%s\n' "$line" ;;
        esac
    done <"$entry" >"$work/pigit.desktop"
    place "$work/pigit.desktop" "$share/applications/pigit.desktop" 644
    for size in 16 32 48 64 128 256 512; do
        icon=$(find "$work/unpacked" -type f -name "pigit-$size.png" | head -n 1)
        [ -n "$icon" ] || continue
        mkdir -p -- "$share/icons/hicolor/${size}x$size/apps"
        place "$icon" "$share/icons/hicolor/${size}x$size/apps/pigit.png" 644
    done
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$share/applications" 2>/dev/null || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache --force --ignore-theme-index "$share/icons/hicolor" 2>/dev/null || true
    fi
    say "Installed the launcher at $share/applications/pigit.desktop"
}

install_macos() {
    apps=/Applications
    [ -w "$apps" ] || apps=$HOME/Applications
    mkdir -p -- "$apps"
    mkdir -- "$work/image"
    hdiutil attach -nobrowse -readonly -quiet -mountpoint "$work/image" "$file" ||
        fail "the disk image could not be opened."
    if [ ! -d "$work/image/PiGit.app" ]; then
        hdiutil detach -quiet "$work/image" || true
        fail "the disk image holds no PiGit.app."
    fi
    rm -rf -- "$apps/PiGit.app.new"
    copied=0
    cp -R "$work/image/PiGit.app" "$apps/PiGit.app.new" && copied=1
    hdiutil detach -quiet "$work/image" || true
    [ "$copied" = 1 ] || fail "PiGit.app could not be copied to $apps."
    rm -rf -- "$apps/PiGit.app"
    mv -- "$apps/PiGit.app.new" "$apps/PiGit.app"
    ln -sf -- "$apps/PiGit.app/Contents/MacOS/pigit" "$bin_dir/pigit"
    say "Installed PiGit.app in $apps"
    say "Linked pigit at $bin_dir/pigit"
}

case $platform in
    linux) install_linux ;;
    macos) install_macos ;;
esac

case :${PATH:-}: in
    *:"$bin_dir":*) ;;
    *) say "Add $bin_dir to PATH to run pigit from a shell." ;;
esac
if [ -n "$ends" ]; then
    say "PiGit $version is an early access build. It stops opening on $ends; install the next one with this script."
fi
