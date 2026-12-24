#!/usr/bin/env bash
# Native (non-headless) check: real display server, GPU renderer and audio driver.
# Usage: tests/run_native.sh
# Skipped (exit 0) when no display or audio server is reachable, so CI can call it.
# Override detection with HH_DISPLAY_DRIVER=wayland|x11, HH_AUDIO_DRIVER=PulseAudio|ALSA, HH_HEADLESS=1.
set -e
cd "$(dirname "$0")/.."

if [ "${HH_HEADLESS:-0}" = "1" ]; then
  echo "native check: skipped (HH_HEADLESS=1)"
  exit 0
fi

# ---- display ----
DISPLAY_DRIVER="${HH_DISPLAY_DRIVER:-}"
if [ -z "$DISPLAY_DRIVER" ]; then
  RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
  if [ -n "$WAYLAND_DISPLAY" ] && [ -S "$RUNTIME/$WAYLAND_DISPLAY" ]; then
    DISPLAY_DRIVER=wayland
  elif [ -n "$DISPLAY" ] && command -v xdpyinfo >/dev/null 2>&1 && xdpyinfo >/dev/null 2>&1; then
    DISPLAY_DRIVER=x11
  elif [ -n "$DISPLAY" ] && [ -S "/tmp/.X11-unix/X${DISPLAY#:}" ]; then
    DISPLAY_DRIVER=x11
  fi
fi
if [ -z "$DISPLAY_DRIVER" ]; then
  echo "native check: skipped (no reachable Wayland or X11 display)"
  exit 0
fi

# ---- audio ----
AUDIO_DRIVER="${HH_AUDIO_DRIVER:-}"
if [ -z "$AUDIO_DRIVER" ]; then
  RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
  if { command -v pactl >/dev/null 2>&1 && pactl info >/dev/null 2>&1; } || [ -S "$RUNTIME/pulse/native" ]; then
    AUDIO_DRIVER=PulseAudio
  else
    echo "native check: skipped (no PulseAudio/PipeWire server)"
    exit 0
  fi
fi

# Isolated profile so checks never read or write the player's real saves and settings.
TEST_PROFILE="$(mktemp -d "${TMPDIR:-/tmp}/hollow-hotel-native.XXXXXX")"
export XDG_DATA_HOME="$TEST_PROFILE/data"
export XDG_CONFIG_HOME="$TEST_PROFILE/config"
SINK_MODULE=""
cleanup() {
  [ -n "$SINK_MODULE" ] && pactl unload-module "$SINK_MODULE" >/dev/null 2>&1 || true
  rm -rf "$TEST_PROFILE"
}
trap cleanup EXIT

# Play into a private null sink so the check never makes noise on the player's speakers.
# HH_NATIVE_SINK lets native_check.gd record the sink monitor and measure real device output.
if [ "$AUDIO_DRIVER" = "PulseAudio" ] && command -v pactl >/dev/null 2>&1 && pactl info >/dev/null 2>&1; then
  SINK_MODULE="$(pactl load-module module-null-sink sink_name=hh_native_check sink_properties=device.description=HollowHotelNativeCheck 2>/dev/null || true)"
  if [ -n "$SINK_MODULE" ]; then
    pactl set-sink-volume hh_native_check 100% >/dev/null 2>&1 || true
    pactl set-sink-mute hh_native_check 0 >/dev/null 2>&1 || true
    export PULSE_SINK=hh_native_check
    export HH_NATIVE_SINK=hh_native_check
  fi
fi

LOG="$TEST_PROFILE/godot.log"
set +e
godot --path . --display-driver "$DISPLAY_DRIVER" --audio-driver "$AUDIO_DRIVER" --resolution 1280x720 --windowed \
  --script res://tests/native_check.gd 2>&1 | tee "$LOG"
STATUS=${PIPESTATUS[0]}
set -e
if [ "$STATUS" -ne 0 ]; then
  echo "native check: FAILED (exit $STATUS)" >&2
  exit "$STATUS"
fi
if grep -nE "^(SCRIPT )?ERROR:|^SHADER ERROR:" "$LOG" >/dev/null; then
  echo "native check: FAILED (engine reported errors above)" >&2
  exit 1
fi
echo "NATIVE OK ($DISPLAY_DRIVER + $AUDIO_DRIVER)"
