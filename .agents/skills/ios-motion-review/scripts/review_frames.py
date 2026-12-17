"""Decode every presented frame. Requires ffmpeg, ffprobe and Pillow."""
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import argparse
import csv
import json
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat


def frames(video, crop, width):
    probe = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,nb_frames", "-of", "json", video,
    ])
    stream = json.loads(probe)["streams"][0]
    x, y, w, h = crop or (0, 0, stream["width"], stream["height"])
    if min(x, y) < 0 or min(w, h) < 1 or x + w > stream["width"] or y + h > stream["height"]:
        raise ValueError("Crop outside the encoded frame")
    height = max(1, round(width * h / w))
    filters = f"crop={w}:{h}:{x}:{y}:exact=1,scale={width}:{height}:flags=area,format=rgb24"
    command = [
        "ffmpeg", "-nostdin", "-v", "error", "-noautorotate", "-i", video,
        "-map", "0:v:0", "-vf", filters, "-fps_mode", "passthrough",
        "-c:v", "rawvideo", "-enc_time_base", "1:1000000", "-threads", "1", "-f", "rawvideo", "-",
    ]
    timestamps = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "frame=best_effort_timestamp_time", "-of", "json", video,
    ])
    times = json.loads(timestamps)["frames"]
    if not times or int(stream.get("nb_frames", len(times))) != len(times):
        raise ValueError("The decoded frame count differs from the video track")
    with subprocess.Popen(command, stdout=subprocess.PIPE) as proc:
        try:
            for item in times:
                pixels = proc.stdout.read(width * height * 3)
                frame = Image.frombytes("RGB", (width, height), pixels)
                yield float(item["best_effort_timestamp_time"]), frame
            if proc.stdout.read(1) or proc.wait():
                raise ValueError("Decoder output does not match the timestamp count")
        finally:
            if proc.poll() is None:
                proc.kill()


def review(args):
    args.output.mkdir(parents=True, exist_ok=False)
    previous = None
    last = None
    columns, rows = 8, 6
    per_page = columns * rows
    with (args.output / "frames.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["frame", "pts_s", "interval_ms", "mean_abs_rgb_delta", "sheet"])
        for index, (time, frame) in enumerate(frames(args.video, args.crop, args.width)):
            page, cell = divmod(index, per_page)
            w, h = frame.width, frame.height + 18
            if not cell:
                sheet = Image.new("RGB", (columns * w, rows * h), "#141414")
                draw = ImageDraw.Draw(sheet)
                name = f"sheet-{page:04d}.jpg"
            x, y = cell % columns * w, cell // columns * h
            sheet.paste(frame, (x, y))
            draw.text((x + 2, y + frame.height + 2), f"{index}  {time:.3f}s", fill="white")
            delta = ""
            if previous is not None:
                diff = ImageChops.difference(frame, previous)
                delta = round(sum(ImageStat.Stat(diff).mean) / 3, 4)
            interval = "" if last is None else round(1000 * (time - last), 3)
            writer.writerow([index, time, interval, delta, name])
            previous, last = frame, time
            if cell == per_page - 1:
                sheet.save(args.output / name, quality=90)
        if cell != per_page - 1:
            sheet.crop((0, 0, columns * w, y + h)).save(args.output / name, quality=90)
    print(f"{args.video}: {index + 1} frames on {page + 1} sheets")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("video", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--width", type=int, default=148)
    parser.add_argument("--crop", type=int, nargs=4, metavar=("X", "Y", "WIDTH", "HEIGHT"))
    options = parser.parse_args()
    if options.width < 96:
        parser.error("Use a width of at least 96 pixels for the labels")
    review(options)
