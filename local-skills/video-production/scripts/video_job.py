"""Plan one video production and assess its actual encoded delivery.

Python standard library only; inspect uses the installed ffprobe and ffmpeg.
The agent interprets natural language into VIDEO.json. This helper never runs
a renderer or treats metadata as proof of visual/story quality.
"""
import argparse
from fractions import Fraction
import json
import math
from pathlib import Path
import subprocess
import sys

BACKENDS = {"hyperframes", "onetake", "remotion"}


def _number(value, name):
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite positive number")
    if not math.isfinite(value) or value <= 0:
        raise ValueError(f"{name} must be a finite positive number")
    return value


def plan(brief):
    if not isinstance(brief, dict):
        raise ValueError("VIDEO.json must contain an object")
    target = {"width": brief.get("width", 1920), "height": brief.get("height", 1080),
              "fps": brief.get("fps", 30), "duration": brief.get("duration"),
              "audio_required": brief.get("audio_required", False)}
    for key in ("width", "height", "fps", "duration"):
        _number(target[key], key)
    for key in ("width", "height"):
        if not isinstance(target[key], int) or target[key] % 2:
            raise ValueError(f"{key} must be an even positive integer for MP4")
    for key in ("audio_required", "react_required", "studio_required", "migrate"):
        if key in brief and not isinstance(brief[key], bool):
            raise ValueError(f"{key} must be boolean")
    requested = brief.get("requested_backend", "auto")
    existing = brief.get("existing_backend")
    if (not isinstance(requested, str) or (existing is not None and not isinstance(existing, str))
            or requested not in BACKENDS | {"auto"} or existing not in BACKENDS | {None}):
        raise ValueError("Unsupported backend")
    if existing and requested not in {"auto", existing} and not brief.get("migrate", False):
        raise ValueError("Existing project/backend conflict: clarify migration intent")
    operation = brief.get("operation", "create")
    deliverable = brief.get("deliverable", "preview")
    if not isinstance(operation, str) or operation not in {"create", "edit", "preview", "render"}:
        raise ValueError("Unsupported operation")
    if not isinstance(deliverable, str) or deliverable not in {"preview", "mp4"}:
        raise ValueError("deliverable must be preview or mp4")
    if requested != "auto":
        backend, reason = requested, "explicit choice"
    elif existing:
        backend, reason = existing, "continue existing project"
    elif brief.get("react_required"):
        backend, reason = "remotion", "React integration"
    elif (brief.get("kind") == "product-motion" and target["duration"] <= 60
          and not brief.get("studio_required")):
        backend, reason = "onetake", "standalone short product motion"
    else:
        backend, reason = "hyperframes", "general HTML/media production"
    return {"backend": backend, "reason": reason,
            "direction": "product-motion" if brief.get("kind") == "product-motion" else "content-led",
            "render": operation != "preview" and (deliverable == "mp4" or operation == "render"),
            "stages": ["brief", "make", "accept-deliver"], "target": target,
            "adapter": f"references/{backend}.md"}


def assess(brief, media, reviews=None):
    target = plan(brief)["target"]
    if not isinstance(media, dict) or (reviews is not None and not isinstance(reviews, dict)):
        raise ValueError("Media and review records must be objects")
    failures, pending = [], []
    for key in ("width", "height"):
        if media.get(key) != target[key]:
            failures.append(key)
    # ffprobe prints seconds to microsecond precision. Keep the inclusive one-frame boundary.
    for key, tolerance in (("fps", 0.001), ("duration", 1 / target["fps"] + 0.0000005)):
        observed = media.get(key)
        if (not isinstance(observed, (int, float)) or not math.isfinite(observed)
                or abs(observed - target[key]) > tolerance):
            failures.append(key)
    if media.get("decoded") is not True:
        failures.append("decode")
    if target["audio_required"] and media.get("audio") is not True:
        failures.append("audio")
    required = ["story", "legibility", "framing", "motion"]
    if target["audio_required"] or media.get("audio"):
        required.append("audio")
    reviews = reviews or {}
    for key in required:
        review = reviews.get(key, {})
        if not isinstance(review, dict):
            pending.append(key)
            continue
        evidence = review.get("evidence", "")
        if review.get("status") == "fail":
            failures.append(f"review:{key}")
        elif review.get("status") != "pass" or not isinstance(evidence, str) or not evidence.strip():
            pending.append(key)
    return {"ready": not failures and not pending, "failures": failures, "pending": pending,
            "target": target, "observed": media,
            "scope": "technical inspection plus supplied review observations; no automatic aesthetic score"}


def inspect_media(path):
    """Read the encoded stream and decode the entire delivery, not just its header."""
    probe = subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-show_format",
                            "-of", "json", str(path)], capture_output=True, text=True, timeout=60)
    if probe.returncode:
        raise ValueError(f"FFprobe failed: {probe.stderr.strip()}")
    data = json.loads(probe.stdout)
    videos = [s for s in data["streams"] if s.get("codec_type") == "video"]
    if not videos:
        raise ValueError("Delivery has no video stream")
    video = videos[0]
    try:
        fps = float(Fraction(video.get("avg_frame_rate", "0/1")))
    except (ValueError, ZeroDivisionError):
        fps = 0
    decoded = subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-i", str(path),
                              "-map", "0:v:0", "-map", "0:a?", "-f", "null", "-"],
                             capture_output=True, text=True, timeout=3600)
    duration = float(video.get("duration", data.get("format", {}).get("duration", 0)))
    # MP4 edit lists can round the stream duration to a movie timescale tick.
    # For consistent timing use the frame span, never mask a larger discrepancy.
    count = video.get("nb_frames")
    if fps > 0 and count and count.isdecimal() and video.get("avg_frame_rate") == video.get("r_frame_rate"):
        span = int(count) / fps
        if abs(span - duration) < min(0.001, 0.25 / fps):
            duration = span
    return {"width": video["width"], "height": video["height"], "fps": fps,
            "duration": duration,
            "audio": any(s.get("codec_type") == "audio" for s in data["streams"]),
            "decoded": decoded.returncode == 0, "decode_errors": decoded.stderr.strip(),
            "video_codec": video.get("codec_name")}


def _read(path):
    return json.loads(Path(path).read_text(encoding="utf-8-sig"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("plan")
    p.add_argument("brief")
    p = sub.add_parser("inspect")
    p.add_argument("brief")
    p.add_argument("video")
    p.add_argument("--review", help="JSON object of review domains and timed observations")
    p.add_argument("--out", help="Save the same JSON report")
    args = parser.parse_args()
    try:
        contract = _read(args.brief)
        if args.command == "plan":
            result = plan(contract)
        else:
            plan(contract)  # Reject invalid contracts before decoding a file.
            result = assess(contract, inspect_media(args.video), _read(args.review) if args.review else None)
        output = json.dumps(result, ensure_ascii=False, indent=2)
        if args.command == "inspect" and args.out:
            Path(args.out).write_text(output + "\n", encoding="utf-8")
        print(output)
        return 0 if args.command == "plan" or result["ready"] else 2
    except (ValueError, OSError, KeyError, subprocess.TimeoutExpired) as exc:
        print(json.dumps({"error": str(exc)}, ensure_ascii=False), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
