#!/usr/bin/env python3
"""Render 9:16 (1080x1920) vertical DVD-logo MP4 videos for Shorts/Reels/TikTok."""

import sys
from render_music_videos import main

if __name__ == "__main__":
    raise SystemExit(main(["--aspect", "9:16", *sys.argv[1:]]))
