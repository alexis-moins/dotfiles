#!/bin/bash
# Claude Code status line: model name, context % remaining/used, credit (rate limit) usage

input=$(cat)

model=$(echo "$input" | jq -r '.model.display_name')

effort=$(echo "$input" | jq -r '.effort.level // empty')

used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$used" ]; then
  ctx=$(printf "%.0f%%" "$used")
else
  ctx="n/a"
fi

format_remaining() {
  local resets_at="$1"
  [ -z "$resets_at" ] && return
  local now delta
  now=$(date +%s)
  delta=$((resets_at - now))
  [ "$delta" -le 0 ] && return
  local days hours mins
  days=$((delta / 86400))
  hours=$(((delta % 86400) / 3600))
  mins=$(((delta % 3600) / 60))
  if [ "$days" -ge 1 ]; then
    printf '%dj %dh' "$days" "$hours"
  elif [ "$hours" -ge 1 ]; then
    printf '%dh%dm' "$hours" "$mins"
  else
    printf '%dm' "$mins"
  fi
}

LABEL_FG='6'   # palette 6  = #ea9a97
PAREN_FG='4'   # palette 4  = #9ccfd8
RESET_FG='8'   # palette 8  = #6e6a86

# Builds "<nom> (<detail>)" with the name in the model color and the
# parenthesised part colored separately.
# Must be called after BUBBLE_BG is defined (used to restore the bubble background).
labeled_content() {
  local label="$1" detail="$2"
  printf '\033[38;5;%sm%s\033[0m\033[48;5;%sm \033[38;5;%sm(%s)\033[0m\033[48;5;%sm' \
    "$LABEL_FG" "$label" "$BUBBLE_BG" "$PAREN_FG" "$detail" "$BUBBLE_BG"
}

# Builds the "<nom> (<pct>%) [<temps restant>]" content for one rate limit;
# the bracketed reset delay gets its own, dimmer color.
limit_content() {
  local label="$1" pct="$2" reset="$3"
  [ -z "$pct" ] && return
  local left content
  content=$(labeled_content "$label" "$(printf '%.0f%%' "$pct")")
  left=$(format_remaining "$reset")
  if [ -n "$left" ]; then
    content="$content $(printf '\033[38;5;%sm[%s]\033[0m\033[48;5;%sm' \
      "$RESET_FG" "$left" "$BUBBLE_BG")"
  fi
  printf '%s' "$content"
}

BUBBLE_BG='0'  # palette 0  = fond du terminal

# Un bloc : le contenu entouré d'une espace, sans caractères de bulle.
bubble() {
  local content="$1"
  local fg="$2"
  printf '\033[48;5;%sm\033[38;5;%sm %s \033[0m' "$BUBBLE_BG" "$fg" "$content"
}

# Same as bubble(), but content is passed pre-colored (with embedded ANSI codes,
# already resolved to real escape bytes); the content is printed as-is.
bubble_raw() {
  local content="$1"
  printf '\033[48;5;%sm %s \033[0m' "$BUBBLE_BG" "$content"
}

MODEL_FG='6'   # palette 6  = #ea9a97
EFFORT_FG='4'  # palette 4  = #9ccfd8
model_content=$(printf '\033[38;5;%sm%s\033[0m\033[48;5;%sm' "$MODEL_FG" "$model" "$BUBBLE_BG")
if [ -n "$effort" ]; then
  effort_content=$(printf '\033[38;5;%sm(%s)\033[0m\033[48;5;%sm' "$EFFORT_FG" "$effort" "$BUBBLE_BG")
  model_content="$model_content $effort_content"
fi

five=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
week=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
week_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

# Dossier courant de la session, avec ~ pour le dossier personnel.
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -z "$cwd" ] && cwd=$PWD
case "$cwd" in
  "$HOME") cwd='~' ;;
  "$HOME"/*) cwd="~${cwd#"$HOME"}" ;;
esac
CWD_FG='7'     # palette 7  = texte du terminal

line=$(printf '%s %s %s' "$(bubble "$cwd" "$CWD_FG")" "$(bubble_raw "$model_content")" "$(bubble_raw "$(labeled_content 'Contexte' "$ctx")")")

five_content=$(limit_content '5h' "$five" "$five_reset")
[ -n "$five_content" ] && line="$line $(bubble_raw "$five_content")"

week_content=$(limit_content '7d' "$week" "$week_reset")
[ -n "$week_content" ] && line="$line $(bubble_raw "$week_content")"

if [ -z "$five_content" ] && [ -z "$week_content" ]; then
  line="$line $(bubble 'Credit: n/a' "$RESET_FG")"
fi

# Right-align: Claude Code exports COLUMNS with the terminal width (it captures
# our stdout, so tput cannot see the real size). Pad on the left with the
# difference between the terminal width and the visible (ANSI-stripped) length.
# jq counts codepoints, so the width stays correct regardless of the locale
# bash happens to run under (${#var} would count bytes without a UTF-8 locale).
width=$(printf '%s' "$line" | sed $'s/\033\[[0-9;]*m//g' | jq -Rrs 'length')
# Sans COLUMNS, on demande la largeur au terminal de contrôle, s'il y en a un.
if [ -z "$COLUMNS" ]; then
  COLUMNS=$( (stty size </dev/tty) 2>/dev/null | cut -d' ' -f2)
fi
pad=0
if [ -n "$COLUMNS" ] && [ "$COLUMNS" -gt "$((width + 1))" ]; then
  pad=$((COLUMNS - width - 1))
fi

# Claude Code retire les espaces en tête de ligne : on commence par un code
# ANSI invisible (reset) pour que le remplissage soit conservé.
printf '\033[0m%*s%s\n' "$pad" '' "$line"
