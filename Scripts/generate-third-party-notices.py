#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Generate Licenses/THIRD-PARTY.md and Licenses/third-party.json for the bundled Mermaid.

usage: generate-third-party-notices.py <node_modules> <package-lock.json> <output-directory>

<node_modules> is an `npm ci` install of Scripts/upstream/package-lock.json. The
inventory is derived from the source maps that ship in the same verified
mermaid package as mermaid.min.js, so it lists exactly the packages and
versions that esbuild bundled. (The npm lockfile pins mermaid itself, but it
resolves mermaid's semver ranges to the newest patch releases, which can be
newer than the ones Mermaid's own build bundled.) Each package's licence files
are read from its npm tarball at the bundled version; npm checks the tarball's
registry integrity. The script fails on any bundled source it can't attribute.
"""
import json
import pathlib
import re
import subprocess
import sys
import tarfile
import tempfile

PNPM = re.compile(r"\.pnpm/([^/]+)/node_modules/((?:@[^/]+/)?[^/]+)/")
# esbuild marks each module inside a prebuilt chunk with a "// <path>" comment.
MODULE_COMMENT = re.compile(r"^// ((?:\.\./)*[\w@.+/-]+\.[cm]?[jt]sx?)$", re.MULTILINE)
LICENSE_FILE = re.compile(r"^(licen[cs]e|copying|notice)([.-][\w.-]*)?$", re.IGNORECASE)
CODE_FILE = re.compile(r"\.(c|m)?(js|ts)$|\.json$", re.IGNORECASE)
# The licence this distribution uses for components that offer a choice.
ELECTIONS = {
    "dompurify": "Apache-2.0",
    "elkjs": "EPL-2.0",
}
# Mermaid's own sources; @mermaid-js/parser is built from the same repository.
OWN = re.compile(r"^(\.\./)*(src|parser/src)/|^\.\./package\.json$")
PARSER_DIST = re.compile(r"^\.\./\.\./parser/dist/")
# Libraries that a bundled package embeds in its own prebuilt file, attributed through
# that package's manifest: package -> [(embedded package, manifest field)].
EMBEDDED = {
    "vscode-uri": [("path-browserify", "devDependencies"), ("webpack", "devDependencies")],
}


def npm(*args, cwd=None):
    result = subprocess.run(["npm", *args], cwd=cwd, check=True, capture_output=True, text=True)
    return result.stdout


def pnpm_version(key, name):
    # key is "<name>@<version>" with "/" in scoped names written as "+", plus optional "_peer..." suffixes.
    base = key.split("_")[0]
    prefix = name.replace("/", "+") + "@"
    if not base.startswith(prefix):
        raise SystemExit(f"Unexpected pnpm path {key} for {name}")
    return base[len(prefix):]


def resolve_range(name, spec):
    versions = json.loads(npm("view", f"{name}@{spec}", "version", "--json"))
    if isinstance(versions, str):
        return versions
    if not versions:
        raise SystemExit(f"No published version of {name} matches {spec}")
    return versions[-1]


def collect(node_modules):
    mermaid = node_modules / "mermaid"
    found = {}
    notes = {}
    unattributed = []

    def add(key, name):
        found.setdefault(name, set()).add(pnpm_version(key, name))

    data = json.loads((mermaid / "dist/mermaid.min.js.map").read_text(encoding="utf-8"))
    for source, content in zip(data["sources"], data["sourcesContent"]):
        match = PNPM.findall(source)
        if match:
            add(*match[-1])
        elif PARSER_DIST.match(source):
            # A prebuilt @mermaid-js/parser chunk: attribute the modules it contains.
            for module in MODULE_COMMENT.findall(content or ""):
                inner = PNPM.findall(module)
                if inner:
                    add(*inner[-1])
                elif not OWN.match(module):
                    unattributed.append(f"{source}: {module}")
        elif not OWN.match(source):
            unattributed.append(source)
    if unattributed:
        raise SystemExit("Unattributed bundled sources:\n  " + "\n  ".join(sorted(set(unattributed))))

    mermaid_package = json.loads((mermaid / "package.json").read_text(encoding="utf-8"))
    found.setdefault("mermaid", set()).add(mermaid_package["version"])
    parser_spec = mermaid_package["dependencies"]["@mermaid-js/parser"]
    parser_version = resolve_range("@mermaid-js/parser", parser_spec)
    found.setdefault("@mermaid-js/parser", set()).add(parser_version)
    notes[("@mermaid-js/parser", parser_version)] = ("Built from the Mermaid repository together with mermaid; "
                                                    f"the version is the newest release matching {parser_spec}.")

    for parent, children in EMBEDDED.items():
        for parent_version in sorted(found.get(parent, ())):
            for name, field in children:
                spec = (json.loads(npm("view", f"{parent}@{parent_version}", field, "--json") or "{}") or {}).get(name)
                if not spec:
                    raise SystemExit(f"{parent}@{parent_version} doesn't declare {name}")
                version = resolve_range(name, spec)
                found.setdefault(name, set()).add(version)
                notes[(name, version)] = (f"Embedded in the prebuilt {parent}@{parent_version}; the version is the newest "
                                          f"release matching {parent}'s {field} range {spec}.")
    return sorted((name, version, notes.get((name, version), "")) for name, versions in found.items() for version in versions)


def licence_files(name, version, work):
    destination = work / f"{name.replace('/', '+')}@{version}"
    destination.mkdir(parents=True, exist_ok=True)
    info = json.loads(npm("pack", f"{name}@{version}", "--json", "--pack-destination", str(destination), cwd=work))[0]
    texts = []
    with tarfile.open(destination / info["filename"]) as archive:
        for member in sorted(archive.getmembers(), key=lambda m: m.name):
            parts = member.name.split("/")
            if member.isfile() and len(parts) == 2 and LICENSE_FILE.match(parts[1]) and not CODE_FILE.search(parts[1]):
                texts.append((parts[1], archive.extractfile(member).read().decode("utf-8", "replace").replace("\r\n", "\n").replace("\r", "\n").strip()))
    manifest = json.loads(npm("view", f"{name}@{version}", "license", "repository.url", "homepage", "author", "--json") or "{}")
    if isinstance(manifest, str):
        manifest = {"license": manifest}
    return info["integrity"], texts, manifest


STANDARD_MIT = """Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    node_modules, lockfile, output = (pathlib.Path(a).resolve() for a in sys.argv[1:])
    lock = json.loads(lockfile.read_text(encoding="utf-8"))
    pinned = lock["packages"]["node_modules/mermaid"]
    components = collect(node_modules)
    inventory = []
    with tempfile.TemporaryDirectory(prefix="swift-mermaid-notices-") as temp:
        for name, version, note in components:
            integrity, texts, manifest = licence_files(name, version, pathlib.Path(temp))
            licence = manifest.get("license")
            if not licence and texts and "MIT License" in texts[0][1][:200]:
                licence = "MIT"
                note = (note + " " if note else "") + "The npm manifest names no licence; the licence file is MIT."
            if not licence:
                raise SystemExit(f"{name}@{version} declares no licence")
            if not texts:
                if licence != "MIT":
                    raise SystemExit(f"{name}@{version} ships no licence file and isn't MIT ({licence})")
                author = manifest.get("author")
                if isinstance(author, dict):
                    author = author.get("name")
                holder = f"Copyright (c) {author}\n\n" if author else ""
                texts = [("MIT licence (standard text)", holder + STANDARD_MIT)]
                note = (note + " " if note else "") + ("The package declares MIT but ships no licence file; "
                                                       "the standard MIT text is reproduced with the author from its manifest.")
            if name == "mermaid" and integrity != pinned["integrity"]:
                raise SystemExit("mermaid tarball integrity differs from the lockfile")
            item = {
                "name": name, "version": version, "license": licence, "integrity": integrity,
                "repository": manifest.get("repository.url") or manifest.get("homepage"),
                "files": [file for file, _ in texts], "texts": [text for _, text in texts],
            }
            if name in ELECTIONS:
                item["licenseUsed"] = ELECTIONS[name]
            if note:
                item["note"] = note
            inventory.append(item)
            print(f"{name}@{version} {licence}", flush=True)

    output.mkdir(parents=True, exist_ok=True)
    machine = [{k: v for k, v in item.items() if k != "texts"} for item in inventory]
    (output / "third-party.json").write_text(json.dumps({
        "generatedFrom": {"package": "mermaid", "version": pinned["version"], "npmIntegrity": pinned["integrity"],
                          "sourceMap": "mermaid/dist/mermaid.min.js.map"},
        "components": machine,
    }, indent=2) + "\n", encoding="utf-8")

    lines = [
        "# Third-party notices for the bundled Mermaid",
        "",
        "<!-- Generated by Scripts/generate-third-party-notices.py; do not edit. -->",
        "",
        f"Swift-Mermaid bundles `mermaid.min.js` from mermaid {pinned['version']} "
        f"(npm `{pinned['integrity']}`). That single file contains Mermaid and the "
        "open-source components listed below, at the listed versions. The list is derived "
        "from the source map published in the same npm package and covers every bundled "
        "third-party source file. Each licence text is copied from the component's npm package.",
        "",
        "Apps that distribute Swift-Mermaid must reproduce these notices, for example in an "
        "acknowledgements screen. Swift-Mermaid's own licence is in `LICENSE` and `NOTICE`.",
        "",
        "Where a component offers a choice of licences, Swift-Mermaid distributes it under the "
        "licence named in the *Used* column. elkjs is used unmodified under the Eclipse Public "
        "License 2.0; its source code is available from the repository linked in its section.",
        "",
        "| Component | Version | Licence | Used |",
        "| --- | --- | --- | --- |",
    ]
    for item in inventory:
        used = item.get("licenseUsed", item["license"])
        lines.append(f"| [{item['name']}](#{anchor(item)}) | {item['version']} | {item['license']} | {used} |")
    lines.append("")
    for item in inventory:
        lines += ["", f"## {item['name']} {item['version']}", "",
                  f"Licence: {item['license']}  ", f"npm: `{item['name']}@{item['version']}` (`{item['integrity']}`)  "]
        if "licenseUsed" in item:
            lines.append(f"Licence used by this distribution: {item['licenseUsed']}  ")
        if item["repository"]:
            lines.append(f"Source: {item['repository']}  ")
        if "note" in item:
            lines.append(f"Note: {item['note']}")
        for file, text in zip(item["files"], item["texts"]):
            lines += ["", f"### {file}", "", "```text", text.replace("```", "'''"), "```"]
    (output / "THIRD-PARTY.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Wrote {len(inventory)} components to {output}")


def anchor(item):
    heading = f"{item['name']} {item['version']}".lower()
    return re.sub(r"[^a-z0-9 _-]", "", heading).replace(" ", "-")


if __name__ == "__main__":
    main()
