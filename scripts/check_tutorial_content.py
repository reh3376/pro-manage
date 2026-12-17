#!/usr/bin/env python3
"""Content checker for a repo-tutorial deck (skills/repo-tutorial/references/content-standard.md).

The build checks (check_tutorial_build.py) prove the page was built correctly. This script
checks the deck source against the content standard, so every tutorial has the same shape as
https://reh3376.github.io/forge/: a title slide with a Last verified line, the landing fork,
the table of contents, two tracks of numbered sections that each open with a pinned heading
and a Nav line, Honest State slides, sources in speaker notes, and links that land.

Errors (exit 1) break the standard. Warnings are worth fixing but do not fail the run unless
--strict is given. Pure stdlib; runs locally (``make lint-tutorial``) and in CI.

Usage:
    python3 scripts/check_tutorial_content.py [--repo PATH] [--strict]
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys
from dataclasses import dataclass, field

FIXED_PINS = ("landing-fork", "table-of-contents", "end-user-path")
GENERATED_IDS = re.compile(r"^(glossary(-[a-z0-9_-]+|-top)?|diagram-\d{2,}|figure-\d{2,})$")
OPENER = re.compile(r"^(?P<track>[FU])(?P<num>\d+) · (?P<title>\S.*)$")
PIN = re.compile(r"<!--\s*\.slide:\s*id=\"([^\"]+)\"\s*-->")
HEADING = re.compile(r"^(#{1,6})[ \t]+(.+?)\s*$")
FENCE = re.compile(r"^\s{0,3}(`{3,}|~{3,})")
LINK = re.compile(r"\]\(#([^)\s]+)\)")
NOTE = re.compile(r"^note:\s*$", re.MULTILINE)
NAV = re.compile(r"^\*\*Nav\*\*:(?P<rest>.*)$", re.MULTILINE)
PLACEHOLDER = re.compile(r"\bTODO\b")
EXEMPT_FROM_HONEST = re.compile(r"\b(contributing|conclusion)\b", re.IGNORECASE)
SUMMARY_SLIDE = re.compile(r"\b(honest|recap)\b", re.IGNORECASE)


@dataclass
class Finding:
    level: str  # "ERROR" or "WARN"
    code: str
    line: int
    message: str


@dataclass
class Chunk:
    index: int
    start_line: int  # 1-based line of the chunk's first line in the deck file
    text: str
    pin: str | None = None
    headings: list[tuple[int, str, int]] = field(default_factory=list)  # (level, text, line)


@dataclass
class Section:
    track: str
    num: int
    title: str
    pin: str | None
    chunk: Chunk
    line: int
    chunks: list[Chunk] = field(default_factory=list)


def strip_fences(lines: list[str]) -> list[str | None]:
    """Return the lines with fenced-code lines replaced by None."""
    out: list[str | None] = []
    fence = None
    for line in lines:
        m = FENCE.match(line)
        if m:
            marker = m.group(1)[0]
            if fence is None:
                fence = marker
            elif marker == fence:
                fence = None
            out.append(None)
            continue
        out.append(None if fence is not None else line)
    return out


def parse(deck: str) -> tuple[list[Chunk], int]:
    """Split the deck into chunks the way the builder does, keeping line numbers."""
    offset = 0
    front = re.match(r"^---\n[\s\S]*?\n---\n+", deck)
    if front:
        offset = front.group(0).count("\n")
        deck = deck[front.end() :]
    chunks: list[Chunk] = []
    line_no = offset + 1
    for i, text in enumerate(deck.split("\n---\n")):
        chunk = Chunk(index=i, start_line=line_no, text=text)
        pin = PIN.search(text)
        if pin:
            chunk.pin = pin.group(1)
        lines = text.split("\n")
        for j, line in enumerate(strip_fences(lines)):
            if line is None:
                continue
            h = HEADING.match(line)
            if h:
                chunk.headings.append((len(h.group(1)), h.group(2), line_no + j))
        chunks.append(chunk)
        line_no += text.count("\n") + 2  # the chunk's lines plus the separator line
    return chunks, offset


def prose_lines(deck: str) -> list[tuple[int, str]]:
    """Lines outside fenced code, with 1-based numbers, inline code removed."""
    lines = deck.split("\n")
    out = []
    for i, line in enumerate(strip_fences(lines)):
        if line is not None:
            out.append((i + 1, re.sub(r"`[^`\n]+`", "", line)))
    return out


def check_deck(deck: str) -> list[Finding]:
    findings: list[Finding] = []

    def err(code: str, line: int, message: str) -> None:
        findings.append(Finding("ERROR", code, line, message))

    def warn(code: str, line: int, message: str) -> None:
        findings.append(Finding("WARN", code, line, message))

    chunks, _ = parse(deck)

    # C01 prose rules: no em dashes, no unfinished placeholders.
    for n, line in prose_lines(deck):
        if "\u2014" in line:
            err("C01", n, "em dash in deck text; use a colon, comma, parentheses or a new sentence")
        if PLACEHOLDER.search(line):
            err("C02", n, "unfinished placeholder (TODO) left in the deck")

    # C03 pins: unique, and the fixed ones present.
    pins: dict[str, int] = {}
    for c in chunks:
        for m in PIN.finditer(c.text):
            pid = m.group(1)
            line = c.start_line + c.text[: m.start()].count("\n")
            if pid in pins:
                err("C03", line, f'pin id="{pid}" is declared more than once (first at line {pins[pid]})')
            else:
                pins[pid] = line
    for pid in FIXED_PINS:
        if pid not in pins:
            err("C04", 1, f'required pin id="{pid}" is missing')

    if not chunks or not chunks[0].headings:
        err("C05", 1, "the deck must start with a title slide headed '# <Project>'")
        return findings

    # C05 title slide.
    title = chunks[0]
    if title.headings[0][0] != 1:
        err("C05", title.headings[0][2], "the title slide's first heading must be an H1 ('# <Project>')")
    if not re.search(r"Last verified:", title.text):
        err("C06", title.start_line, "the title slide has no 'Last verified:' line")
    if "**Companions**" not in title.text:
        warn("C07", title.start_line, "the title slide has no **Companions** line linking the key documents")

    # Sections: every H1 after the title slide opens a section.
    sections: list[Section] = []
    for c in chunks[1:]:
        for level, text, line in c.headings:
            if level != 1:
                continue
            m = OPENER.match(text)
            if not m:
                err("C08", line, f"section opener '# {text}' must read '# F<n> · <Title>' or '# U<n> · <Title>'")
                continue
            if c.headings[0][2] != line:
                err("C09", line, f"section opener '# {text}' must be the first heading of its slide")
            if c.pin is None:
                err("C10", line, f"section opener '# {text}' has no pin (<!-- .slide: id=\"...\" -->)")
            sections.append(Section(m["track"], int(m["num"]), m["title"], c.pin, c, line))
    # attach each chunk to the section it falls in
    order = {id(s.chunk): s for s in sections}
    current = None
    for c in chunks[1:]:
        if id(c) in order:
            current = order[id(c)]
        if current is not None:
            current.chunks.append(c)

    tracks = {t: [s for s in sections if s.track == t] for t in "FU"}
    for t, name in (("F", "Software Dev / Contributor"), ("U", "End User")):
        if not tracks[t]:
            err("C11", 1, f"the {name} track (sections {t}1, {t}2, ...) is missing")
            continue
        nums = [s.num for s in tracks[t]]
        if nums != list(range(1, len(nums) + 1)):
            err("C11", tracks[t][0].line, f"{t} sections must be numbered {t}1, {t}2, ... in order; found {nums}")
    if tracks["F"] and tracks["U"] and tracks["U"][0].line < tracks["F"][-1].line:
        err("C11", tracks["U"][0].line, "the End User track must follow the whole Software Dev track")
    if tracks["U"] and tracks["U"][0].pin != "end-user-path":
        err("C12", tracks["U"][0].line, 'U1 must carry the pin id="end-user-path"')

    # C13 the landing fork and the table of contents come before F1.
    first_section_line = sections[0].line if sections else 10**9
    for pid in ("landing-fork", "table-of-contents"):
        if pid in pins and pins[pid] > first_section_line:
            err("C13", pins[pid], f'the pin id="{pid}" must come before the first section')

    # C14 Nav lines: present, with TOC, landing fork, previous and next in the track.
    for t in "FU":
        track = tracks[t]
        for i, s in enumerate(track):
            nav = NAV.search(s.chunk.text)
            if not nav:
                err("C14", s.line, f"{t}{s.num} has no '**Nav**:' line under its heading")
                continue
            nav_line = s.chunk.start_line + s.chunk.text[: nav.start()].count("\n")
            targets = LINK.findall(nav["rest"])
            if "table-of-contents" not in targets or "landing-fork" not in targets:
                err("C14", nav_line, f"{t}{s.num}'s Nav line must link #table-of-contents and #landing-fork")
            prev_pin = track[i - 1].pin if i > 0 else None
            next_pin = track[i + 1].pin if i + 1 < len(track) else None
            if prev_pin and prev_pin not in targets:
                err("C14", nav_line, f"{t}{s.num}'s Nav line must link the previous section (#{prev_pin})")
            if next_pin and next_pin not in targets:
                err("C14", nav_line, f"{t}{s.num}'s Nav line must link the next section (#{next_pin})")

    # C15 every link targets a pin (or an id the builder generates).
    for n, line in prose_lines(deck):
        for target in LINK.findall(line):
            if target not in pins and not GENERATED_IDS.match(target):
                err("C15", n, f"link to #{target} does not target a pin; pin the heading it points at")

    # C16 Honest State in every F section except Contributing and Conclusion; at least one in U.
    for s in tracks["F"]:
        if EXEMPT_FROM_HONEST.search(s.title):
            continue
        if not any("honest" in h[1].lower() for c in s.chunks for h in c.headings):
            err("C16", s.line, f"F{s.num} has no Honest State slide (a heading containing 'Honest')")
    if tracks["U"] and not any("honest" in h[1].lower() for s in tracks["U"] for c in s.chunks for h in c.headings):
        warn("C16", tracks["U"][0].line, "the End User track has no Honest slide saying what does not exist yet")

    # C17 sources: every content slide (an H2 slide that is not a summary) has a note.
    for c in chunks[1:]:
        if not c.headings or c.headings[0][0] == 1:
            continue
        level, text, line = c.headings[0]
        if SUMMARY_SLIDE.search(text):
            continue
        if c.pin in FIXED_PINS:
            continue
        if not NOTE.search(c.text):
            err("C17", line, f"slide '{text}' has no 'note:' block with its sources")
    for s in sections:
        if not NOTE.search(s.chunk.text):
            warn("C17", s.line, f"{s.track}{s.num}'s opener has no 'note:' naming its sources")

    # C18 slides need a heading.
    for c in chunks[1:]:
        body = "\n".join(line for line in strip_fences(c.text.split("\n")) if line is not None).strip()
        if body and not c.headings:
            warn("C18", c.start_line, "slide has no heading; it will be invisible in the sidebar")

    # C19 diagrams: each F component section should have one.
    for s in tracks["F"]:
        if EXEMPT_FROM_HONEST.search(s.title):
            continue
        if not any(
            re.search(r"^```mermaid\s*$", c.text, re.MULTILINE) or 'class="svg-figure"' in c.text for c in s.chunks
        ):
            warn("C19", s.line, f"F{s.num} has no diagram showing how its parts connect")

    # C20 slide titles under a section are H2.
    for c in chunks[1:]:
        for level, text, line in c.headings:
            if level >= 4:
                warn("C20", line, f"'{text}' is an H{level}; slides use H2 titles and H3 sub-heads")
    return findings


def check_config(config: dict) -> list[Finding]:
    findings: list[Finding] = []
    for key in ("cssPath", "svgViewerPath"):
        if config.get(key):
            findings.append(
                Finding("ERROR", "K01", 1, f"tutorial.config.json sets {key}; the standard look needs none")
            )
    if (config.get("toc") or {}).get("enabled") is False:
        findings.append(Finding("ERROR", "K02", 1, "tutorial.config.json turns the sidebar off (toc.enabled false)"))
    if (config.get("mermaid") or {}).get("skipRender"):
        findings.append(Finding("ERROR", "K03", 1, "tutorial.config.json skips diagram rendering (mermaid.skipRender)"))
    if ((config.get("acronyms") or {}).get("glossary") or {}).get("enabled") is False:
        findings.append(Finding("ERROR", "K04", 1, "tutorial.config.json turns the glossary off"))
    if (config.get("acronyms") or {}).get("expandCount", 2) != 1:
        findings.append(Finding("WARN", "K05", 1, "acronyms.expandCount should be 1 (define once, link afterwards)"))
    if config.get("title", "Tutorial") in ("Tutorial", "PROJECT Tutorial"):
        findings.append(Finding("WARN", "K06", 1, "tutorial.config.json has no project title"))
    return findings


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--repo", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parent.parent)
    parser.add_argument("--strict", action="store_true", help="treat warnings as errors")
    args = parser.parse_args(argv)

    config_path = args.repo / "tutorial.config.json"
    if not config_path.exists():
        print(f"ERROR: {config_path} not found")
        return 1
    config = json.loads(config_path.read_text(encoding="utf-8"))
    deck_rel = config.get("deck", "docs/tutorial.md")
    deck_path = (config_path.parent / deck_rel).resolve()
    if not deck_path.exists():
        print(f"ERROR: deck {deck_rel} not found")
        return 1

    findings = check_config(config) + check_deck(deck_path.read_text(encoding="utf-8"))
    findings.sort(key=lambda f: (f.line, f.code))
    for f in findings:
        where = "tutorial.config.json" if f.code.startswith("K") else f"{deck_rel}:{f.line}"
        print(f"{f.level:5} {f.code} {where}: {f.message}")
    errors = sum(f.level == "ERROR" for f in findings)
    warnings = len(findings) - errors
    failed = errors > 0 or (args.strict and warnings > 0)
    print(f"tutorial content {'FAILED' if failed else 'OK'}: {errors} errors, {warnings} warnings")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
