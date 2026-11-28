#!/usr/bin/env bash
# Add/edit/clear a text label on the active workspace, e.g. "2" -> "backport ²".
# Empty input resets the workspace to its base name (id or workspace-rule defaultName).
# Esc cancels without changes.

ws_json=$(hyprctl activeworkspace -j)
id=$(jq -r '.id' <<<"$ws_json")
name=$(jq -r '.name' <<<"$ws_json")

# Special workspaces have negative ids; leave them alone
[ "$id" -lt 1 ] && exit 0

# Base name: defaultName from workspace rules if present, otherwise the id
base=$(hyprctl workspacerules -j | jq -r --arg id "$id" \
    '[.[] | select(.workspaceString == $id) | .defaultName // empty] | first // empty')
[ -z "$base" ] && base="$id"

# Marker used when labelled (appended after the text): numeric bases become superscript ("2" -> "²"),
# non-numeric bases (e.g. emoji defaultName) are kept as-is
if [[ "$base" =~ ^[0-9]+$ ]]; then
    sup=(⁰ ¹ ² ³ ⁴ ⁵ ⁶ ⁷ ⁸ ⁹)
    marker=""
    for ((i = 0; i < ${#base}; i++)); do
        marker+="${sup[${base:i:1}]}"
    done
else
    marker="$base"
fi

# Current label (if any), used to prefill the prompt
current=""
[[ "$name" == *" $marker" ]] && current="${name%" $marker"}"

text=$(rofi -dmenu -p "$base" -filter "$current" -lines 0 </dev/null) || exit 0

# Trim surrounding whitespace
text="${text#"${text%%[![:space:]]*}"}"
text="${text%"${text##*[![:space:]]}"}"

if [ -z "$text" ]; then
    hyprctl dispatch renameworkspace "$id" "$base"
else
    hyprctl dispatch renameworkspace "$id" "$text $marker"
fi
