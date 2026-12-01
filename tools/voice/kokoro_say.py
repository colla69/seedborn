"""Speaks one line with Kokoro and writes it as a WAV file. make_voice.gd calls it.

    python3 kokoro_say.py --check --model-dir=DIR --model=kokoro-v1.0
    python3 kokoro_say.py --model-dir=DIR --model=kokoro-v1.0 --voice=af_heart \
        --out=line.wav --text-file=line.txt

The text comes from a file because Godot passes arguments through a shell, which would
read quotes and $ in a line. --check exits with 0 when Kokoro can run, or prints what to install and exits with 3.
"""

import argparse
import os
import sys

VOICES_FILE = "voices-v1.0.bin"
# Not model-files-v1.1: its model takes input_ids, and kokoro-onnx 0.4.7 then sends
# speed as int32, which onnxruntime rejects on every line.
DOWNLOAD = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
MISSING = 3


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model-dir", required=True)
    parser.add_argument("--model", required=True)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--voice")
    parser.add_argument("--text-file")
    parser.add_argument("--out")
    args = parser.parse_args()

    model_path = os.path.join(args.model_dir, args.model + ".onnx")
    voices_path = os.path.join(args.model_dir, VOICES_FILE)
    problem = missing_parts(model_path, voices_path)
    if problem:
        print(problem, file=sys.stderr)
        return MISSING
    if args.check:
        return 0

    import soundfile
    from kokoro_onnx import Kokoro

    with open(args.text_file, encoding="utf-8") as file:
        text = file.read()
    kokoro = Kokoro(model_path, voices_path)
    samples, sample_rate = kokoro.create(text, voice=args.voice, speed=1.0, lang=accent(args.voice))
    soundfile.write(args.out, samples, sample_rate)
    return 0


def accent(voice: str) -> str:
    """British voices (bf_, bm_) need British phonemes; the rest are American."""
    return "en-gb" if voice.startswith("b") else "en-us"


def missing_parts(model_path: str, voices_path: str) -> str:
    try:
        import kokoro_onnx  # noqa: F401
        import soundfile  # noqa: F401
    except ImportError as error:
        return f"Kokoro is not installed ({error}). Run: pip install kokoro-onnx soundfile"
    for path in (model_path, voices_path):
        if not os.path.isfile(path):
            name = os.path.basename(path)
            return f"The Kokoro model file {path} is missing. Download {DOWNLOAD}{name}"
    return ""


if __name__ == "__main__":
    sys.exit(main())
