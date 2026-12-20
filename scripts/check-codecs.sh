#!/usr/bin/env bash
set -euo pipefail

# Runs inside a throwaway, network-isolated image container; no GPU needed.
work=$(mktemp -d)
for codec in libx264 libx265 libvpx-vp9 libaom-av1; do
    ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc2=size=64x64:rate=4 \
        -t 0.5 -threads 1 -c:v "$codec" -y "$work/video.mkv"
    ffmpeg -hide_banner -loglevel error -i "$work/video.mkv" -f null -
    echo "$codec software round-trip OK"
done
for codec in aac libopus libvorbis libmp3lame flac; do
    ffmpeg -hide_banner -loglevel error -f lavfi -i sine=frequency=1000:sample_rate=48000 \
        -t 0.1 -c:a "$codec" -y "$work/audio.mka"
    ffmpeg -hide_banner -loglevel error -i "$work/audio.mka" -f null -
    echo "$codec software round-trip OK"
done
for plugin in avdec_h264 avdec_h265 avdec_aac opusdec vorbisdec flacdec vp9dec dav1ddec mpg123audiodec; do
    gst-inspect-1.0 "$plugin" > /dev/null
    echo "$plugin registered"
done
