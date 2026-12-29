#!/bin/bash
# Runs the Debug build in an iPhone simulator: self-test first, then one screenshot per screen.
set -uo pipefail
APP=build/dd/Build/Products/Debug-iphonesimulator/Volna.app
ID=com.neoss75.volna.swift
mkdir -p shots
# macOS has no "timeout": every simulator command gets a limit, so a stuck simulator cannot hang the job
t() { local s="$1"; shift; perl -e 'alarm shift; exec @ARGV' "$s" "$@"; }
say() { echo "[$(date +%T)] $*"; }

# The newest iOS and the newest big iPhone that go together: some runtimes are made for one model only.
# The identifier is the last word of the line.
DEV=""
for RUNTIME in $(xcrun simctl list runtimes | grep -E '^iOS 2[6-9]' | sort -rV | awk '{print $NF}'); do
  for TYPE in $(xcrun simctl list devicetypes | grep -E 'iPhone 1[6-9] Pro Max' | sort -rV | grep -oE 'com\.apple\.CoreSimulator\.SimDeviceType\.[A-Za-z0-9-]+'); do
    if DEV=$(xcrun simctl create volna "$TYPE" "$RUNTIME" 2>/dev/null); then break 2; fi
    DEV=""
  done
done
[ -n "$DEV" ] || { echo "::error::no iPhone simulator can be made here"; xcrun simctl list runtimes; exit 1; }
echo "$RUNTIME $TYPE"
say boot
xcrun simctl boot "$DEV"
t 420 xcrun simctl bootstatus "$DEV" -b | tail -n 3
say booted
xcrun simctl ui "$DEV" appearance dark
xcrun simctl status_bar "$DEV" override --time 9:41 --batteryState charged --batteryLevel 100 || true
t 120 xcrun simctl install "$DEV" "$APP"

# Ogg Vorbis and Ogg Opus files for the self-test: three seconds of a tone, with a title
say "ogg test files"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
command -v oggenc > /dev/null && command -v opusenc > /dev/null || t 400 brew install --quiet vorbis-tools opus-tools > /dev/null 2>&1 || true
mkdir -p build
python3 - << 'PY'
import math, struct, wave
with wave.open("build/tone.wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100)
    w.writeframes(b"".join(struct.pack("<hh", int(16000 * math.sin(2 * math.pi * 440 * i / 44100)), int(16000 * math.sin(2 * math.pi * 660 * i / 44100))) for i in range(44100 * 3)))
PY
DOCS="$(xcrun simctl get_app_container "$DEV" $ID data)/Documents"
mkdir -p "$DOCS"
oggenc -Q -q 3 -t "Тест Vorbis" -a "Волна" -o "$DOCS/Тест Vorbis.ogg" build/tone.wav || echo "::warning::no oggenc"
opusenc --quiet --title "Тест Opus" --artist "Волна" build/tone.wav "$DOCS/Тест Opus.opus" || echo "::warning::no opusenc"

# WavPack, Monkey's Audio, Musepack and TTA files of the same tones and noise: the lossless ones must come back bit for bit
say "more formats test files"
command -v ffmpeg > /dev/null || t 900 brew install --quiet ffmpeg > /dev/null 2>&1 || true
command -v mac > /dev/null || t 300 brew install --quiet mac > /dev/null 2>&1 || true
command -v mpcenc > /dev/null || t 300 brew install --quiet musepack > /dev/null 2>&1 || true
python3 - << 'PY'
import math, struct, wave
x = 12345
def noise():
    global x
    x = (x * 1103515245 + 12345) & 0x7fffffff
    return (x >> 8) % 6000 - 3000
with wave.open("build/mix.wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100)
    w.writeframes(b"".join(struct.pack("<hh", int(12000 * math.sin(2 * math.pi * 440 * i / 44100)) + noise(), int(9000 * math.sin(2 * math.pi * 1250 * i / 44100)) + noise()) for i in range(44100 * 3)))
PY
cp build/mix.wav "$DOCS/Формат.wav"
ffmpeg -loglevel error -y -i build/mix.wav -c:a wavpack -metadata title="Формат WV" -metadata artist="Волна" "$DOCS/Формат.wv" || echo "::warning::no WavPack file"
ffmpeg -loglevel error -y -i build/mix.wav -c:a tta -metadata title="Формат TTA" -metadata artist="Волна" "$DOCS/Формат.tta" || echo "::warning::no TTA file"
mac build/mix.wav "$DOCS/Формат.ape" -c2000 -t "Artist=Волна|Title=Формат APE" > /dev/null 2>&1 || mac build/mix.wav "$DOCS/Формат.ape" -c2000 > /dev/null 2>&1 || echo "::warning::no APE file"
mpcenc --silent --overwrite --artist "Волна" --title "Формат MPC" build/mix.wav "$DOCS/Формат.mpc" > /dev/null 2>&1 || echo "::warning::no MPC file"
# videos: AAC sound, uncompressed sound, no sound; twelve seconds each
ffmpeg -loglevel error -y -f lavfi -i testsrc=size=320x240:rate=15:duration=12 -stream_loop 3 -i build/mix.wav -t 12 -c:v libx264 -pix_fmt yuv420p -c:a aac -b:a 128k build/clip.mp4 || echo "::warning::no video"
ffmpeg -loglevel error -y -i build/clip.mp4 -c:v copy -c:a pcm_s16le build/camera.mov
ffmpeg -loglevel error -y -i build/clip.mp4 -c:v copy -an build/mute.mp4
cp build/clip.mp4 "$DOCS/Клип.mp4"; cp build/camera.mov "$DOCS/Камера.mov"; cp build/mute.mp4 "$DOCS/Немое.mp4"
ls -l "$DOCS"

say self-test
t 400 xcrun simctl launch --stdout="$PWD/shots/out.txt" --stderr="$PWD/shots/selftest.txt" "$DEV" $ID -demo -selftest
for _ in $(seq 1 900); do
  grep -q 'SELFTEST done' shots/selftest.txt 2>/dev/null && break
  sleep 1
done
grep -o 'SELFTEST.*' shots/selftest.txt
grep -vE 'SELFTEST' shots/selftest.txt | grep -iE 'exception|fatal|crash|error' | head -20
RESULT=0
grep -q 'SELFTEST done' shots/selftest.txt || { echo "::error::the self-test did not finish"; RESULT=1; }
grep -q 'SELFTEST FAIL' shots/selftest.txt && { echo "::error::self-test failures"; RESULT=1; }
xcrun simctl terminate "$DEV" $ID || true
if [ $RESULT != 0 ]; then find ~/Library/Logs/DiagnosticReports -name 'Volna*' -exec cp {} shots/ \; 2>/dev/null; fi
xcrun simctl uninstall "$DEV" $ID
xcrun simctl install "$DEV" "$APP"

# Only the screens touched by the current change, all of them take 20 minutes: ONLY='.'
ONLY='05w-whatsnew(-de|-fr)?$|02-list|91-(pl|de)-list|05m-about'
# The touch tests take 4-8 minutes: TOUCH=1 only when buttons or gestures change
TOUCH=0
# Volna in the share sheet of the real «Files» app: SHARE=1 when opening files from other apps changes
SHARE=1
shot() { # shot <name> <arguments…>
  local name="$1"; shift
  [[ "$name" =~ $ONLY ]] || return 0
  say "$name"
  t 60 xcrun simctl launch "$DEV" $ID -demo "$@" > /dev/null
  sleep 7
  t 30 xcrun simctl io "$DEV" screenshot "shots/$name.png" > /dev/null 2>&1
  t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1 || true
}
# the first start after installing is slow: warm up
t 60 xcrun simctl launch "$DEV" $ID -demo > /dev/null; sleep 25; t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1
# App Store screenshots: a showcase with made-up songs, full size 1320 x 2868
if [[ "store" =~ $ONLY ]]; then
  say "store showcase"
  t 120 xcrun simctl launch "$DEV" $ID -demo -store > /dev/null; sleep 60; t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1 || true
fi
for l in ru uk en pl de fr; do
  shot store-$l-1-player -store -lang $l
  shot store-$l-2-list -store -lang $l -panel list
  shot store-$l-3-eq -store -lang $l -panel eq -eqrock -buds "AirPods Pro" -profile
  shot store-$l-4-radio -store -lang $l -radio
  shot store-$l-5-lyrics -store -lang $l -lyrics
  shot store-$l-6-path -store -lang $l -panel fx -page path -port usb
done
# the showcase songs must not stay for the usual screens and the touch tests: a clean player again
if ls shots/store-*.png > /dev/null 2>&1; then
  xcrun simctl uninstall "$DEV" $ID
  xcrun simctl install "$DEV" "$APP"
  t 60 xcrun simctl launch "$DEV" $ID -demo > /dev/null; sleep 25; t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1
fi
shot 01-player
shot 01b-loop -loop
shot 01c-loop-uk -loop -lang uk
shot 02-list -panel list
shot 02a-albums -folder -panel list -tab albums
shot 02b-album -folder -panel list -tab albums -album
shot 02c-artists -folder -panel list -tab artists
# their photos come from the real Deezer: the first start asks, the second one shows them all
if [[ "02n-names" =~ $ONLY ]]; then
  t 60 xcrun simctl launch "$DEV" $ID -demo -folder -panel list -tab artists -names > /dev/null; sleep 20; t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1 || true
fi
shot 02n-names -folder -panel list -tab artists -names
shot 02d-folders -folder -panel list -tab folders
shot 02e-lossless -lossless
shot 02f-lossless-list -lossless -panel list
shot 02g-edit -panel list -edittags
shot 03-queue -panel queue
shot 04-eq -panel eq -eqrock
shot 04b-eq-genre -panel eq -eqgenre
shot 05-settings -panel fx
shot 05a-sound -panel fx -page sound
shot 05b-playback -panel fx -page playback
shot 05n-crossfeed -panel fx -page sound -crossfeed 2 -theme dark
shot 05c-hires -panel fx -page path
shot 05f-theme -panel fx -page theme
shot 05d-viz -panel fx -page viz
shot 05e-library -panel fx -page library
shot 05g-covers -panel fx -page covers
shot 05h-backup -panel fx -page backup
shot 05j-lyrics -panel fx -page lyrics
shot 05i-backup-waiting -panel fx -page backup -waiting
shot 05k-help -panel fx -page help
shot 05m-loudness -panel fx -page loudness
shot 05l-help-en -lang en -panel fx -page help
shot 05m-about -panel fx -page about
shot 05w-whatsnew -panel fx -page whatsNew
for l in uk en pl de fr; do shot 05w-whatsnew-$l -lang $l -panel fx -page whatsNew; done
shot 06-stats -panel stats
shot 07-lyrics -lyrics
shot 07b-lyrics-translated -lyrics -translate -lang en
shot 14a-share -share
shot 14b-share-quote -share -lyrics
shot 14c-share-quote-de -share -lyrics -lang de
shot 08-ring -viz ring
shot 09-vu -viz vu
shot 10a-glass -buttons glass -theme light
shot 12a-menu-short -menuhidden queue,volume
shot 12b-menu-theme -menuhidden queue,volume -panel fx -page theme
shot 10b-glass-dark -buttons glass -theme dark
shot 10c-frosted -buttons frosted -theme dark
shot 10d-chrome -buttons chrome -theme dark
shot 10e-chrome-light -buttons chrome -theme light
shot 10f-glass-clear -buttons glass -glass 0.9 -theme dark
shot 10g-buttons-settings -panel fx -page theme -buttons chrome -theme dark
shot 10h-sky-loop -buttons glass -theme dark -accent sky -loop
shot 10i-sky-loop-light -buttons glass -theme light -accent sky -loop
shot 10j-sky-direct -buttons glass -theme dark -accent sky -lossless
shot 11a-alarm -panel fx -page alarm -alarm -theme dark
shot 11b-alarm-en -panel fx -page alarm -alarm -theme dark -lang en
shot 11c-alarm-off -panel fx -page alarm -theme light
shot 11d-settings -panel fx -theme dark
shot 13a-ui-player -glassui 0.6 -theme dark
shot 13b-ui-list -glassui 0.6 -theme dark -panel list
shot 13c-ui-settings -glassui 0.6 -theme dark -panel fx -page theme
shot 13d-ui-light -glassui 0.6 -theme light -panel fx
shot 13e-ui-off -glassui 0 -theme dark -panel list
shot 13f-ui-full -glassui 1 -theme dark -panel list
shot 10-light -theme light
shot 11-widgets -widgets -theme dark
shot 12-land-bars -landscape -theme dark -viz bars
shot 13-land-ring -landscape -viz ring
shot 14-land-vu -landscape -viz vu
shot 15-land-lyrics -landscape -viz bars -lyrics
shot 16-land-list -landscape -panel list
shot 17-land-lossless -landscape -lossless
shot 18-saver-bars -saver -viz bars -theme light
shot 19-saver-ring -saver -viz ring -theme dark
shot 20-saver-vu -saver -viz vu
shot 21-saver-led -saver -viz led
shot 22-saver-land-bars -landscape -saver -viz bars
shot 23-saver-land-ring -landscape -saver -viz ring
shot 24-saver-land-vu -landscape -saver -viz vu
shot 25-gallery -vizgallery -theme dark
shot 26-gallery-light -vizgallery -theme light
shot 27-level-bars -viz bars -colors level -theme dark
shot 28-level-ring -viz ring -colors level
shot 29-rainbow-ring -viz ring -colors rainbow
shot 31-saver-sparks -saver -viz sparks -colors fire
shot 32-saver-pulse -saver -viz pulse -colors neon
shot 33-saver-stars -saver -viz stars -colors level
shot 34-saver-flower -saver -viz flower -colors neon
shot 35-saver-ridges -saver -viz ridges -colors level
shot 36-saver-scope -saver -viz scope -colors level
shot 37-saver-land-ribbons -landscape -saver -viz ribbons -colors neon
shot 38-saver-land-dots -landscape -saver -viz dots -colors level
shot 50-saver-kaleido -saver -viz kaleido -colors level -theme dark
shot 51-saver-flows -saver -viz flows -colors neon
shot 52-saver-tiles -saver -viz tiles -colors level
shot 53-saver-drop -saver -viz drop -colors neon
shot 54-saver-confetti -saver -viz confetti -colors rainbow
shot 55-saver-aurora -saver -viz aurora -colors rainbow
shot 56-saver-land-kaleido -landscape -saver -viz kaleido -colors neon
shot 57-saver-land-tiles -landscape -saver -viz tiles -colors fire
shot 70-path -panel fx -page path
shot 90-phones -buds 'Redmi Buds 6 Pro' -panel fx -page headphones
shot 91-phones-profile -buds 'Redmi Buds 6 Pro' -profile -panel fx -page headphones
shot 92-phones-other -buds 'AirPods Pro (Андрей )' -profile -panel fx -page headphones
shot 93-phones-path -buds 'AirPods Pro (Андрей )' -panel fx -page path
shot 94-phones-editor -buds 'AirPods Pro (Андрей )' -panel fx -page headphones -editor
shot 95-cue -cue
shot 96-cue-list -cue -panel list
shot 97-wifi -panel fx -page wifi -wifisent
# the same page as the computer sees it: Safari in the simulator, while the app keeps receiving
if [[ "97-wifi" =~ $ONLY ]]; then
  say 98-wifi-browser
  t 60 xcrun simctl launch "$DEV" $ID -demo -panel fx -page wifi -wifisent > /dev/null
  sleep 12
  t 30 xcrun simctl openurl "$DEV" "http://127.0.0.1:8080/" || true
  sleep 10
  t 30 xcrun simctl io "$DEV" screenshot "shots/98-wifi-browser.png" > /dev/null 2>&1
  t 30 xcrun simctl terminate "$DEV" $ID > /dev/null 2>&1 || true
fi
shot 80-radio -radio
shot 80b-radio-record -radio -record
shot 80c-radio-record-uk -lang uk -radio -record
shot 81-radio-list -radio -panel radio
shot 87-radio-check -radio -stationcheck -panel radio
shot 88-radio-uk -lang uk -radio
shot 89a-radio-cover -radio -radioextras
shot 89b-radio-lyrics -radio -radioextras -lyrics
shot 89e-radio-find -radio -radioextras -lyrics -find
shot 89c-radio-lyrics-off -radio -lyrics
shot 89f-radio-shazam -radio -shazam
shot 89g-radio-recent -radio -recent
shot 89j-radio-shazam-menu -radio -shazam-menu
shot 89j-radio-shazam-menu-light -radio -shazam-menu -theme light
shot 89j-land-shazam-menu -landscape -radio -shazam-menu
shot 89h-radio-recent-en -lang en -radio -recent
shot 89i-radio-share -radio -share
shot 89g-radio-shazam-cover -radio -shazam -radioextras
shot 89h-radio-panel -radio -panel radio
shot 89k-radio-sorted -radio -panel radio -radiosort name -fold Рок
shot 89i-heard -radio -panel radio -heard
shot 89j-heard-empty -panel radio -heard
shot 89d-radio-ring -radio -radioextras -viz ring
shot 82-radio-land -landscape -radio
shot 83a-catalog -radio -catalog
shot 83b-catalog-added -radio -catalog -catalogadded
shot 83c-catalog-en -lang en -radio -catalog
shot 83-radio-empty -panel radio
shot 84-radio-new -panel radio -newstation
shot 85-radio-path -radio -panel fx -page path
shot 86-radio-light -radio -theme light -viz ring
shot 74-siri -panel fx -page siri
shot 71-path-usb -lossless -port usb -panel fx -page path
shot 72-path-bt -port bt -panel fx -page path
shot 75-path-aac-bt -aac -port bt -panel fx -page path
shot 76-path-aac -aac -panel fx -page path
shot 73-path-en -lang en -port bt -panel fx -page path
for l in uk en; do
  shot 60-$l-player -lang $l
  shot 61-$l-list -lang $l -panel list
  shot 62-$l-settings -lang $l -panel fx
  shot 63-$l-playback -lang $l -panel fx -page playback
  shot 64-$l-viz -lang $l -panel fx -page viz
  shot 65-$l-language -lang $l -panel fx -page language
  shot 66-$l-stats -lang $l -panel stats
  shot 67-$l-eq -lang $l -panel eq
  shot 68-$l-hires -lang $l -panel fx -page path
done
# the longer texts of the new languages: look for cut-off words
for l in pl de fr; do
  shot 90-$l-player -lang $l
  shot 91-$l-list -lang $l -panel list
  shot 92-$l-settings -lang $l -panel fx
  shot 93-$l-playback -lang $l -panel fx -page playback
  shot 94-$l-language -lang $l -panel fx -page language
  shot 95-$l-stats -lang $l -panel stats
  shot 96-$l-eq -lang $l -panel eq
  shot 97-$l-path -lang $l -port bt -panel fx -page path
  shot 98-$l-help -lang $l -panel fx -page help
  shot 99-$l-radio -lang $l -radio
  shot 99b-$l-alarm -lang $l -panel fx -page alarm -alarm
done
if [ "$SHARE" = 1 ]; then
  say "share sheet of Files"
  rm -f /tmp/volna-share-*.png
  DATA="$(xcrun simctl get_app_container "$DEV" $ID data)"
  cp build/tone.wav "$DATA/Documents/From Files.wav"
  ffmpeg -loglevel error -y -i build/clip.mp4 -t 8 -c copy build/short.mp4
  cp build/short.mp4 "$DATA/Documents/Shared Clip.mp4"
  xcrun simctl addmedia "$DEV" build/clip.mp4 build/short.mp4
  t 1500 xcodebuild test-without-building -xctestrun "$(ls build/dd/Build/Products/*.xctestrun | head -n 1)" \
    -destination "id=$DEV" -only-testing:VolnaUITests/ShareTests > shots/sharetest.txt 2>&1 || { echo "::error::sharing with Volna failed"; RESULT=1; }
  grep -E "error:|^videos:|^photos offers|Test Case .*(passed|failed)|TEST EXECUTE" shots/sharetest.txt
  cp /tmp/volna-share-*.png shots/ 2>/dev/null
  # the tests install the app anew, and its folder moves
  DATA="$(xcrun simctl get_app_container "$DEV" $ID data)"
  if grep -q "From Files" "$DATA/Library/Application Support/library.json"; then echo "the song from Files is in the list"; else echo "::error::the song from Files is not in the list"; RESULT=1; fi
  ls -l "$DATA/Documents/Shared"
  [ -f "$DATA/Documents/Shared/Shared Clip.m4a" ] && [ "$(ls "$DATA/Documents/Shared" | grep -c m4a)" -ge 2 ] || { echo "::error::the sound of both videos must be there"; RESULT=1; }
fi
if [ "$TOUCH" = 1 ]; then
  say "real touches"
  t 900 xcodebuild test-without-building -xctestrun "$(ls build/dd/Build/Products/*.xctestrun | head -n 1)" \
    -destination "id=$DEV" -skip-testing:VolnaUITests/ShareTests -retry-tests-on-failure -test-iterations 2 > shots/uitest.txt 2>&1 || { echo "::error::the touch tests failed"; RESULT=1; }
  grep -E "error:|Test Case .*(passed|failed)|TEST EXECUTE" shots/uitest.txt
else
  echo "touch tests skipped (TOUCH=0)" > shots/uitest.txt
fi
for f in shots/*-land-*.png; do W=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}'); H=$(sips -g pixelHeight "$f" | awk '/pixelHeight/{print $2}'); [ "$W" -lt "$H" ] && sips -r 270 "$f" > /dev/null; done
for f in shots/*.png; do [[ "$(basename "$f")" == store-* ]] || sips -Z 1100 "$f" > /dev/null; done
exit $RESULT
