#!/bin/bash

# Read JSON input from stdin
input=$(cat)

# Simple JSON extraction using python3 (available on macOS)
extract() {
    echo "$input" | python3 -c "
import sys, json
data = json.load(sys.stdin)
keys = '$1'.split('.')
val = data
for k in keys:
    if isinstance(val, dict) and k in val:
        val = val[k]
    else:
        val = '$2'
        break
print(val)
" 2>/dev/null
}

current_dir=$(extract "workspace.current_dir" "")
model=$(extract "model.display_name" "unknown")
context_used=$(extract "context.used" "0")
context_total=$(extract "context.total" "1")

# --- Git repo:branch ---
git_part=""
if [ -n "$current_dir" ] && git -C "$current_dir" rev-parse --git-dir > /dev/null 2>&1; then
    repo=$(basename "$(git -C "$current_dir" --no-optional-locks rev-parse --show-toplevel 2>/dev/null)")
    branch=$(git -C "$current_dir" --no-optional-locks branch --show-current 2>/dev/null)
    [ -z "$branch" ] && branch=$(git -C "$current_dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
    if [ -n "$repo" ] && [ -n "$branch" ]; then
        git_part=$(printf "\033[1;36m%s\033[0m:\033[1;35m%s\033[0m" "$repo" "$branch")
    fi
else
    git_part=$(printf "\033[2mno repo\033[0m")
fi

# --- Model ---
model_part=$(printf "\033[1;33m%s\033[0m" "$model")

# --- Context % bar ---
if [ "$context_total" -gt 0 ] 2>/dev/null; then
    pct=$((context_used * 100 / context_total))
else
    pct=0
fi

bar_width=10
filled=$((pct * bar_width / 100))
empty=$((bar_width - filled))

bar=""
for ((i=0; i<filled; i++)); do bar="${bar}#"; done
for ((i=0; i<empty; i++)); do bar="${bar}-"; done

if [ "$pct" -lt 50 ]; then
    color="\033[1;32m"  # green
elif [ "$pct" -lt 80 ]; then
    color="\033[1;33m"  # yellow
else
    color="\033[1;31m"  # red
fi

context_part=$(printf "${color}[%s] %d%%\033[0m" "$bar" "$pct")

# --- Combine ---
printf "%s | %s | %s" "$git_part" "$model_part" "$context_part"
