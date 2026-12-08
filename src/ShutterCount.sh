#!/bin/bash
# Canon Shutter Count v1.0
# Reads the shutter (actuation) count from a Canon EOS camera over USB using gphoto2.
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
TITLE="Canon Shutter Count"
LOG="$HOME/Library/Logs/Canon-Shutter-Count.log"; mkdir -p "$HOME/Library/Logs"

# ask "message" "Button1,Button2,..." -> prints the button pressed ("" if cancelled)
ask() {
  osascript - "$1" "$2" "$TITLE" <<'AS' 2>/dev/null
on run argv
  set AppleScript's text item delimiters to ","
  set btns to text items of (item 2 of argv)
  try
    set r to display dialog (item 1 of argv) with title (item 3 of argv) buttons btns default button (last item of btns)
    return button returned of r
  on error
    return ""
  end try
end run
AS
}

# gp SECONDS args... : run gphoto2 with a time limit; prints its output
gp() {
  local limit=$1; shift
  gphoto2 "$@" >"$TMPOUT" 2>&1 &
  local pid=$! n=0
  while kill -0 "$pid" 2>/dev/null; do
    sleep 1; n=$((n+1))
    if [ "$n" -ge "$limit" ]; then kill -9 "$pid" 2>/dev/null; echo "(timed out after ${limit}s)" >>"$TMPOUT"; break; fi
  done
  wait "$pid" 2>/dev/null
  cat "$TMPOUT"
}

# macOS grabs cameras with its own background helper; stop it so gphoto2 can talk to the camera
free_camera() { killall -9 ptpcamerad PTPCamera >/dev/null 2>&1; sleep 0.5; }

# rated_life "Canon EOS 70D" -> sets RATED (shots) and EST (1 = rough estimate, not a Canon figure)
# Figures are approximate, commonly cited shutter ratings. Corrections welcome.
rated_life() {
  local m="${1#*EOS}"; m="${m#[- ]}"; EST=0
  case "$m" in
    "1D X"*|"1Ds Mark III"*)                        RATED=400000 ;;
    "1D Mark IV"*|"1D Mark III"*)                   RATED=300000 ;;
    "7D Mark II"*)                                  RATED=200000 ;;
    "7D"*|"5D Mark II"*|"5D Mark III"*|"5D Mark IV"*|"5DS"*) RATED=150000 ;;
    "6D"*|"40D"*|"50D"*|"60D"*|"70D"*|"80D"*|"90D"*|"77D"*) RATED=100000 ;;
    "5D"*)                                          RATED=100000 ;;
    *)                                              RATED=100000; EST=1 ;;  # Rebel/Kiss/xxxD & unknown
  esac
}

# 1,234,567 style formatting (bash 3.2 safe)
commas() { local n="$1" out=""; while [ ${#n} -gt 3 ]; do out=",${n: -3}$out"; n=${n:0:$((${#n}-3))}; done; echo "$n$out"; }

TMPOUT=$(mktemp "${TMPDIR:-/tmp}/shuttercount.XXXXXX")
trap 'rm -f "$TMPOUT"' EXIT

# 1. Make sure gphoto2 is installed
if ! command -v gphoto2 >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    b=$(ask "This app needs a free tool called gphoto2, which isn't installed yet.

Click Install to open Terminal and install it with Homebrew (takes a few minutes). When Terminal says it's finished, open this app again.

If Terminal says /opt/homebrew is not writable, run:
sudo chown -R \$(whoami) /opt/homebrew
then: brew install gphoto2" "Cancel,Install")
    if [ "$b" = "Install" ]; then
      osascript -e 'tell application "Terminal" to activate' -e 'tell application "Terminal" to do script "brew install gphoto2"' >/dev/null 2>&1
    fi
  else
    b=$(ask "This app needs a free tool called gphoto2, installed with Homebrew. Neither is on this Mac yet.

Click Open Homebrew to see the one-line install command. After Homebrew is installed, open Terminal and run:  brew install gphoto2
Then open this app again." "Cancel,Open Homebrew")
    [ "$b" = "Open Homebrew" ] && open "https://brew.sh"
  fi
  exit 0
fi

# 2. Get the camera ready
b=$(ask "1. Turn the camera's Wi-Fi OFF if it has Wi-Fi (USB is disabled while Wi-Fi is on).
2. Connect the camera to this Mac with a USB data cable, pushed all the way in.
3. Turn the camera ON.
4. Quit Photos, Image Capture, Lightroom or EOS Utility if they open.

Then click Check." "Cancel,Check")
[ "$b" = "Check" ] || exit 0

# 3. Read the counter (retry: macOS keeps restarting its camera helper)
COUNT=""; OUT=""
for attempt in 1 2 3 4; do
  free_camera
  OUT=$(gp 20 --get-config /main/status/shuttercounter)
  COUNT=$(printf '%s\n' "$OUT" | sed -n 's/^Current: *\([0-9][0-9]*\).*/\1/p' | head -1)
  [ -n "$COUNT" ] && break
  printf '%s\n' "$OUT" | grep -qi "not found in configuration tree" && break
  sleep 2
done

{ echo "=== $(date) ==="; echo "$OUT"; } >>"$LOG"

if [ -n "$COUNT" ]; then
  free_camera
  MODEL=$(gp 15 --get-config /main/status/cameramodel | sed -n 's/^Current: *//p' | head -1)
  [ -z "$MODEL" ] && MODEL="Canon camera"
  echo "Model: $MODEL  Count: $COUNT" >>"$LOG"
  rated_life "$MODEL"
  PCT=$(awk -v c="$COUNT" -v r="$RATED" 'BEGIN{printf "%d", (c*100/r)+0.5}')
  if   [ "$COUNT" -gt "$RATED" ]; then LEVEL="PAST RATED LIFE"; NOTE="Beyond the rated life. Many shutters keep going, but watch for errors like Err 20."
  elif [ "$PCT" -lt 25 ];  then LEVEL="LOW";             NOTE="Lightly used. Lots of shutter life left."
  elif [ "$PCT" -lt 50 ];  then LEVEL="MODERATE";        NOTE="Normal use. Plenty of shutter life left."
  elif [ "$PCT" -lt 75 ];  then LEVEL="HIGH";            NOTE="Well used. Past the halfway point of the rated life."
  else                          LEVEL="VERY HIGH";       NOTE="Near the end of the rated life. It may keep going for a long time, but a shutter replacement could be needed."
  fi
  if [ "$EST" = 1 ]; then RNOTE="of about $(commas $RATED), a rough estimate for this model"; else RNOTE="of about $(commas $RATED)"; fi
  b=$(ask "$MODEL

Shutter count: $(commas "$COUNT")
Rated life used: $PCT% ($RNOTE)
Usage: $LEVEL

$NOTE" "Copy,OK")
  [ "$b" = "Copy" ] && printf '%s' "$COUNT" | pbcopy
  exit 0
fi

# 4. Explain what went wrong
if printf '%s\n' "$OUT" | grep -qiE "no camera found|could not detect|\*\*\* Error \(-105"; then
  MSG="No camera found. Check the USB cable is pushed all the way in, the camera is on, and its Wi-Fi is off. Some cables only charge and don't carry data."
elif printf '%s\n' "$OUT" | grep -qiE "claim|busy|-53|-110|timed out"; then
  MSG="The camera is busy with another app. Quit Photos, Image Capture, Lightroom or Canon EOS Utility, unplug and re-plug the camera, then try again."
elif printf '%s\n' "$OUT" | grep -qi "not found in configuration tree"; then
  MSG="The camera connected, but it doesn't report a shutter count over USB. This is normal for older models (350D, 400D, original 5D) and for newer ones (5D Mark IV onwards)."
else
  MSG="Couldn't read the shutter count."
fi
ask "$MSG

Details:
$(printf '%s\n' "$OUT" | tail -4)

A full log is saved in ~/Library/Logs/Canon-Shutter-Count.log" "OK" >/dev/null
exit 1
