#!/usr/bin/env bash
# Add/edit/clear a text label on the active workspace, e.g. "2" -> "2  backport".
# Places the normal workspace number on the left with extra spacing and styles the label
# in a smaller font using Pango markup.
# Empty input resets the workspace to its base name (id or workspace-rule defaultName).
# Esc cancels without changes.

TAG_SIZE="${TAG_SIZE:-small}"

ws_json=$(hyprctl activeworkspace -j)
id=$(jq -r '.id' <<<"$ws_json")
name=$(jq -r '.name' <<<"$ws_json")

# Special workspaces have negative ids; leave them alone
[ "$id" -lt 1 ] && exit 0

# Base name: defaultName from workspace rules if present, otherwise the id
base=$(hyprctl workspacerules -j | jq -r --arg id "$id" \
    '[.[] | select(.workspaceString == $id) | .defaultName // empty] | first // empty')
[ -z "$base" ] && base="$id"

# Backward-compatibility marker (e.g. superscript digits) in case workspace was previously labelled with legacy script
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
if [[ "$name" == "$base "* ]]; then
    current="${name#"$base"}"
elif [[ "$name" == *" $marker" ]]; then
    current="${name%" $marker"}"
elif [ "$name" != "$base" ]; then
    current="$name"
fi

# Strip any XML/Pango tags if present
if [[ "$current" == *"<"*">"* ]]; then
    current=$(sed -E 's/<[^>]+>//g' <<<"$current")
fi

# Trim surrounding whitespace
current="${current#"${current%%[![:space:]]*}"}"
current="${current%"${current##*[![:space:]]}"}"

# Unescape Pango entities for the prompt
current="${current//&lt;/<}"
current="${current//&gt;/>}"
current="${current//&quot;/\"}"
current="${current//&apos;/\'}"
current="${current//&amp;/'&'}"

text=$(rofi -dmenu -p "$base" -filter "$current" -lines 0 </dev/null) || exit 0

# Trim surrounding whitespace
text="${text#"${text%%[![:space:]]*}"}"
text="${text%"${text##*[![:space:]]}"}"

if [ -z "$text" ]; then
    hyprctl dispatch renameworkspace "$id" "$base"
else
    # Format label: user casing, small font, without background
    tag="$text"
    tag_escaped="${tag//&/'&amp;'}"
    tag_escaped="${tag_escaped//</'&lt;'}"
    tag_escaped="${tag_escaped//>/'&gt;'}"
    tag_escaped="${tag_escaped//\"/'&quot;'}"
    tag_escaped="${tag_escaped//\'/'&apos;'}"
    label="<span size=\"$TAG_SIZE\" weight=\"bold\">${tag_escaped}</span>"
    hyprctl dispatch renameworkspace "$id" "$base  $label"
fi
