#!/usr/bin/env python3
"""Render 16:9 (1920x1080) DVD-logo MP4 videos for all ParabolanDust compositions."""

import sys
from render_music_videos import main

if __name__ == "__main__":
    raise SystemExit(main(["--aspect", "16:9", *sys.argv[1:]]))
