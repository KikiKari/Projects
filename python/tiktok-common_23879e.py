#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "fa0b6af7d6b0f287080dee907cbc92b941c2143df913b3dfedbd3897144cc78d", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "python"}
# tiktok-common.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""Shared TikTok LIVE safety contract: handle normalization, per-CPU load
preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
validation, and normalized extractor statuses.
"""

import json
import math
import os
import re
import sys
from collections.abc import Mapping
from urllib.parse import urlsplit


DEFAULT_MAX_LOAD_PER_CPU = 1.5
USERNAME_PATTERN = re.compile(r"^[A-Za-z0-9._]{1,24}$")
FAILURE_STATUSES = {
    "offline",
    "restricted",
    "overloaded",
    "dependency_missing",
    "technical_error",
}


def _js_truthy(value):
    if value is None or value is False:
        return False
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return value != 0 and not (isinstance(value, float) and math.isnan(value))
    if isinstance(value, str):
        return len(value) > 0
    return True


def _js_string(value):
    if value is None:
        return "null"
    if value is True:
        return "true"
    if value is False:
        return "false"
    if isinstance(value, str):
        return value
    if isinstance(value, (int, float)):
        if isinstance(value, float):
            if math.isnan(value):
                return "NaN"
            if math.isinf(value):
                return "Infinity" if value > 0 else "-Infinity"
            if value == 0:
                return "0"
            if value.is_integer():
                return str(int(value))
        return str(value)
    if isinstance(value, (list, tuple)):
        return ",".join("" if item is None else _js_string(item) for item in value)
    return "[object Object]"


def _js_number(value):
    if value is None:
        return 0.0
    if value is True:
        return 1.0
    if value is False:
        return 0.0
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        text = value.strip()
        if not text:
            return 0.0
        if text in ("Infinity", "+Infinity"):
            return math.inf
        if text == "-Infinity":
            return -math.inf
        try:
            if re.fullmatch(r"0[xX][0-9a-fA-F]+", text):
                return float(int(text, 16))
            if re.fullmatch(r"0[bB][01]+", text):
                return float(int(text, 2))
            if re.fullmatch(r"0[oO][0-7]+", text):
                return float(int(text, 8))
            return float(text)
        except ValueError:
            return math.nan
    if isinstance(value, (list, tuple)):
        return _js_number(_js_string(value))
    return math.nan


def _get_property(value, key, default=None):
    if isinstance(value, Mapping):
        return value.get(key, default)
    return getattr(value, key, default)


def _spread_properties(value):
    if isinstance(value, Mapping):
        return dict(value)
    try:
        return dict(vars(value))
    except (TypeError, AttributeError):
        return {}


def _json_line(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def normalizeUsername(raw):
    username = _js_string(raw if _js_truthy(raw) else "").strip()
    username = re.sub(r"^@+", "", username)
    if not USERNAME_PATTERN.fullmatch(username):
        raise ValueError(
            "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores"
        )
    return username


def loadState(env=None):
    if env is None:
        env = os.environ

    cpu_count = max(1, os.cpu_count() or 1)
    if "TIKTOK_TEST_LOAD_PER_CPU" not in env:
        observed = os.getloadavg()[0] / cpu_count
    else:
        observed = _js_number(env["TIKTOK_TEST_LOAD_PER_CPU"])

    if "TIKTOK_MAX_LOAD_PER_CPU" not in env:
        maximum = DEFAULT_MAX_LOAD_PER_CPU
    else:
        maximum = _js_number(env["TIKTOK_MAX_LOAD_PER_CPU"])

    if not math.isfinite(observed) or not math.isfinite(maximum) or maximum <= 0:
        raise ValueError("Invalid TikTok load configuration")

    return {
        "overloaded": observed > maximum,
        "loadPerCpu": observed,
        "maximum": maximum,
    }


def enforceLoadLimit(method):
    state = loadState()
    if not state["overloaded"]:
        return state

    payload = {
        "status": "overloaded",
        "method": method,
        "loadPerCpu": float(f"{state['loadPerCpu']:.3f}"),
        "maximum": state["maximum"],
        "message": "Host is overloaded; retry on another node or later",
    }
    sys.stderr.write(_json_line(payload) + "\n")
    raise SystemExit(75)


def liveHrefSelectors(username):
    href = f"/@{username}/live"
    return [f'a[href="{href}"]', f'a[href^="{href}?"]']


def _parse_url(value):
    text = _js_string(value).strip()
    parsed = urlsplit(text)
    if not parsed.scheme or not parsed.netloc:
        raise ValueError("Invalid URL")
    hostname = parsed.hostname
    if hostname is None:
        raise ValueError("Invalid URL")
    # Accessing port also validates malformed and out-of-range port numbers.
    _ = parsed.port
    return parsed, hostname.lower()


def isAllowedStreamUrl(value):
    try:
        parsed, hostname = _parse_url(value)
        return (
            parsed.scheme.lower() == "https"
            and ".flv" in parsed.path.lower()
            and re.search(r"(^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$", hostname)
            is not None
        )
    except (TypeError, ValueError, UnicodeError):
        return False


def isSuccessfulStreamResponse(status, value):
    return (
        isinstance(status, int)
        and not isinstance(status, bool)
        and 200 <= status < 300
        and isAllowedStreamUrl(value)
    )


# Order matters: longer keys first so `_uhd_60` never matches as `hd_60`/`hd`.
QUALITY_URL_PATTERN = re.compile(r"_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)")


def qualityKeyFromUrl(value):
    try:
        parsed, _ = _parse_url(value)
        match = QUALITY_URL_PATTERN.search(parsed.path.lower())
        return match.group(1) if match else None
    except (TypeError, ValueError, UnicodeError):
        return None


def normalizeExtractorResult(value, method, username):
    technical_error = {
        "success": False,
        "status": "technical_error",
        "method": method,
        "username": username,
        "message": "invalid extractor result",
    }

    if value is None or isinstance(value, (list, tuple, str, bytes, int, float, bool)):
        return technical_error

    success = _get_property(value, "success")
    status = _get_property(value, "status")

    if success is True:
        if status != "live" or not isAllowedStreamUrl(_get_property(value, "url")):
            return technical_error
        result = _spread_properties(value)
        result.update(success=True, status="live")
        return result

    if success is not False:
        return technical_error

    result = _spread_properties(value)
    result.update(
        success=False,
        status=status if isinstance(status, str) and status in FAILURE_STATUSES else "technical_error",
        method=(
            _get_property(value, "method")
            if isinstance(_get_property(value, "method"), str)
            else method
        ),
        username=(
            _get_property(value, "username")
            if isinstance(_get_property(value, "username"), str)
            else username
        ),
    )
    result.pop("url", None)
    result.pop("streams", None)
    result.pop("allUrls", None)
    return result


def classifyFinalFailure(results):
    statuses = set()
    for result in results:
        status = _get_property(result, "status") if _js_truthy(result) else None
        if isinstance(status, str) and status in FAILURE_STATUSES:
            statuses.add(status)

    if "overloaded" in statuses:
        return "overloaded"
    if "restricted" in statuses:
        return "restricted"
    if "technical_error" in statuses:
        return "technical_error"
    if "offline" in statuses:
        return "offline"
    if "dependency_missing" in statuses:
        return "dependency_missing"
    return "technical_error"


def exitCodeForResult(result):
    if (
        _js_truthy(result)
        and _get_property(result, "success") is True
        and _get_property(result, "status") == "live"
    ):
        return 0
    if _js_truthy(result) and _get_property(result, "status") == "overloaded":
        return 75
    if _js_truthy(result) and _get_property(result, "status") in ("offline", "restricted"):
        return 1
    return 2


def classifyDirectLiveState(args):
    username = args.get("username")
    current_path = args.get("currentPath")
    title = args.get("title")
    body_text = args.get("bodyText")
    successful_stream_response = args.get("successfulStreamResponse")

    expected_path = f"/@{_js_string(username)}/live"
    if current_path != expected_path:
        return {"status": "offline", "reason": "target live page redirected"}
    if _js_truthy(successful_stream_response):
        return {"status": "live", "reason": "successful TikTok CDN stream response"}

    body = _js_string(body_text if _js_truthy(body_text) else "")
    normalized_body = re.sub(r"\s+", " ", body).lower()
    normalized_title = _js_string(title if _js_truthy(title) else "").lower()
    account_live_title = f"(@{_js_string(username).lower()}) is live" in normalized_title

    ended_markers = [
        "live has ended",
        "das live ist beendet",
        "live wurde beendet",
        "dieses live ist beendet",
        "stream has ended",
    ]
    if any(marker in normalized_body for marker in ended_markers):
        return {"status": "offline", "reason": "target live page reports ended stream"}

    restriction_markers = [
        "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
        "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
        "bei tiktok anmelden",
        "melde dich an für das volle live-erlebnis",
        "melde dich an für das vollständige erlebnis",
        "this live may contain content that could be uncomfortable",
        "log in to tiktok",
        "log in for the full live experience",
        "mature content",
        "age-restricted",
        "viewer discretion",
    ]
    if account_live_title and any(marker in normalized_body for marker in restriction_markers):
        return {
            "status": "restricted",
            "reason": "target live page requires authentication",
        }
    if account_live_title:
        return {
            "status": "restricted",
            "reason": "target is live but no accessible media response was available",
        }
    return {"status": "offline", "reason": "no account-specific live signal"}


def forcedOffline(method, username):
    if os.environ.get("TIKTOK_TEST_OFFLINE") != "1":
        return False

    payload = {
        "success": False,
        "status": "offline",
        "method": method,
        "username": username,
        "message": "forced offline test mode",
    }
    sys.stderr.write(_json_line(payload) + "\n")
    return True
