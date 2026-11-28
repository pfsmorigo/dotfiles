#!/usr/bin/env bash
# Add/edit/clear a text label on the active workspace, e.g. "2" -> "Ⅱ backport".
# Uses Roman numerals (Ⅰ, Ⅱ, Ⅲ... Ⅹ) for standard workspaces, followed by spacing
# and the label styled in a smaller font using Pango markup.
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

# Roman numerals mapping for standard numeric workspaces
romans=(⓪ Ⅰ Ⅱ Ⅲ Ⅳ Ⅴ Ⅵ Ⅶ Ⅷ Ⅸ Ⅹ Ⅺ Ⅻ)
filled=(⓿ ❶ ❷ ❸ ❹ ❺ ❻ ❼ ❽ ❾ ❿ ⓫ ⓬ ⓭ ⓮ ⓯ ⓰ ⓱ ⓲ ⓳ ⓴)
open_circled=(⓪ ① ② ③ ④ ⑤ ⑥ ⑦ ⑧ ⑨ ⑩ ⑪ ⑫ ⑬ ⑭ ⑮ ⑯ ⑰ ⑱ ⑲ ⑳)

symbol="$base"
sym_filled=""
sym_open=""
if [[ "$base" =~ ^[0-9]+$ ]]; then
    [ "$base" -ge 1 ] && [ "$base" -le 12 ] && symbol="${romans[$base]}"
    [ "$base" -ge 0 ] && [ "$base" -le 20 ] && sym_filled="${filled[$base]}"
    [ "$base" -ge 0 ] && [ "$base" -le 20 ] && sym_open="${open_circled[$base]}"
fi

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
if [[ "$name" == "$symbol "* ]]; then
    current="${name#"$symbol"}"
elif [ -n "$sym_filled" ] && [[ "$name" == "$sym_filled "* ]]; then
    current="${name#"$sym_filled"}"
elif [ -n "$sym_open" ] && [[ "$name" == "$sym_open "* ]]; then
    current="${name#"$sym_open"}"
elif [[ "$name" == "$base "* ]]; then
    current="${name#"$base"}"
elif [ "$name" = "$base" ] || [ "$name" = "$symbol" ] || [ "$name" = "$sym_filled" ] || [ "$name" = "$sym_open" ]; then
    current=""
elif [[ "$name" == *" $marker" ]]; then
    current="${name%" $marker"}"
else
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

text=$(rofi -dmenu -p "$symbol" -filter "$current" -lines 0 </dev/null) || exit 0

# Trim surrounding whitespace
text="${text#"${text%%[![:space:]]*}"}"
text="${text%"${text##*[![:space:]]}"}"

if [ -z "$text" ]; then
    hyprctl dispatch renameworkspace "$id" "$symbol"
else
    # Format label: user casing, small font, without background
    tag="$text"
    tag_escaped="${tag//&/'&amp;'}"
    tag_escaped="${tag_escaped//</'&lt;'}"
    tag_escaped="${tag_escaped//>/'&gt;'}"
    tag_escaped="${tag_escaped//\"/'&quot;'}"
    tag_escaped="${tag_escaped//\'/'&apos;'}"
    label="<span size=\"$TAG_SIZE\" weight=\"bold\">${tag_escaped}</span>"
    hyprctl dispatch renameworkspace "$id" "$symbol $label"
fi
