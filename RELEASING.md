# Releasing

1. Update the changelog and verify the bundled version, hashes, license and
   notice. Check the Mermaid release notes and wait at least two weeks after
   upstream publication before adopting an update.
2. Run the checks in [testing](Documentation/TESTING.md), including a visual
   review of the sample PDFs in both themes. Investigate any failures.
3. Ensure CI passes on the release commit and the README requirements and
   supported-platform claims match the evidence.
4. Set the version and release date in `CITATION.cff` and the `from:` version
   in the README and `GettingStarted.md`.
5. Open a pull request with the release changes that also sets `VERSION` to
   the new version, and merge it once CI passes. On the push to `main`,
   `.github/workflows/release.yml` creates the version tag on the merge commit
   and a GitHub release with generated notes. Edit the release notes to give
   the user-visible changes and the Mermaid version.
   The Swift Package Index rebuilds the documentation for the new tag.

To update Mermaid, run `Scripts/update-upstream.sh <exact-version>`, follow its
instructions, and review the resulting diff. The script reports the upstream
publication date; it does not enforce the two-week waiting period. It updates
the npm lockfile in `Scripts/upstream`, the bundle, `Upstream.json`, and the
licence inventory in `Licenses/THIRD-PARTY.md` and `Licenses/third-party.json`.
Review new components and licences in the inventory diff. Run
`Scripts/update-upstream.sh --notices` to regenerate only the notices from the
committed lockfile. Bump `MermaidRenderer.engineVersion` whenever the bundled
Mermaid or `render.js` changes in a way that can alter output.
