#!/usr/bin/env python3
"""Generate BGM and 12 comedy co-op SFX via ElevenLabs REST API into assets/audio/."""
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "assets" / "audio"

BGM_SPEC = {
    "filename": "bgm_mart.mp3",
    "prompt": (
        "Playful sneaky cartoon spy jazz mixed with cheerful retro neighborhood supermarket "
        "bossa nova muzak, upright walking bass, quirky pizzicato strings, vibraphone, light "
        "brush drums, lighthearted comedy stealth video game background music, instrumental."
    ),
    "music_length_ms": 40000,
    "fallback_duration_s": 22.0,
}

SFX_SPECS = [
    {
        "filename": "sfx_step.mp3",
        "text": "Single cute cartoon sneaker and rubbery alien footstep tap on clean supermarket linoleum tile floor, dry, punchy",
        "duration_seconds": 0.5,
        "prompt_influence": 0.65,
    },
    {
        "filename": "sfx_wobble.mp3",
        "text": "Comical wobbly cartoon balance creak with rustling trenchcoat cloth and subtle boing wobble",
        "duration_seconds": 0.9,
        "prompt_influence": 0.55,
    },
    {
        "filename": "sfx_slip.mp3",
        "text": "Classic funny cartoon banana peel slip whistle zip and rubber shoe skid on wet floor",
        "duration_seconds": 0.9,
        "prompt_influence": 0.65,
    },
    {
        "filename": "sfx_grab.mp3",
        "text": "Crisp tactile cartoon item pickup pop and quick grocery bag rustle, satisfying game UI sound",
        "duration_seconds": 0.7,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_wrong.mp3",
        "text": "Comedic hollow plastic bonk and soft game error buzz, short funny mistake sound effect",
        "duration_seconds": 0.8,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_mustache.mp3",
        "text": "Quick sticky tape velcro slap and cute cartoon pat fixing a fake mustache onto face",
        "duration_seconds": 0.6,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_bluff.mp3",
        "text": "Cute quirky little green alien clearing throat and warbling a silly friendly greeting gibberish",
        "duration_seconds": 1.4,
        "prompt_influence": 0.5,
    },
    {
        "filename": "sfx_alert.mp3",
        "text": "Sharp comedic stealth game guard suspicion sting, plucked pizzicato double bass and alert chime",
        "duration_seconds": 0.9,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_register.mp3",
        "text": "Supermarket checkout barcode scanner beep followed by bright classic cash register cha-ching bell",
        "duration_seconds": 1.4,
        "prompt_influence": 0.7,
    },
    {
        "filename": "sfx_ping.mp3",
        "text": "Cute sci-fi alien walkie-talkie radar sonar two-tone ping chirp, clean game indicator",
        "duration_seconds": 0.7,
        "prompt_influence": 0.65,
    },
    {
        "filename": "sfx_collapse.mp3",
        "text": "Hilarious cartoon tumble crash of three small squeaky creatures spilling out of a heavy coat onto floor",
        "duration_seconds": 1.6,
        "prompt_influence": 0.55,
    },
    {
        "filename": "sfx_victory.mp3",
        "text": "Upbeat celebratory cartoon spy jazz brass and vibraphone victory fanfare jingle, short game clear",
        "duration_seconds": 2.8,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_overlord.mp3",
        "text": "Comical dramatic cartoon alien demon overlord hologram radio transmission chime and playful sinister synth fanfare",
        "duration_seconds": 1.6,
        "prompt_influence": 0.6,
    },
    {
        "filename": "sfx_place.mp3",
        "text": "Crisp tactile cartoon thump and gentle clack setting a grocery carton cleanly onto a supermarket conveyor belt",
        "duration_seconds": 0.65,
        "prompt_influence": 0.65,
    },
]


def get_api_key() -> str:
    key = (
        os.environ.get("ELEVENLABS_SK_KEY")
        or os.environ.get("ELEVENLABS_RAW_API_KEY")
        or os.environ.get("ELEVENLABS_API_KEY")
        or ""
    ).strip()
    if not key:
        raise RuntimeError("Missing ELEVENLABS_SK_KEY / ELEVENLABS_RAW_API_KEY environment variable.")
    return key


def is_valid_mp3(data: bytes) -> bool:
    if len(data) < 256:
        return False
    if data[:3] == b"ID3":
        return True
    # MPEG frame sync (0xFF followed by 0xE0..0xFF)
    return data[0] == 0xFF and (data[1] & 0xE0) == 0xE0


def post_elevenlabs(path: str, payload: dict, api_key: str) -> bytes:
    url = f"https://api.elevenlabs.io{path}"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            return resp.read()
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")[:300]
        raise RuntimeError(f"HTTP {e.code} on {path}: {err_body}") from e


def generate_bgm(api_key: str, force: bool = False) -> None:
    out_path = AUDIO_DIR / BGM_SPEC["filename"]
    if not force and out_path.exists() and is_valid_mp3(out_path.read_bytes()):
        print(f"[BGM] Skipping existing valid {out_path.name} ({out_path.stat().st_size} bytes)")
        return
    print(f"[BGM] Requesting ElevenLabs Music API -> {out_path.name} ...")
    try:
        data = post_elevenlabs(
            "/v1/music?output_format=mp3_44100_128",
            {
                "prompt": BGM_SPEC["prompt"],
                "music_length_ms": BGM_SPEC["music_length_ms"],
                "force_instrumental": True,
            },
            api_key,
        )
        if is_valid_mp3(data):
            out_path.write_bytes(data)
            print(f"  ✓ Saved {out_path.name} via /v1/music ({len(data)} bytes)")
            return
    except Exception as err:
        print(f"  ! /v1/music unavailable ({err}); falling back to looping /v1/sound-generation...")

    data = post_elevenlabs(
        "/v1/sound-generation?output_format=mp3_44100_128",
        {
            "text": BGM_SPEC["prompt"],
            "duration_seconds": BGM_SPEC["fallback_duration_s"],
            "prompt_influence": 0.5,
            "loop": True,
        },
        api_key,
    )
    if not is_valid_mp3(data):
        raise RuntimeError("BGM response was not valid MP3 audio.")
    out_path.write_bytes(data)
    print(f"  ✓ Saved {out_path.name} via looping sound-generation ({len(data)} bytes)")


def generate_all_sfx(api_key: str, force: bool = False) -> None:
    for spec in SFX_SPECS:
        out_path = AUDIO_DIR / spec["filename"]
        if not force and out_path.exists() and is_valid_mp3(out_path.read_bytes()):
            print(f"[SFX] Skipping existing valid {out_path.name} ({out_path.stat().st_size} bytes)")
            continue
        print(f"[SFX] Generating {out_path.name} ...")
        data = post_elevenlabs(
            "/v1/sound-generation?output_format=mp3_44100_128",
            {
                "text": spec["text"],
                "duration_seconds": spec["duration_seconds"],
                "prompt_influence": spec["prompt_influence"],
            },
            api_key,
        )
        if not is_valid_mp3(data):
            raise RuntimeError(f"Invalid MP3 data returned for {out_path.name}")
        out_path.write_bytes(data)
        print(f"  ✓ Saved {out_path.name} ({len(data)} bytes)")


def main() -> int:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    force = "--force" in sys.argv[1:]
    try:
        api_key = get_api_key()
        generate_bgm(api_key, force=force)
        generate_all_sfx(api_key, force=force)
        print(f"\nAll {1 + len(SFX_SPECS)} ElevenLabs audio files ready in {AUDIO_DIR}!")
        return 0
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

