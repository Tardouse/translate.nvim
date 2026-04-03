#!/usr/bin/env python3

import argparse
import http.cookiejar
import json
import os
import re
import socket
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import quote_plus, urlencode, urlsplit
from urllib.request import HTTPCookieProcessor, Request, build_opener, urlopen


USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) "
    "AppleWebKit/537.36 (KHTML, like Gecko) "
    "Chrome/124.0.0.0 Safari/537.36"
)
APP_VERSION = USER_AGENT.replace("Mozilla/", "", 1)


class TranslateError(RuntimeError):
    pass


def normalize_locale(code):
    if code is None:
        return None

    code = str(code).strip()
    if not code:
        return None

    if code.lower() == "auto":
        return "auto"

    parts = code.replace("_", "-").split("-")
    normalized = []
    for index, part in enumerate(parts):
        if index == 0:
            normalized.append(part.lower())
        elif len(part) == 4:
            normalized.append(part[:1].upper() + part[1:].lower())
        elif len(part) in (2, 3):
            normalized.append(part.upper())
        else:
            normalized.append(part.lower())
    return "-".join(normalized)


def base_language(code):
    normalized = normalize_locale(code)
    if not normalized or normalized == "auto":
        return normalized
    return normalized.split("-", 1)[0]


def detect_system_locale():
    for key in ("LC_ALL", "LC_MESSAGES", "LANG"):
        value = os.environ.get(key)
        if not value:
            continue

        locale_code = value.split(".", 1)[0].split("@", 1)[0]
        if locale_code.upper() in {"C", "POSIX"}:
            continue

        normalized = normalize_locale(locale_code)
        if normalized:
            return normalized

    return None


def build_accept_language(locale_code):
    normalized = normalize_locale(locale_code)
    base = base_language(normalized)
    entries = []

    if normalized:
        entries.append(normalized)
    if base and base != normalized:
        entries.append(f"{base};q=0.9")
    if normalized != "en-US":
        entries.append("en-US;q=0.8")
    if base != "en":
        entries.append("en;q=0.7")

    return ",".join(entries or ["en-US", "en;q=0.9"])


def create_cookie_opener():
    return build_opener(HTTPCookieProcessor(http.cookiejar.CookieJar()))


def http_request(url, data=None, headers=None, opener=None, return_info=False):
    headers = dict(headers or {})
    headers.setdefault("User-Agent", USER_AGENT)

    if data is not None:
        if isinstance(data, dict):
            data = urlencode(data).encode("utf-8")
        elif isinstance(data, str):
            data = data.encode("utf-8")

    request = Request(url, data=data, headers=headers)
    open_fn = opener.open if opener else urlopen

    try:
        with open_fn(request, timeout=8) as response:
            charset = response.headers.get_content_charset() or "utf-8"
            body = response.read().decode(charset, errors="replace")
            if return_info:
                return {
                    "body": body,
                    "url": response.geturl(),
                    "headers": response.headers,
                }
            return body
    except (URLError, HTTPError, socket.timeout) as exc:
        raise TranslateError(str(exc)) from exc


def map_google_locale(code):
    normalized = normalize_locale(code)
    if normalized in (None, "auto"):
        return "auto"

    if normalized in {"zh-CN", "zh-SG"}:
        return "zh-CN"
    if normalized in {"zh-TW", "zh-HK", "zh-MO"}:
        return "zh-TW"
    return base_language(normalized)


class GoogleTranslator:
    def translate(self, source_lang, target_lang, text):
        sl = map_google_locale(source_lang)
        tl = map_google_locale(target_lang)
        url = (
            "https://translate.googleapis.com/translate_a/single"
            f"?client=gtx&sl={sl}&tl={tl}&dt=t&q={quote_plus(text)}"
        )
        payload = json.loads(http_request(url))
        parts = payload[0] if payload and payload[0] else []
        translation = "".join(item[0] for item in parts if item and item[0])
        if not translation:
            raise TranslateError("Google translation result is empty")
        return translation


class BingTranslator:
    def __init__(self):
        self.opener = create_cookie_opener()
        self.translate_seq = 1
        self.system_locale = detect_system_locale()
        self.page_url = self.get_page_url()
        self.accept_language = build_accept_language(self.system_locale)

    def get_page_url(self):
        if base_language(self.system_locale) == "zh":
            return "https://cn.bing.com/translator/"
        return "https://www.bing.com/translator/"

    def extract_config(self):
        response = http_request(
            self.page_url,
            headers={
                "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
                "Accept-Language": self.accept_language,
            },
            opener=self.opener,
            return_info=True,
        )
        page = response["body"]

        abuse_match = re.search(
            r"params_AbusePreventionHelper\s*=\s*\[(\d+),\"([^\"]+)\",(\d+)\]",
            page,
        )
        ig_match = re.search(r'_G=\{.*?IG:"([A-Z0-9]+)"', page)
        iid_match = re.search(r'data-iid="([^"]+)"', page)

        if not abuse_match or not ig_match or not iid_match:
            raise TranslateError("Failed to extract Bing translator configuration")

        iid = re.sub(r"[^A-Za-z0-9._-]+$", "", iid_match.group(1))
        if not iid:
            raise TranslateError("Failed to extract Bing translator IID")

        page_url = response["url"]
        page_origin = urlsplit(page_url)

        return {
            "key": abuse_match.group(1),
            "token": abuse_match.group(2),
            "ig": ig_match.group(1),
            "iid": iid,
            "page_url": page_url,
            "translate_url": f"{page_origin.scheme}://{page_origin.netloc}/ttranslatev3?isVertical=1",
        }

    def map_locale(self, code, allow_auto=False):
        normalized = normalize_locale(code)
        if normalized in (None, "auto"):
            return "auto-detect" if allow_auto else None

        if base_language(normalized) == "zh":
            if normalized in {"zh-TW", "zh-HK", "zh-MO"}:
                return "zh-Hant"
            return "zh-Hans"

        special_locales = {
            "en-GB",
            "fr-CA",
            "iu-Latn",
            "pt-PT",
            "sr-Cyrl",
            "sr-Latn",
            "tlh-Latn",
        }
        if normalized in special_locales:
            return normalized

        return base_language(normalized)

    def translate(self, source_lang, target_lang, text):
        sl = self.map_locale(source_lang, allow_auto=True)
        tl = self.map_locale(target_lang)
        if not tl:
            raise TranslateError("Bing target language is invalid")

        cfg = self.extract_config()
        url = (
            f"{cfg['translate_url']}&IG={cfg['ig']}"
            f"&IID={quote_plus(cfg['iid'])}"
            f"&SFX={self.translate_seq}"
        )
        headers = {
            "Accept": "application/json, text/plain, */*",
            "Accept-Language": self.accept_language,
            "Content-Type": "application/x-www-form-urlencoded",
            "Origin": f"{urlsplit(cfg['page_url']).scheme}://{urlsplit(cfg['page_url']).netloc}",
            "Referer": cfg["page_url"],
        }
        data = urlencode(
            {
                "fromLang": sl,
                "to": tl,
                "text": text,
            }
        ) + "&" + urlencode({"token": cfg["token"], "key": cfg["key"]})
        response = http_request(url, data=data, headers=headers, opener=self.opener)
        self.translate_seq += 1

        try:
            payload = json.loads(response)
        except json.JSONDecodeError as exc:
            raise TranslateError(f"Bing translation response is invalid: {response[:160]}") from exc

        result = ""
        if isinstance(payload, list) and payload:
            translations = payload[0].get("translations", []) if isinstance(payload[0], dict) else []
            if translations and isinstance(translations[0], dict):
                result = translations[0].get("text", "").strip()

        if not result:
            raise TranslateError("Bing translation result is empty")
        return result


ENGINES = {
    "google": GoogleTranslator,
    "bing": BingTranslator,
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--engine", required=True, choices=sorted(ENGINES))
    parser.add_argument("--source-lang", default="auto")
    parser.add_argument("--target-lang", required=True)
    parser.add_argument("text")
    args = parser.parse_args()
    try:
        engine = ENGINES[args.engine]()
        translation = engine.translate(args.source_lang, args.target_lang, args.text)
        sys.stdout.write(json.dumps({"translation": translation}, ensure_ascii=False))
    except Exception as exc:
        sys.stderr.write(str(exc))
        sys.exit(1)


if __name__ == "__main__":
    main()
