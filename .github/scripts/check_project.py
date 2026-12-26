"""Lint of the project files that the Monkey C compiler does not check.

- every XML file parses;
- manifest.xml has an application id, a "version" attribute (x.y.z) and at least one product;
- each language of the manifest has its strings (resources/ for English, resources-<lang>/ otherwise),
  with the same string ids as the English file.

Usage: python .github/scripts/check_project.py            (from the repository root)
       python .github/scripts/check_project.py --version  (prints the manifest version)
"""
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

IQ = "{http://www.garmin.com/xml/connectiq}"
SKIP = {"bin", "build", ".git", ".github", "store", "node_modules"}


def manifest_app() -> ET.Element:
    app = ET.parse("manifest.xml").getroot().find(f"{IQ}application")
    if app is None:
        sys.exit("manifest.xml: no <iq:application> element")
    return app


def string_ids(path: Path) -> set:
    return {s.get("id") for s in ET.parse(path).getroot().iter("string")}


def main() -> int:
    if sys.argv[1:] == ["--version"]:
        print(manifest_app().get("version", ""))
        return 0

    errors = []
    for path in sorted(Path(".").rglob("*.xml")):
        if SKIP.intersection(path.parts):
            continue
        try:
            ET.parse(path)
        except ET.ParseError as e:
            errors.append(f"{path}: {e}")
    if errors:
        print("\n".join(errors))
        return 1

    app = manifest_app()
    if not app.get("id"):
        errors.append("manifest.xml: missing application id")
    if not re.fullmatch(r"\d+\.\d+\.\d+", app.get("version", "")):
        errors.append('manifest.xml: the application needs a version="x.y.z" attribute')
    if not app.findall(f"{IQ}products/{IQ}product"):
        errors.append("manifest.xml: no product")

    reference = Path("resources/strings/strings.xml")
    ref_ids = string_ids(reference) if reference.exists() else set()
    for lang in (e.text.strip() for e in app.findall(f"{IQ}languages/{IQ}language") if e.text):
        if lang == "eng":
            continue
        path = Path(f"resources-{lang}/strings/strings.xml")
        if not path.exists():
            errors.append(f"manifest.xml lists '{lang}' but {path} is missing")
            continue
        missing = sorted(ref_ids - string_ids(path))
        if missing:
            errors.append(f"{path}: missing strings {', '.join(missing)}")

    print("\n".join(errors) if errors else "Project files OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
