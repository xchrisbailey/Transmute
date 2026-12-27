#!/usr/bin/env python3
"""Check the built Rubric site in site/public/ without third-party packages."""

from html.parser import HTMLParser
from pathlib import Path
import re
import unittest
from urllib.parse import unquote, urlsplit


SITE = Path(__file__).resolve().parents[1] / "site"
PUBLIC = SITE / "public"


class Page(HTMLParser):
    def __init__(self, text):
        super().__init__()
        self.elements = []
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        self.elements.append((tag, dict(attrs)))


def parse_srcset(value):
    refs = []
    for candidate in value.split(","):
        parts = candidate.strip().split()
        if parts:
            refs.append(parts[0])
    return refs


def resolve_local_target(source, url_path):
    if not url_path:
        return source
    decoded = unquote(url_path)
    if decoded.startswith("/"):
        return (PUBLIC / decoded.lstrip("/")).resolve()
    return (source.parent / decoded).resolve()


class PublishedSiteTests(unittest.TestCase):
    def setUp(self):
        index = PUBLIC / "index.html"
        if not index.is_file():
            self.fail(
                f"Missing {index}; run `rubric build -r site --clean --minify --strict` first."
            )

    def test_published_page_has_metadata_semantics_and_resolvable_local_links(self):
        index = PUBLIC / "index.html"
        html = index.read_text(encoding="utf-8")
        page = Page(html)
        elements = page.elements
        self.assertEqual(sum(tag == "h1" for tag, _ in elements), 1)
        self.assertEqual(sum(tag == "main" for tag, _ in elements), 1)
        html_attrs = next(a for t, a in elements if t == "html")
        self.assertEqual((html_attrs.get("lang"), html_attrs.get("data-font")), ("en", "geist"))
        self.assertRegex(html, r"<title>[^<]+</title>")
        for name in ("description", "viewport"):
            self.assertTrue(any(a.get("name") == name and a.get("content") for _, a in elements))
        for name in ("og:title", "og:description", "og:image", "og:url"):
            self.assertTrue(any(a.get("property") == name and a.get("content") for _, a in elements))
        self.assertTrue(any(t == "link" and a.get("rel") == "canonical" for t, a in elements))
        self.assertTrue(any(t == "noscript" for t, _ in elements))
        self.assertTrue(any(a.get("aria-live") == "polite" for _, a in elements))
        ids = [a["id"] for _, a in elements if "id" in a]
        self.assertEqual(len(ids), len(set(ids)), "Duplicate anchor IDs")

        links = []
        for tag, attrs in elements:
            if tag == "img":
                self.assertIn("alt", attrs)
            for key in ("src", "href"):
                if key in attrs:
                    links.append((index, attrs[key]))
            if "srcset" in attrs:
                for ref in parse_srcset(attrs["srcset"]):
                    links.append((index, ref))
        for css in PUBLIC.rglob("*.css"):
            links.extend(
                (css, ref)
                for ref in re.findall(r"url\(['\"]?([^)'\"]+)", css.read_text(encoding="utf-8"))
            )

        public_root = PUBLIC.resolve()
        for source, ref in links:
            url = urlsplit(ref)
            if url.scheme or url.netloc:
                continue
            target = resolve_local_target(source, url.path)
            if target.is_dir():
                target = target / "index.html"
            self.assertTrue(target.is_relative_to(public_root), f"Escapes site/public: {ref}")
            self.assertTrue(target.is_file(), f"Missing local asset: {ref}")
            if url.fragment and target.suffix == ".html":
                target_ids = [a.get("id") for _, a in Page(target.read_text(encoding="utf-8")).elements]
                self.assertIn(unquote(url.fragment), target_ids, f"Missing anchor: {ref}")
        self.assertIn("https://github.com/xchrisbailey/Transmute", html)

    def test_social_preview_is_a_published_local_image(self):
        page = Page((PUBLIC / "index.html").read_text(encoding="utf-8"))
        metadata = {a.get("property"): a.get("content") for t, a in page.elements if t == "meta"}
        canonical = next(a["href"] for t, a in page.elements if t == "link" and a.get("rel") == "canonical")
        self.assertEqual(metadata["og:url"], canonical)
        self.assertTrue(metadata["og:image"].startswith(canonical))
        image = PUBLIC / metadata["og:image"][len(canonical):].lstrip("/")
        self.assertTrue(image.is_file(), "Social card must be inside site/public")
        self.assertTrue(image.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"))

    def test_site_css_takes_every_colour_from_bedrock_tokens(self):
        css = re.sub(
            r"/\*.*?\*/",
            "",
            (SITE / "assets" / "site.css").read_text(encoding="utf-8"),
            flags=re.S,
        )
        values = re.findall(r"[\w-]+\s*:\s*([^;{}]+)", css)
        literals = [v.strip() for v in values if re.search(r"#[0-9a-fA-F]{3,8}\b|\b(?:rgba?|hsla?|oklch)\(", v)]
        self.assertEqual(literals, [], "site.css must use var(--bedrock-*) colours")


if __name__ == "__main__":
    unittest.main()
