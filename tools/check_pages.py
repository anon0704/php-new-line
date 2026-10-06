"""Check that each one-page block of the presentation really fits on one page.

Usage:  python tools/check_pages.py
Renders the decision sheet, the evidence index and each of the five-point pages
on its own and counts the PDF pages. Any block that needs more than one page is
reported, and the script exits with status 1.
"""

from __future__ import annotations

import io
import re
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_docs as b  # noqa: E402

SOURCE = b.ROOT / "docs" / "eric" / "presentation.md"


def blocks(text: str) -> list[tuple[str, str]]:
    """Return (name, markdown) for each top-level one-page block."""
    out = []
    marks = [(m.start(), m.group(1)) for m in re.finditer(r"^::: (front|back|point|evidence)\s*$", text, re.M)]
    for idx, (start, name) in enumerate(marks):
        end = marks[idx + 1][0] if idx + 1 < len(marks) else len(text)
        if name != "evidence":
            out.append((name, text[start:end]))
    return out


def main() -> int:
    text = io.open(SOURCE, encoding="utf-8").read()
    tmp = Path(tempfile.mkdtemp())
    bad = 0
    counts: dict[str, int] = {}
    for name, md in blocks(text):
        counts[name] = counts.get(name, 0) + 1
        label = f"{name} {counts[name]}"
        html_path = tmp / f"{name}{counts[name]}.html"
        pdf_path = tmp / f"{name}{counts[name]}.pdf"
        html_path.write_text(b.page(b.convert(md), label, "presentation"), encoding="utf-8")
        if not b.to_pdf(html_path, pdf_path):
            print(f"{label}: PDF not written")
            bad += 1
            continue
        pages = len(re.findall(rb"/Type\s*/Page[^s]", pdf_path.read_bytes()))
        print(f"{label}: {pages} page(s)")
        if pages != 1:
            bad += 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
