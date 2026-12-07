"""Generate reusable WAV clips using Google Cloud ADC."""
import argparse
import base64
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import wave
from xml.sax.saxutils import escape

import google.auth
from google.auth.exceptions import DefaultCredentialsError, RefreshError, TransportError
from requests.exceptions import RequestException
from google.auth.transport.requests import AuthorizedSession, Request

PROJECT = "manabi-pet-tts-2026"
VOICE = "en-US-Standard-C"
JAPANESE_VOICE = "ja-JP-Standard-A"
SERVICE = "texttospeech.googleapis.com"
SYNTHESIZE = f"https://{SERVICE}/v1/text:synthesize"
ASSET_DIR = Path(__file__).resolve().parents[2] / "assets/audio/english"


JAPANESE_ASSET_DIR = ASSET_DIR.with_name("japanese_tts")
JAPANESE_MANIFEST = Path(__file__).resolve().parents[1] / "japanese_tts/samples.json"


def read_manifest(path):
    items = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(items, list) or not items:
        raise ValueError("The manifest must be a nonempty JSON list.")
    ids = set()
    for item in items:
        if not isinstance(item, dict):
            raise ValueError("Each entry must be an object with id, kind and text.")
        name, kind, text = (item.get(field) for field in ("id", "kind", "text"))
        if not isinstance(name, str) or not re.fullmatch(r"[a-z0-9_]+", name):
            raise ValueError(f"Invalid clip id: {name!r}")
        if name in ids or kind not in ("letter", "word", "kana"):
            raise ValueError(f"Duplicate id or unsupported clip kind: {name}")
        if not isinstance(text, str) or not text.strip():
            raise ValueError(f"Missing text for {name}")
        if kind == "letter" and not re.fullmatch("[A-Z]", text):
            raise ValueError(f"Expected one uppercase A–Z letter for {name}")
        if kind == "kana" and not re.fullmatch(r"[ぁ-ゖ]", text):
            raise ValueError(f"Expected one hiragana character for {name}")
        ids.add(name)
    return items


def checked_json(response):
    if not 200 <= response.status_code < 300:
        try:
            error = response.json().get("error", {})
            status = error.get("status", "")
            reasons = [
                detail["reason"] for detail in error.get("details", [])
                if isinstance(detail, dict) and "reason" in detail
            ]
        except (ValueError, AttributeError):
            status, reasons = "", []
        detail = " ".join([status, *reasons]).strip()
        raise RuntimeError(
            f"{response.request.method} {response.url}: HTTP "
            f"{response.status_code} {detail}".rstrip()
        )
    return response.json()


def preflight(project):
    credentials, _ = google.auth.default(
        scopes=["https://www.googleapis.com/auth/cloud-platform"],
        quota_project_id=project,
    )
    credentials.refresh(Request())
    print("ADC authentication succeeded.", flush=True)
    session = AuthorizedSession(credentials, max_refresh_attempts=0)
    try:
        service_url = (
            f"https://serviceusage.googleapis.com/v1/projects/{project}/services/{SERVICE}"
        )
        service = checked_json(session.get(service_url, timeout=15, allow_redirects=False))
        if service.get("state") != "ENABLED":
            raise RuntimeError(f"{SERVICE} is not enabled for {project}.")
        print(f"{SERVICE} is enabled for {project}.", flush=True)
        return session
    except Exception:
        session.close()
        raise


def validate_wav(data):
    with wave.open(io.BytesIO(data), "rb") as audio:
        frames = audio.getnframes()
        if audio.getnchannels() != 1 or audio.getsampwidth() != 2 or frames == 0:
            raise ValueError("Expected a nonempty mono, 16-bit PCM WAV.")
        if len(audio.readframes(frames)) != frames * 2:
            raise ValueError("WAV contains a truncated data chunk.")


def synthesize(session, item, language="en-US", speaking_rate=0.9, volume_gain_db=None):
    text = item["text"]
    reading = (
        {"ssml": f'<speak><say-as interpret-as="characters">{escape(text)}</say-as></speak>'}
        if item["kind"] == "letter"
        else {"text": text}
    )
    response = checked_json(session.post(SYNTHESIZE, timeout=30, allow_redirects=False, json={
        "input": reading,
        "voice": {"languageCode": language,
                  "name": JAPANESE_VOICE if language == "ja-JP" else VOICE},
        "audioConfig": {
            "audioEncoding": "LINEAR16", "speakingRate": speaking_rate,
            **({"volumeGainDb": volume_gain_db} if volume_gain_db is not None else {}),
        },
    }))
    data = base64.b64decode(response["audioContent"], validate=True)
    validate_wav(data)
    return data


def write_new(path, data):
    # Publish a complete file without replacing a clip another run created.
    with tempfile.TemporaryDirectory(dir=path.parent) as directory:
        pending = Path(directory) / path.name
        pending.write_bytes(data)
        if os.name == "nt":
            # Windows rename fails if the destination already exists.
            pending.rename(path)
        else:
            os.link(pending, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", default=PROJECT)
    parser.add_argument("--language", choices=("en-US", "ja-JP"), default="en-US")
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--speaking-rate", type=float, default=0.9)
    parser.add_argument("--volume-gain-db", type=float)
    parser.add_argument("--limit", type=int, default=6,
                        help="Maximum new synthesis requests, with no automatic retries.")
    parser.add_argument("--clip", action="append", metavar="ID",
                        help="Generate only this manifest ID. Repeat for multiple clips.")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--preflight-only", action="store_true")
    mode.add_argument("--list", action="store_true",
                      help="List selected clips without ADC or a network request.")
    args = parser.parse_args()
    if args.limit < 0:
        parser.error("--limit must be nonnegative.")
    if not 0.25 <= args.speaking_rate <= 2.0:
        parser.error("--speaking-rate must be between 0.25 and 2.0.")
    if args.volume_gain_db is not None and not -96 <= args.volume_gain_db <= 16:
        parser.error("--volume-gain-db must be between -96 and 16.")
    custom_audio = args.speaking_rate != 0.9 or args.volume_gain_db is not None
    if custom_audio and args.output is None and not (
            args.list or args.preflight_only):
        parser.error("Specify a separate --output for a changed speaking rate or gain.")
    japanese = args.language == "ja-JP"
    manifest = args.manifest or (JAPANESE_MANIFEST if japanese else ASSET_DIR / "samples.json")
    output_dir = args.output or (JAPANESE_ASSET_DIR if japanese else ASSET_DIR)
    if custom_audio and not (args.list or args.preflight_only):
        protected = (ASSET_DIR, JAPANESE_ASSET_DIR, ASSET_DIR.with_name("hiragana"))
        if args.volume_gain_db is not None:
            protected += tuple(ASSET_DIR.with_name(name) for name in (
                "japanese_tts_08", "japanese_tts_08_adjusted",
                "japanese_tts_08_full", "japanese_tts_08_full_adjusted",
            ))
        if output_dir.resolve() in {path.resolve() for path in protected}:
            parser.error("Custom audio requires a separate output directory.")
    items = [] if args.preflight_only else read_manifest(manifest)
    if any((item["kind"] == "kana") != japanese for item in items):
        parser.error("The manifest clip kinds must match the selected language.")
    if args.clip and not args.preflight_only:
        selected = set(args.clip)
        unknown = selected - {item["id"] for item in items}
        if unknown:
            parser.error(f"Unknown clip ID: {', '.join(sorted(unknown))}")
        items = [item for item in items if item["id"] in selected]
    if args.list:
        for item in items:
            print(f"{item['id']}\t{item['text']}")
        return
    pending = []
    for item in items:
        output = output_dir / f"{item['id']}.wav"
        if output.exists():
            validate_wav(output.read_bytes())
            print(f"Reusing {output}")
        else:
            pending.append((item, output))
    if len(pending) > args.limit:
        raise ValueError(f"{len(pending)} clips would exceed the request limit ({args.limit}).")
    if not pending and not args.preflight_only:
        return
    with preflight(args.project) as session:
        for item, output in pending:
            data = synthesize(session, item, args.language, args.speaking_rate, args.volume_gain_db)
            output.parent.mkdir(parents=True, exist_ok=True)
            write_new(output, data)
            print(f"Generated {output}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except DefaultCredentialsError:
        print("DefaultCredentialsError: No usable ADC. Check the configured "
              "credential source or run gcloud auth application-default login.",
              file=sys.stderr)
        sys.exit(1)
    except (RefreshError, TransportError, RequestException) as error:
        print(f"{type(error).__name__}: Credential refresh or HTTPS request "
              "failed. Check ADC and access to the Google API hosts.",
              file=sys.stderr)
        sys.exit(1)
    except Exception as error:
        print(f"{type(error).__name__}: {error}", file=sys.stderr)
        sys.exit(1)
