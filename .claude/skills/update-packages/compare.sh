#!/usr/bin/env bash
# Compares what is installed on this machine with .chezmoidata/packages.yaml.
# Prints sections of package names; it changes nothing.
set -euo pipefail

command -v brew >/dev/null || { echo "brew not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }

os=$(uname -s)
data=$(chezmoi data --format=json)
pkgs() { jq -r "$1 // [] | .[]" <<<"$data" | sort -u; }

section() { # title, then lines on stdin
    local body
    body=$(cat)
    [[ -n $body ]] || body="(none)"
    printf '== %s\n%s\n\n' "$1" "$body"
}

shared=$(pkgs '.packages.shared.brews')
if [[ $os == Darwin ]]; then
    tracked_brews=$(printf '%s\n%s\n' "$shared" "$(pkgs '.packages.darwin.brews')" | sort -u)
else
    tracked_brews=$shared
fi

on_request=$(brew leaves --installed-on-request | sort -u)
all_formulae=$(brew list --formula --full-name -1 | sort -u)

echo "OS: $os"
echo

comm -23 <(echo "$on_request") <(echo "$tracked_brews") | section "Formulae installed on request but not tracked"
comm -23 <(echo "$tracked_brews") <(echo "$all_formulae") | section "Tracked formulae that are not installed"
comm -12 <(echo "$tracked_brews") <(comm -23 <(echo "$all_formulae") <(echo "$on_request")) \
    | section "Tracked formulae installed only as a dependency (keep tracked, or autoremove may take them)"

if [[ $os == Darwin ]]; then
    tracked_casks=$(pkgs '.packages.darwin.casks')
    casks=$(brew list --cask --full-name -1 | sort -u)
    comm -23 <(echo "$casks") <(echo "$tracked_casks") | section "Casks installed but not tracked"
    comm -23 <(echo "$tracked_casks") <(echo "$casks") | section "Tracked casks that are not installed"

    if command -v mas >/dev/null; then
        # "id name" lines; names can contain spaces
        installed_mas=$(mas list | sed -E 's/^ *([0-9]+) +(.*[^ ]) +\(.*\)$/\1 \2/' | sort -u)
        tracked_mas=$(jq -r '(.packages.darwin.mas // []) + (.packages.darwin.safari_extensions // []) | .[] | "\(.id) \(.name)"' <<<"$data" | sort -u)
        comm -23 <(cut -d' ' -f1 <<<"$installed_mas" | sort -u) <(cut -d' ' -f1 <<<"$tracked_mas" | sort -u) \
            | join - <(echo "$installed_mas") | section "App Store apps installed but not tracked (id name)"
        comm -23 <(cut -d' ' -f1 <<<"$tracked_mas" | sort -u) <(cut -d' ' -f1 <<<"$installed_mas" | sort -u) \
            | join - <(echo "$tracked_mas") | section "Tracked App Store apps that are not installed (id name)"
    fi
fi

running=$(brew services list 2>/dev/null | awk 'NR > 1 && $2 == "started" { print $1 }')
section "Running brew services" <<<"$running"
