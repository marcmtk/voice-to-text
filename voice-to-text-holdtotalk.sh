#!/bin/bash
# Hold-to-talk voice-to-text script for Hyprland
# Press and hold key → record → release key → transcribe → type

# Configuration
WHISPER_PATH="$HOME/Projects/whisper.cpp/build/bin/whisper-cli"
MODEL_PATH="$HOME/Projects/whisper.cpp/models/ggml-base.en.bin"
TEMP_AUDIO="/tmp/voice_input.wav"
TEMP_TEXT="/tmp/transcription.txt"
PID_FILE="/tmp/voice_recording.pid"

ACTION="${1:-start}"

start_recording() {
    # Kill any existing recording
    if [ -f "$PID_FILE" ]; then
        OLD_PID=$(cat "$PID_FILE")
        kill -INT "$OLD_PID" 2>/dev/null
        sleep 0.3
        rm -f "$PID_FILE"
    fi

    # Clean up old files
    rm -f "$TEMP_AUDIO" "$TEMP_TEXT"

    # Start recording in background
    arecord -f S16_LE -r 16000 "$TEMP_AUDIO" &
    echo $! > "$PID_FILE"

    notify-send "Voice Input" "Recording... (hold key)" -t 1000
}

stop_recording() {
    # Check if recording is active
    if [ ! -f "$PID_FILE" ]; then
        exit 0
    fi

    # Stop recording gracefully with SIGINT (like Ctrl+C) so arecord can finalize the WAV header
    PID=$(cat "$PID_FILE")
    kill -INT "$PID" 2>/dev/null
    rm -f "$PID_FILE"

    # Wait for arecord to finalize the WAV file properly
    sleep 0.5

    # Check if recording was successful
    if [ ! -s "$TEMP_AUDIO" ]; then
        notify-send "Voice Input" "Recording too short or failed"
        rm -f "$TEMP_AUDIO"
        exit 1
    fi

    # Fix WAV header with ffmpeg (arecord doesn't finalize header properly when killed)
    TEMP_AUDIO_FIXED="${TEMP_AUDIO}.fixed.wav"
    ffmpeg -i "$TEMP_AUDIO" -acodec pcm_s16le -ar 16000 -ac 1 "$TEMP_AUDIO_FIXED" -y 2>/dev/null
    if [ -s "$TEMP_AUDIO_FIXED" ]; then
        mv "$TEMP_AUDIO_FIXED" "$TEMP_AUDIO"
    else
        notify-send "Voice Input Error" "Failed to process audio"
        rm -f "$TEMP_AUDIO" "$TEMP_AUDIO_FIXED"
        exit 1
    fi

    # Notify user that transcription is starting
    notify-send "Voice Input" "Transcribing..." -t 1000

    # Transcribe with whisper.cpp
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
}

case "$ACTION" in
    start)
        start_recording
        ;;
    stop)
        stop_recording
        ;;
    *)
        echo "Usage: $0 {start|stop}"
        exit 1
        ;;
esac
