# Helpers for driving a terminal app through tmux (tmux 3.0+).
# Source this file from bash or zsh using its absolute path:
#   SKILL_DIR=/path/to/bitefoundry-dogfood
#   . "$SKILL_DIR/scripts/tui.sh"

# run_fresh <home> <command> [args...]
# Runs a command with an empty home and none of the caller's environment
# (no API keys from the shell), keeping PATH, TERM and a UTF-8 locale.
run_fresh() {
  local home=$1; shift
  mkdir -p "$home"
  env -i PATH="$PATH" TERM=xterm-256color LANG="${LANG:-en_US.UTF-8}" \
    HOME="$home" XDG_CONFIG_HOME="$home/.config" XDG_DATA_HOME="$home/.local/share" \
    XDG_CACHE_HOME="$home/.cache" "$@"
}

# tui_start <session> <cols> <rows> <home> "<command>"
# Starts the command in a fixed-size window with run_fresh's environment.
# When the app exits, "[exit N]" is printed and the window stays open.
tui_start() {
  local s=$1 cols=$2 rows=$3 home=$4 cmd=$5
  tmux kill-session -t "$s" 2>/dev/null || true
  mkdir -p "$home"
  tmux new-session -d -s "$s" -x "$cols" -y "$rows" -- \
    env -i PATH="$PATH" TERM=xterm-256color LANG="${LANG:-en_US.UTF-8}" \
    HOME="$home" XDG_CONFIG_HOME="$home/.config" XDG_DATA_HOME="$home/.local/share" \
    XDG_CACHE_HOME="$home/.cache" \
    sh -c 'sh -c "$1"; printf "\n[exit %d]\n" $?; sleep 3600' _ "$cmd"
}

# tui_start_real <session> <cols> <rows> "<command>"
# Starts the command in the caller's real HOME (for already-signed-in test accounts).
# Only use when the brief authorizes testing an existing signed-in test workspace.
tui_start_real() {
  local s=$1 cols=$2 rows=$3 cmd=$4
  tmux kill-session -t "$s" 2>/dev/null || true
  tmux new-session -d -s "$s" -x "$cols" -y "$rows" -- \
    sh -c 'sh -c "$1"; printf "\n[exit %d]\n" $?; sleep 3600' _ "$cmd"
}

# tui_send <session> "<text>"   types text literally (a newline presses Enter)
tui_send() { tmux send-keys -t "$1" -l -- "$2"; }

# tui_paste <session> "<text>"  pastes text the way a terminal paste does (bracketed paste)
tui_paste() { tmux set-buffer -b dogfood -- "$2" && tmux paste-buffer -p -d -b dogfood -t "$1"; }

# tui_key <session> <key>...    e.g. Enter Escape C-c Down Tab F1
tui_key() { local s=$1; shift; tmux send-keys -t "$s" "$@"; }

# tui_click <session> <col> <row>   sends SGR 1006 left-button press + release (1-based coords)
tui_click() {
  local s=$1 col=$2 row=$3
  tmux send-keys -t "$s" -l -- "$(printf '\033[<0;%d;%dM\033[<0;%d;%dm' "$col" "$row" "$col" "$row")"
}

# tui_wheel <session> <up|down> <col> <row> [count=1]   sends SGR 1006 mouse wheel events (1-based coords)
tui_wheel() {
  local s=$1 dir=$2 col=$3 row=$4 count=${5:-1} btn=65 i
  [ "$dir" = "up" ] && btn=64
  for (( i = 0; i < count; i++ )); do
    tmux send-keys -t "$s" -l -- "$(printf '\033[<%d;%d;%dM' "$btn" "$col" "$row")"
  done
}

# tui_drag <session> <c1> <r1> <c2> <r2> [steps=4]   SGR 1006 left-button drag (1-based coords)
tui_drag() {
  local s=$1 c1=$2 r1=$3 c2=$4 r2=$5 steps=${6:-4} i col row
  [ "$steps" -lt 1 ] && steps=1
  tmux send-keys -t "$s" -l -- "$(printf '\033[<0;%d;%dM' "$c1" "$r1")"
  sleep 0.03
  for (( i = 1; i <= steps; i++ )); do
    col=$(( c1 + (c2 - c1) * i / steps ))
    row=$(( r1 + (r2 - r1) * i / steps ))
    tmux send-keys -t "$s" -l -- "$(printf '\033[<32;%d;%dM' "$col" "$row")"
    sleep 0.03
  done
  tmux send-keys -t "$s" -l -- "$(printf '\033[<0;%d;%dm' "$c2" "$r2")"
}

# tui_drag_scroll <session> <c1> <r1> <c2> <r2> <up|down> [wheel_count=3]
# Holds left button from (c1,r1) to (c2,r2), scrolls while held, then releases at (c2,r2).
tui_drag_scroll() {
  local s=$1 c1=$2 r1=$3 c2=$4 r2=$5 dir=$6 count=${7:-3} btn=65 i
  [ "$dir" = "up" ] && btn=64
  tmux send-keys -t "$s" -l -- "$(printf '\033[<0;%d;%dM' "$c1" "$r1")"
  sleep 0.03
  tmux send-keys -t "$s" -l -- "$(printf '\033[<32;%d;%dM' "$c2" "$r2")"
  sleep 0.03
  for (( i = 0; i < count; i++ )); do
    tmux send-keys -t "$s" -l -- "$(printf '\033[<%d;%d;%dM' "$btn" "$c2" "$r2")"
    sleep 0.04
    tmux send-keys -t "$s" -l -- "$(printf '\033[<32;%d;%dM' "$c2" "$r2")"
    sleep 0.04
  done
  tmux send-keys -t "$s" -l -- "$(printf '\033[<0;%d;%dm' "$c2" "$r2")"
}

# tui_screen <session>          prints the visible screen as plain text
tui_screen() { tmux capture-pane -p -t "$1"; }

# tui_wait <session> "<text>" [seconds=10]   waits until the screen shows the text (plain text, not a regex)
tui_wait() {
  local s=$1 text=$2 end=$((SECONDS + ${3:-10}))
  while (( SECONDS < end )); do
    tmux has-session -t "$s" 2>/dev/null || { echo "session $s is gone" >&2; return 1; }
    tui_screen "$s" | grep -qF -- "$text" && return 0
    sleep 0.2
  done
  echo "timed out waiting for: $text" >&2
  return 1
}

# tui_resize <session> <cols> <rows>
tui_resize() { tmux resize-window -t "$1" -x "$2" -y "$3"; }

# tui_save <session> <path-without-extension>   writes .txt and .ansi captures
tui_save() {
  mkdir -p "$(dirname "$2")"
  tmux capture-pane -p -t "$1" > "$2.txt"
  tmux capture-pane -p -e -t "$1" > "$2.ansi"
}

# tui_check_ascii <capture.txt>   returns 0 if pure 7-bit ASCII, else prints offending lines
tui_check_ascii() {
  if LC_ALL=C grep -n '[^[:print:][:space:]]' "$1"; then
    return 1
  fi
  return 0
}

# tui_check_no_color <capture.ansi>   returns 0 if no SGR color codes (bold/reverse/underline allowed)
tui_check_no_color() {
  python3 - "$1" <<'PY'
import re, sys
data = open(sys.argv[1], encoding="utf-8", errors="replace").read()
bad = []
for m in re.finditer(r"\x1b\[([0-9;]*)m", data):
    params = [int(p) for p in m.group(1).split(";") if p.isdigit()]
    i = 0
    while i < len(params):
        p = params[i]
        if p in (38, 48):
            bad.append(m.group(0)); break
        if (30 <= p <= 37) or (40 <= p <= 47) or (90 <= p <= 97) or (100 <= p <= 107):
            bad.append(m.group(0)); break
        i += 1
if bad:
    print(f"NO_COLOR violation: {len(bad)} color SGR sequences, e.g. {bad[:5]!r}")
    sys.exit(1)
PY
}

# tui_stop <session>
tui_stop() { tmux kill-session -t "$1" 2>/dev/null || true; }
