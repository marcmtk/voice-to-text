# Voice-to-Text Setup Guide for Hyprland

Complete installation guide for getting whisper.cpp + wtype voice-to-text working on Hyprland.

## Prerequisites

You'll need the following installed:

- `git`
- `make`, `gcc`, `g++` (build tools for whisper.cpp)
- `alsa-utils` (for audio recording)
- `wtype` (for Wayland text input)
- `ffmpeg` (for audio processing in hold-to-talk mode)
- `libnotify` (for notifications)

## Step 1: Install System Dependencies

```bash
# Arch Linux
sudo pacman -S git base-devel alsa-utils wtype ffmpeg libnotify

# Ubuntu/Debian
sudo apt install git build-essential alsa-utils wtype ffmpeg libnotify-bin
```

## Step 2: Install and Build whisper.cpp

```bash
# Clone whisper.cpp repository
mkdir -p ~/Projects
cd ~/Projects
git clone https://github.com/ggerganov/whisper.cpp.git
cd whisper.cpp

# Build whisper.cpp with CUDA support (if you have NVIDIA GPU)
make GGML_CUDA=1

# Or build without GPU acceleration
make

# Download a model (base.en is a good balance of speed/accuracy)
bash ./models/download-ggml-model.sh base.en
```

**Model options:**

- `tiny.en` - Fastest, least accurate (~75MB)
- `base.en` - Good balance (~150MB) - **Recommended**
- `small.en` - Better accuracy, slower (~500MB)
- `medium.en` - High accuracy, much slower (~1.5GB)

## Step 3: Test Audio Recording

```bash
# Test recording (speak for 5 seconds)
arecord -f S16_LE -r 16000 -d 5 /tmp/test.wav

# Play it back
aplay /tmp/test.wav
```

If this doesn't work, you may need to:

- Check your default microphone: `arecord -l`
- Specify device: `arecord -D hw:0,0 ...` (adjust numbers based on `arecord -l` output)

## Step 4: Configure Hyprland Keybindings

The scripts are already installed at:

- `~/.config/hypr/scripts/voice-to-text-holdtotalk.sh` - Hold CAPS to record
- `~/.config/hypr/scripts/voice-to-text.sh` - Fixed 5-second recording

Add to your ~/.config/hypr/input.conf:

```conf
kb_options = caps:none
```

Add to your `~/.config/hypr/hyprland.conf`:

### Option A: Hold-to-Talk with CAPS Lock (Recommended)

```conf
# Voice input with CAPS lock (hold to record)
bind = , Caps_Lock, exec, ~/.config/hypr/scripts/voice-to-text-holdtotalk.sh start
bindr = , Caps_Lock, exec, ~/.config/hypr/scripts/voice-to-text-holdtotalk.sh stop
```

**Note:** This disables CAPS lock's normal function. If you occasionally need CAPS lock:

```conf
# Add this binding to use Shift+CAPS for actual CAPS lock
bind = SHIFT, Caps_Lock, exec, hyprctl keyword input:kb_capslock_mode toggle
```

### Option B: Fixed Duration Recording

```conf
# Voice-to-text with Super+Shift+V (5 second recording)
bind = SUPER SHIFT, V, exec, ~/.config/hypr/scripts/voice-to-text.sh
```

### Reload Hyprland Config

```bash
hyprctl reload
```

## Step 5: Test the Setup

### For Hold-to-Talk (CAPS Lock)

1. Open a text editor or terminal
2. **Press and HOLD** the CAPS lock key
3. Speak clearly while holding the key
4. **Release** CAPS lock when done speaking
5. Wait for transcription (1-3 seconds)
6. Text should appear in your focused window

### For Fixed Duration (Super+Shift+V)

1. Open a text editor or terminal
2. Press `Super+Shift+V`
3. Speak clearly for up to 5 seconds
4. Wait for transcription (1-3 seconds)
5. Text should appear in your focused window

## How It Works

### Hold-to-Talk Mode

1. Press CAPS → `arecord` starts recording in background
2. Release CAPS → Recording stops
3. `ffmpeg` fixes WAV file header (arecord doesn't finalize properly when interrupted)
4. `whisper.cpp` transcribes the audio
5. `wtype` types the transcription into active window

### Fixed Duration Mode

1. Press hotkey → `arecord` records for 5 seconds
2. `whisper.cpp` transcribes the audio
3. `wtype` types the transcription into active window

## Troubleshooting

### "whisper.cpp not found"

Check that whisper.cpp is built and the path is correct:

```bash
ls ~/Projects/whisper.cpp/build/bin/whisper-cli
```

If the binary is in a different location, edit both scripts and update:

```bash
WHISPER_PATH="$HOME/Projects/whisper.cpp/build/bin/whisper-cli"
```

### "Model not found"

Check that the model was downloaded:

```bash
ls ~/Projects/whisper.cpp/models/ggml-base.en.bin
```

Download it if missing:

```bash
cd ~/Projects/whisper.cpp
bash ./models/download-ggml-model.sh base.en
```

### No audio recorded

```bash
# List audio devices
arecord -l

# Test with specific device
arecord -D hw:1,0 -f S16_LE -r 16000 -d 5 /tmp/test.wav
```

If you need to use a specific device, edit the scripts and change the `arecord` line to include `-D hw:X,Y`.

### Transcription is empty or incorrect

- Speak louder and more clearly
- Ensure there's minimal background noise
- Try a larger model (small.en or medium.en) for better accuracy
- Check audio levels: `alsamixer`

### Text types with wrong characters (keyboard layout issues)

This should be fixed with `wtype`, but if you still have issues:

- Verify wtype is installed: `which wtype`
- The scripts use `wtype $(cat "$TEMP_TEXT")` which handles keyboard layouts properly

### Transcription takes too long

- Use a smaller model (tiny.en) for faster transcription
- Ensure GPU acceleration is enabled if you have an NVIDIA GPU
- Check that whisper.cpp was built with CUDA: `make GGML_CUDA=1`

## Customization Options

### Change Recording Duration (Fixed Duration Mode)

Edit `~/.config/hypr/scripts/voice-to-text.sh`:

```bash
RECORD_DURATION=10  # Change from 5 to 10 seconds
```

### Use Different Model

Download another model:

```bash
cd ~/Projects/whisper.cpp
bash ./models/download-ggml-model.sh small.en
```

Update both scripts:

```bash
MODEL_PATH="$HOME/Projects/whisper.cpp/models/ggml-small.en.bin"
```

### Add Different Hotkeys

You can set up multiple bindings:

```conf
# Quick 3-second note
bind = SUPER, V, exec, ~/.config/hypr/scripts/voice-to-text-quick.sh

# Long 10-second recording
bind = SUPER ALT, V, exec, ~/.config/hypr/scripts/voice-to-text-long.sh
```

Just copy the fixed-duration script and adjust `RECORD_DURATION`.

### Keep Transcription File for Debugging

Edit either script and comment out the cleanup line:

```bash
# Cleanup
rm -f "$TEMP_AUDIO"
# "$TEMP_TEXT"  # This line keeps the transcription file
```

Then check transcriptions at `/tmp/transcription.txt`.

## Performance Tips

1. **GPU Acceleration** - Build whisper.cpp with CUDA for 5-10x faster transcription
2. **Smaller Models** - Use tiny.en or base.en for faster results
3. **Microphone Position** - Keep mic close and speak clearly
4. **Reduce Recording Length** - Shorter audio = faster transcription

## Files

- `~/.config/hypr/scripts/voice-to-text-holdtotalk.sh` - Hold-to-talk script
- `~/.config/hypr/scripts/voice-to-text.sh` - Fixed duration script
- `~/Projects/whisper.cpp/` - Whisper binaries and models
- `~/voice-to-text-options.md` - Overview and alternatives
- `~/voice-to-text-setup.md` - This setup guide

## Next Steps

Your voice-to-text setup is complete! Possible enhancements:

- Add post-processing to fix common transcription errors
- Create LLM-specific formatting (markdown code blocks, etc.)
- Add visual feedback during recording (status bar indicator)
- Integrate with clipboard for review before typing
- Add voice commands for common actions

Enjoy your WisprFlow-like experience on Hyprland!
