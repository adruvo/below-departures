"""Cuts the films of tools\\film.cmd to the trailer, the short cut, the film of the demo and
the loops of the page.

python store/trailer.py [trailer] [short] [demo] [loops]     without a name all of them

FFMPEG_BIN names ffmpeg, STORE_WORK the folder with the films (film/) and for the results (video/).
Every number in cuts.py counts from a frame that the game wrote down itself (out/film/*.json), so the
cuts stay right when a take is filmed again.
"""

import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import cuts
from logotype import lettering
from paint import shadow

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WORK = os.environ.get("STORE_WORK", os.path.join(ROOT, "out", "store"))
FILMS = os.path.join(WORK, "film")
MARKS = os.environ.get("FILM_MARKS", os.path.join(ROOT, "out", "film"))
VIDEO = os.path.join(WORK, "video")
FFMPEG = os.environ.get("FFMPEG_BIN", "ffmpeg")
FONT = os.path.join(ROOT, "assets", "fonts", "Overpass-Variable.ttf")
INK, SIGN = (22, 24, 32), (255, 193, 31)
SIZE = (1920, 1080)
FPS = 60
RATE = 48000
# Loud enough beside other trailers, with room for the breaks. Measured again after encoding.
LOUDNESS, PEAK = -16.0, -1.5
# The computer stays usable for whoever sits at it.
THREADS = 4
WORD_FADE = 0.12
# Sound of the game and music beside each other, and how long a cut rings on under the next one.
GAME, MUSIC, TAIL = 0.9, 0.75, 0.12


def run(*words, **options):
    return subprocess.run([FFMPEG, "-hide_banner", "-y", *map(str, words)], check=True, capture_output=True, text=True, encoding="utf-8", errors="replace", **options).stderr


def frame_of(cut):
    with open(os.path.join(MARKS, cut.take + ".json"), encoding="utf-8") as file:
        return json.load(file)[cut.mark] + round(cut.after * FPS)


def sound_of(path, start=0.0, seconds=None):
    """Samples of a file, two channels."""
    words = ["-ss", f"{start:.4f}"] + (["-t", f"{seconds:.4f}"] if seconds else [])
    raw = subprocess.run([FFMPEG, "-v", "error", *words, "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def _add(track, piece, at):
    first = round(at * RATE)
    piece = piece[max(-first, 0):][: len(track) - max(first, 0)]
    track[max(first, 0):max(first, 0) + len(piece)] += piece


def music(film):
    """The layers of the piece, opened as the film says."""
    track = np.zeros((round(film.seconds * RATE), 2), np.float32)
    time = np.arange(len(track)) / RATE
    for layer, points in film.music.items():
        piece = sound_of(os.path.join(ROOT, "assets", "audio", "music", layer + ".ogg"), film.music_from * cuts.BAR)
        whole = np.resize(piece, (len(track), 2)) if len(piece) < len(track) else piece[: len(track)]
        level = np.interp(time, [p[0] for p in points], [p[1] for p in points])
        track += whole * level[:, None].astype(np.float32)
    return track * MUSIC


def sounds(film):
    """What the game sounds like in every cut, with short fades so that no cut clicks."""
    track = np.zeros((round(film.seconds * RATE), 2), np.float32)
    for at, cut in film.placed():
        piece = sound_of(os.path.join(FILMS, cut.take + ".avi"), frame_of(cut) / FPS, cut.seconds + TAIL)
        time = np.arange(len(piece)) / RATE
        edge = np.minimum(time / 0.03, 1) * np.clip((cut.seconds + TAIL - time) / TAIL, 0, 1)
        _add(track, piece * edge[:, None].astype(np.float32) * cut.loud * GAME, at)
    for at, name, level in film.accents:
        _add(track, sound_of(os.path.join(ROOT, "assets", "audio", name + ".ogg")) * level, at)
    return track


def caption(text, place):
    """Words on a sign of the airport."""
    font = ImageFont.truetype(FONT, 58)
    font.set_variation_by_axes([800])
    left, _, right, _ = font.getbbox(text)
    sign = Image.new("RGBA", (right - left + 76, 104), (0, 0, 0, 0))
    draw = ImageDraw.Draw(sign)
    draw.rounded_rectangle((0, 0, sign.width - 1, sign.height - 1), 16, fill=SIGN + (255,))
    draw.text((38 - left, sign.height / 2 + 4), text, font=font, fill=INK + (255,), anchor="lm")
    picture = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    under, room = shadow(sign, 16, 0.9)
    x, y = (SIZE[0] - sign.width) // 2, cuts.PLACES[place]
    picture.alpha_composite(under, (x - room, y - room))
    picture.alpha_composite(sign, (x, y))
    return picture


def end_card():
    picture = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    word = lettering(1060)
    under, room = shadow(word, 34, 1.5)
    x, y = (SIZE[0] - word.width) // 2, 290
    picture.alpha_composite(under, (x - room, y - room))
    picture.alpha_composite(word, (x, y))
    return picture


def picture_of(film, folder):
    """One long filter: every cut from its film, the words over them."""
    words, chains, names = [], [], []
    for index, (_, cut) in enumerate(film.placed()):
        words += ["-ss", f"{frame_of(cut) / FPS:.5f}", "-t", f"{cut.seconds + 0.2:.5f}", "-i", os.path.join(FILMS, cut.take + ".avi")]
        frames = round(cut.seconds * FPS)
        chains.append(f"[{index}:v]fps={FPS},tpad=stop_mode=clone:stop={FPS},trim=end_frame={frames},setpts=PTS-STARTPTS,format=yuv444p,setsar=1[c{index}]")
        names.append(f"[c{index}]")
    chains.append("".join(names) + f"concat=n={len(names)}:v=1:a=0[all]")
    last, number = "all", len(names)
    layers = [(at, seconds, caption(text, place)) for at, seconds, text, place in film.lines()]
    for at, seconds, layer in layers + [(*film.card, end_card())]:
        path = os.path.join(folder, f"{film.name}_{number}.png")
        layer.save(path)
        words += ["-loop", "1", "-framerate", str(FPS), "-t", f"{seconds:.4f}", "-i", path]
        chains.append(f"[{number}:v]format=rgba,fade=in:st=0:d={WORD_FADE}:alpha=1,fade=out:st={seconds - WORD_FADE:.3f}:d={WORD_FADE}:alpha=1,setpts=PTS+{at:.4f}/TB[w{number}]")
        chains.append(f"[{last}][w{number}]overlay=eof_action=pass:format=yuv444[o{number}]")
        last, number = f"o{number}", number + 1
    chains.append(f"[{last}]fade=out:st={film.seconds - film.dark:.3f}:d={film.dark:.3f},scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[v]")
    return words, ";".join(chains)


def measured(path):
    """Loudness (LUFS), its range and the true peak (dBTP) of a file."""
    text = run("-i", path, "-af", "ebur128=peak=true", "-f", "null", "-")
    end = text[text.rindex("Summary:"):]
    return tuple(float(re.search(name + r":\s+(-?[\d.]+)", end).group(1)) for name in ("I", "LRA", "Peak"))


def make(film):
    os.makedirs(VIDEO, exist_ok=True)
    mix = sounds(film) + music(film)
    ends = np.clip((film.seconds - np.arange(len(mix)) / RATE) / film.dark, 0, 1)
    raw = os.path.join(VIDEO, film.name + "_mix.f32")
    (mix * ends[:, None]).astype(np.float32).tofile(raw)
    wave = os.path.join(VIDEO, film.name + ".wav")
    shape = ["-f", "f32le", "-ar", RATE, "-ac", 2, "-i", raw]
    found = run(*shape, "-af", f"loudnorm=I={LOUDNESS}:TP={PEAK}:LRA=14:print_format=json", "-f", "null", "-")
    first = json.loads(found[found.rindex("{"): found.rindex("}") + 1])
    known = ":".join(f"measured_{key}={first['input_' + name]}" for key, name in (("I", "i"), ("LRA", "lra"), ("TP", "tp"), ("thresh", "thresh")))
    run(*shape, "-af", f"loudnorm=I={LOUDNESS}:TP={PEAK}:LRA=14:{known}:offset={first['target_offset']}:linear=true", "-ar", RATE, wave)
    os.remove(raw)
    target = os.path.join(VIDEO, film.name + ".mp4")
    with tempfile.TemporaryDirectory(dir=VIDEO) as folder:
        encode(film, folder, wave, target)
    loud = measured(target)
    print(f"{film.name}: {film.seconds:.2f} s, {os.path.getsize(target) / 1e6:.0f} MB, {loud[0]} LUFS, range {loud[1]}, peak {loud[2]} dBTP")


def encode(film, folder, wave, target):
    words, chain = picture_of(film, folder)
    count = words.count("-i")
    run(
        *words, "-i", wave, "-filter_complex", chain, "-map", "[v]", "-map", f"{count}:a", "-t", film.seconds,
        "-c:v", "libx264", "-threads", THREADS, "-preset", "slow", "-profile:v", "high", "-crf", "15", "-maxrate", "30M", "-bufsize", "40M", "-g", "120",
        "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "320k", "-ar", RATE, "-movflags", "+faststart", target,
    )


def loop(name, parts, blend=0.6, rate=30):
    """A silent piece that ends where it begins, small enough for the page (under 5 MB)."""
    words, chains = [], []
    for index, cut in enumerate(parts):
        words += ["-ss", f"{frame_of(cut) / FPS:.5f}", "-t", f"{cut.seconds:.5f}", "-i", os.path.join(FILMS, cut.take + ".avi")]
        chains.append(f"[{index}:v]fps={FPS},setpts=PTS-STARTPTS,scale=1170:658:flags=lanczos,format=yuv420p,setsar=1[c{index}]")
    joined = "".join(f"[c{index}]" for index in range(len(parts)))
    total = sum(cut.seconds for cut in parts)
    chains.append(f"{joined}concat=n={len(parts)}:v=1:a=0,split[a][b]")
    chains.append(f"[a]trim=start={blend},setpts=PTS-STARTPTS,fps={FPS}[body];[b]trim=end={blend},setpts=PTS-STARTPTS,fps={FPS}[head]")
    chains.append(f"[body][head]xfade=transition=fade:duration={blend}:offset={total - blend * 2:.3f},fps={rate},scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[v]")
    target = os.path.join(VIDEO, name + ".mp4")
    run(*words, "-filter_complex", ";".join(chains), "-map", "[v]", "-an", "-c:v", "libx264", "-threads", THREADS, "-preset", "slow", "-crf", "24", "-maxrate", "3500k", "-bufsize", "5000k", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", target)
    print(f"{name}: {total - blend:.1f} s, {os.path.getsize(target) / 1e6:.1f} MB")


def main():
    wanted = sys.argv[1:] or ["trailer", "short", "demo", "loops"]
    if "trailer" in wanted:
        make(cuts.TRAILER)
    if "short" in wanted:
        make(cuts.SHORT)
    if "demo" in wanted:
        make(cuts.DEMO)
    if "loops" in wanted:
        os.makedirs(VIDEO, exist_ok=True)
        for name, parts in cuts.LOOPS.items():
            loop(name, parts)


if __name__ == "__main__":
    main()
