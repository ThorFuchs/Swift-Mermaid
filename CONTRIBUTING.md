# Contributing

Thanks for helping improve Swift-Mermaid. Open an issue for a reproducible bug
or a focused proposal before starting larger work, then submit a pull request
against `main`.

## Set up

Use macOS with Xcode 27.2 or newer (Swift 6.4). The package has no external
Swift dependencies; rendering tests need a working WebKit content process.

```sh
swift build
swift test                       # debug
swift test -c release            # release
Scripts/build-docc.sh            # DocC, symbol documentation and guide examples
Scripts/build-and-run-gallery.sh # open the example gallery app
```

[Testing](Documentation/TESTING.md) describes the simulator, visual, benchmark
and upstream checks. CI runs all of them; see the
[workflow](.github/workflows/ci.yml).

## Make a change

- Keep changes focused, and add a regression test for every behavioral fix.
- Document every public symbol with a DocC comment; `Scripts/build-docc.sh`
  fails on undocumented public API and on DocC warnings. Update the guides in
  `Sources/Mermaid/Mermaid.docc` and the README when behavior changes.
- Add an entry under the unreleased version in [CHANGELOG.md](CHANGELOG.md) for
  user-visible changes, and call out anything that breaks source compatibility.
- Follow the [engine package contract](Documentation/ENGINE-PACKAGE-CONTRACT.md)
  shared with Swift-KaTeX. `WebRenderHost.swift` is the shared host: change it
  in both packages together and update the checksum in the contract.
- Keep rendering deterministic: the same source and options must produce
  byte-identical SVG. Bump `MermaidRenderer.engineVersion` when a change can
  alter output.
- Keep shell scripts `shellcheck`-clean and files in the style of
  [`.editorconfig`](.editorconfig).
- Don't hand-edit the vendored Mermaid distribution, its lockfile or the
  generated licence inventory. Use `Scripts/update-upstream.sh` as described in
  [RELEASING.md](RELEASING.md).

In the pull request, describe the problem, the change and the checks you ran,
including any you couldn't run.

## Licensing and conduct

Contributions are licensed under the [Apache License 2.0](LICENSE), section 5.
Follow the [Code of Conduct](CODE_OF_CONDUCT.md), and report
vulnerabilities privately as described in [SECURITY.md](SECURITY.md).
