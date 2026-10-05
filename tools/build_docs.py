"""Turn the Markdown documents written for Eric into styled HTML and PDF.

Usage:  python tools/build_docs.py
Needs only the Python standard library and Microsoft Edge (for the PDF step).
The Markdown subset handled is the one these documents use: headings, bullet and
numbered lists (one nesting level), tables, bold, italic, code, links, block
quotes, horizontal rules and ":::name" ... ":::" blocks, which become
<div class="name"> so a layout (a sheet, a box) can be styled.
"""

from __future__ import annotations

import html
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EDGE_PATHS = [
    Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
]

# source markdown, stylesheet name, page title
DOCUMENTS = [
    ("docs/eric/01-one-page.md", "sheet", "New monthly service: decision sheet"),
    ("docs/eric/02-slides.md", "slides", "New monthly service: slides"),
    ("docs/eric/03-research-report.md", "report", "Industry analysis and recommendation"),
]


def inline(text: str) -> str:
    """Convert inline Markdown to HTML."""
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r'<a href="\2">\1</a>', text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![*\w])\*([^*\n]+)\*(?![*\w])", r"<em>\1</em>", text)
    text = text.replace("&lt;br&gt;", "<br>")
    return text


def split_row(line: str) -> list[str]:
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


def convert(markdown_text: str) -> str:
    """Convert the Markdown subset to an HTML fragment."""
    lines = markdown_text.replace("\r\n", "\n").split("\n")
    out: list[str] = []
    paragraph: list[str] = []
    list_stack: list[str] = []  # "ul" / "ol", outermost first
    i = 0

    def flush_paragraph() -> None:
        if paragraph:
            out.append("<p>" + inline(" ".join(paragraph)) + "</p>")
            paragraph.clear()

    def close_lists(to_depth: int = 0) -> None:
        while len(list_stack) > to_depth:
            out.append("</li></" + list_stack.pop() + ">")

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            flush_paragraph()
            close_lists()
            i += 1
            continue

        block = re.match(r"^:::\s*([\w -]*)$", stripped)
        if block:
            flush_paragraph()
            close_lists()
            name = block.group(1).strip()
            out.append(f'<div class="{name}">' if name else "</div>")
            i += 1
            continue

        heading = re.match(r"^(#{1,4})\s+(.*)$", stripped)
        if heading:
            flush_paragraph()
            close_lists()
            level = len(heading.group(1))
            out.append(f"<h{level}>{inline(heading.group(2))}</h{level}>")
            i += 1
            continue

        if re.match(r"^-{3,}$", stripped):
            flush_paragraph()
            close_lists()
            out.append("<hr>")
            i += 1
            continue

        if stripped.startswith("|") and i + 1 < len(lines) and re.match(r"^\s*\|[\s:|-]+\|\s*$", lines[i + 1]):
            flush_paragraph()
            close_lists()
            header = split_row(stripped)
            out.append("<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in header) + "</tr></thead><tbody>")
            i += 2
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = split_row(lines[i])
                out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in cells) + "</tr>")
                i += 1
            out.append("</tbody></table>")
            continue

        if stripped.startswith(">"):
            flush_paragraph()
            close_lists()
            quote: list[str] = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                quote.append(lines[i].strip().lstrip(">").strip())
                i += 1
            out.append("<blockquote><p>" + inline(" ".join(quote)) + "</p></blockquote>")
            continue

        item = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", line)
        if item:
            flush_paragraph()
            depth = 1 if len(item.group(1)) < 2 else 2
            kind = "ul" if item.group(2) in "-*" else "ol"
            if len(list_stack) > depth:
                close_lists(depth)
            if len(list_stack) == depth:
                if list_stack[-1] != kind:
                    close_lists(depth - 1)
                    out.append(f"<{kind}><li>")
                    list_stack.append(kind)
                else:
                    out.append("</li><li>")
            else:
                while len(list_stack) < depth:
                    out.append(f"<{kind}><li>")
                    list_stack.append(kind)
            out.append(inline(item.group(3)))
            i += 1
            continue

        if list_stack and line.startswith("  "):
            out.append(" " + inline(stripped))
            i += 1
            continue

        close_lists()
        paragraph.append(stripped)
        i += 1

    flush_paragraph()
    close_lists()
    return "\n".join(out)


def page(body: str, title: str, style: str) -> str:
    css = (ROOT / "tools" / f"{style}.css").read_text(encoding="utf-8")
    return (
        "<!doctype html>\n<html lang=\"en\"><head><meta charset=\"utf-8\">"
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
        f"<title>{html.escape(title)}</title>\n<style>\n{css}\n</style></head>\n"
        f"<body class=\"{style}\">\n{body}\n</body></html>\n"
    )


def to_pdf(html_path: Path, pdf_path: Path) -> bool:
    edge = next((p for p in EDGE_PATHS if p.exists()), None)
    if edge is None:
        print("  Edge not found; PDF skipped")
        return False
    subprocess.run(
        [
            str(edge),
            "--headless=new",
            "--disable-gpu",
            "--no-pdf-header-footer",
            f"--print-to-pdf={pdf_path}",
            html_path.as_uri(),
        ],
        check=False,
        capture_output=True,
        timeout=120,
    )
    return pdf_path.exists()


def main() -> int:
    failed = False
    for source, style, title in DOCUMENTS:
        src = ROOT / source
        if not src.exists():
            print(f"missing: {source}")
            failed = True
            continue
        html_path = src.with_suffix(".html")
        pdf_path = src.with_suffix(".pdf")
        html_path.write_text(page(convert(src.read_text(encoding="utf-8")), title, style), encoding="utf-8")
        ok = to_pdf(html_path, pdf_path)
        print(f"{source}: html written, pdf {'written' if ok else 'NOT written'}")
        failed = failed or not ok
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
