#!/bin/bash
# Voice-to-text script for Hyprland
# Records audio → transcribes with Whisper → types into active window

# Configuration
WHISPER_PATH="$HOME/Projects/whisper.cpp/build/bin/whisper-cli"
MODEL_PATH="$HOME/Projects/whisper.cpp/models/ggml-base.en.bin"
TEMP_AUDIO="/tmp/voice_input_$(date +%s).wav"
TEMP_TEXT="/tmp/transcription.txt"
RECORD_DURATION=5  # seconds

# Check if whisper.cpp exists
if [ ! -f "$WHISPER_PATH" ]; then
    notify-send "Voice Input Error" "whisper.cpp not found at $WHISPER_PATH"
    exit 1
fi

# Check if model exists
if [ ! -f "$MODEL_PATH" ]; then
    notify-send "Voice Input Error" "Model not found at $MODEL_PATH"
    exit 1
fi

# Notify user that recording is starting
notify-send "Voice Input" "Recording for ${RECORD_DURATION} seconds..." -t 1000

# Record audio
arecord -f S16_LE -r 16000 -d "$RECORD_DURATION" "$TEMP_AUDIO" 2>/dev/null

# Check if recording was successful
if [ ! -s "$TEMP_AUDIO" ]; then
    notify-send "Voice Input Error" "Recording failed. Check your microphone."
    exit 1
fi

# Notify user that transcription is starting
notify-send "Voice Input" "Transcribing..." -t 1000

# Transcribe with whisper.cpp
# Filter out whisper debug output and keep only the transcription
"$WHISPER_PATH" -m "$MODEL_PATH" -f "$TEMP_AUDIO" -nt 2>/dev/null | \
    grep -v "^whisper_" | \
    grep -v "^\[" | \
    sed 's/^[[:space:]]*//;s/[[:space:]]*$//' > "$TEMP_TEXT"

# Get the transcription
TRANSCRIPTION=$(cat "$TEMP_TEXT")

if [ -z "$TRANSCRIPTION" ]; then
    notify-send "Voice Input" "No speech detected"
    rm -f "$TEMP_AUDIO" "$TEMP_TEXT"
    exit 0
fi

# Small delay to ensure the active window is ready
sleep 0.1

# Type using wtype (handles keyboard layouts properly)
wtype $(cat "$TEMP_TEXT")

# Show notification with what was typed
if [ ${#TRANSCRIPTION} -gt 50 ]; then
    notify-send "Voice Input" "Typed: ${TRANSCRIPTION:0:50}..."
else
    notify-send "Voice Input" "Typed: $TRANSCRIPTION"
fi

# Cleanup
rm -f "$TEMP_AUDIO"
# "$TEMP_TEXT"
