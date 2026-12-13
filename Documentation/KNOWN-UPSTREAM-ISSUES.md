# Known upstream issues

Bugs in the bundled Mermaid engine (Mermaid 12.3.0, see
[`Upstream.json`](../Upstream.json)) that affect Swift-Mermaid. Swift-Mermaid
does not patch `mermaid.min.js`; where a workaround exists, it is in our page
script ([`render.js`](../Sources/Mermaid/Resources/render.js)) or in how the
examples are written. Each entry names the engine version it was seen with;
check it again when Mermaid is updated.

The reproductions are complete diagram sources. "Default theme" means
`MermaidRenderOptions(theme: .default)`; Swift-Mermaid always renders with a
transparent background (`themeVariables.background` is `transparent`).

## Summary

| Diagram | Symptom | Workaround |
| --- | --- | --- |
| Event modeling, sequence and others | Empty text line fails with "svg element not in render tree" in WebKit | Fixed in `render.js` |
| Event modeling | `title`, `accTitle` and `accDescr` are parse errors | None; leave them out |
| Event modeling | A namespace used again gets a second lane | Keep a namespace's frames together, or use distinct namespaces |
| Packet | `themeVariables.packet` is ignored | Style with `themeCSS` |
| Tree view | An extra `/` root row is always drawn | None |
| Tree view | `title` is accepted but not drawn | None |
| Tree view | A `classDef` line is drawn as a node | Don't use `classDef`; use `:::highlight` |
| Tree view | Labels and lines stay black with the dark theme | Set `themeVariables.treeView` colours; don't use on dark backgrounds |
| Venn | Set labels are almost invisible in light themes | Give each set `style <set> color:<colour>` |
| Wardley | Text is drawn in a serif font; anchors and dividers stay black with the dark theme | Don't use on dark backgrounds |
| Kanban | Column colours start at `cScale2` and are lightened, so light colours turn white | Set `cScale2` onwards, in mid-tone colours |
| Treemap | Fills are drawn at 60 % and 30 % opacity; light colours wash out | Use saturated `cScale` colours |
| Radar | Long axis labels and the legend are clipped | Increase `radar.margin*` |
| Agent flow | `-.->` is a parse error | Use `-.-` (reference) or `-->` |

## Empty text lines fail in WebKit

- **Engine:** Mermaid 12.3.0 in WebKit (macOS, iOS, visionOS). Chrome is not
  affected.
- **Symptom:** Rendering fails with `svg element not in render tree`. Seen with
  event modeling frames that have inline data (`{ ... }`), and with sequence
  messages and other labels measured by Mermaid's `calculateTextDimensions`
  that contain two `<br/>` in a row.
- **Cause:** Mermaid measures each line of a label as SVG text and replaces an
  empty line with a zero-width space (U+200B). WebKit's `getBBox()` returns a
  0×0 box for text that consists only of a zero-width space (Chrome returns a
  zero width and the line height). Mermaid treats a 0×0 box as "element not in
  the render tree" and throws. The render container is attached and laid out;
  measuring other text in the same page works.
- **Reproduction:**

  ```mermaid
  sequenceDiagram
      Alice->>Bob: first line<br/><br/>after an empty line
  ```

  ```mermaid
  eventmodeling
      tf 01 cmd ReserveTable
      tf 02 evt Booking.TableReserved ->> 01 { "table": 7, "guests": 4 }
  ```

- **Workaround:** `render.js` wraps `SVGGraphicsElement.prototype.getBBox`.
  When the native box is 0×0 and the element is an attached SVG `<text>` whose
  text is only zero-width spaces, it returns a box with no width and the
  height of one line, measured on a copy of the element. All other calls are
  unchanged. Tested by `emptyMeasuredLinesRender` and
  `emptyMeasuredLineHasHeight` in `Tests/MermaidTests/MermaidTests.swift`.

## Event modeling: no title or accessibility title

- **Engine:** Mermaid 12.3.0, `eventmodeling`.
- **Symptom:** `title`, `accTitle:` and `accDescr:` are parse errors
  ("Expecting token of type 'EOF' but found `title`"), unlike most other
  diagram types. The diagram can't carry a visible title or an accessible
  name and description.
- **Reproduction:**

  ```mermaid
  eventmodeling
    title Booking
    tf 01 cmd Reserve
    tf 02 evt Reserved ->> 01
  ```

- **Workaround:** None. Leave the lines out; show a title next to the view.

## Event modeling: reused namespace gets a second lane

- **Engine:** Mermaid 12.3.0, `eventmodeling`.
- **Symptom:** A frame whose namespace already has a lane (for example a second
  `Booking.*` event, or a second `Guest.*` screen) gets a new lane with the
  same label instead of joining the existing one.
- **Cause:** `calculateSwimlaneProps` looks up an existing lane by its
  `namespace`, but the lane record created in `evolveFramePositioned` never
  stores `namespace`, so the lookup always fails.
- **Reproduction:**

  ```mermaid
  eventmodeling
    tf 01 evt Booking.Reserved
    tf 02 evt Booking.Closed
  ```

  Two lanes labelled "Stream: Booking" are drawn.
- **Workaround:** Give each namespace one frame of each lane kind, or use
  distinct namespaces. The catalogue examples are written this way.

## Packet: theme variables are ignored

- **Engine:** Mermaid 12.3.0, `packet`. Mermaid's own packet documentation
  notes that theme variables don't reach the styles.
- **Symptom:** `themeVariables.packet` (for example `startByteColor`,
  `blockFillColor`) has no effect; the resolved `themeVariables.packet` is `{}`.
- **Reproduction:**

  ```mermaid
  ---
  config:
    themeVariables:
      packet:
        startByteColor: red
        blockFillColor: "#ffcc00"
  ---
  packet
  0-15: "Source Port"
  16-31: "Destination Port"
  ```

- **Workaround:** Style `.packetBlock`, `.packetLabel`, `.packetByte` and
  `.packetTitle` with `themeCSS`, rendered with `lockTheme: false`.

## Tree view: extra root, title, classDef and dark theme

- **Engine:** Mermaid 12.3.0, `treeView-beta`.
- **Symptoms and causes:**
  - The parser's stack starts with a synthetic directory named `/`, and the
    renderer draws it, so every tree has an extra `/` row at the top.
  - `title` is parsed and stored but the renderer never draws it.
  - There is no `classDef` statement: `classDef hot fill:#f00` is drawn as a
    file named `classDef hot fill:#f00`.
  - The tree view styles use fixed defaults (`labelColor: black`,
    `lineColor: black`) that no built-in theme overrides, so labels and lines
    stay black with the dark theme.
- **Reproduction:**

  ```mermaid
  treeView-beta
    title My files
    docs/
      a.md
    classDef hot fill:#f00
  ```

- **Workaround:** None for the root row and the title. Use `:::highlight`
  instead of `classDef`. Set `themeVariables.treeView` colours; the catalogue
  marks tree views as not dark-safe.

## Venn: set labels almost invisible in light themes

- **Engine:** Mermaid 12.3.0, `venn-beta`.
- **Symptom:** In the default and other light themes, set labels are drawn in a
  very light tint of the set colour (for example `rgb(236, 236, 255)` on a
  white page).
- **Cause:** The renderer decides between lightening and darkening the label
  colour with `isDark(themeVariables.background)`. `transparent` parses as
  black with zero alpha, and `isDark` ignores alpha, so any transparent
  background counts as dark. `themeVariables.darkMode` is not consulted. With
  `background: '#ffffff'` the labels are dark and readable.
- **Reproduction** (with `themeVariables.background` set to `transparent`):

  ```mermaid
  venn-beta
      set Cats
      set Dogs
      union Cats,Dogs["Both"]
  ```

- **Workaround:** Give every set a text colour: `style Cats color:#334155`.

## Wardley: serif text and black details in dark mode

- **Engine:** Mermaid 12.3.0, `wardley-beta`.
- **Symptom:** All text is drawn in the SVG default serif font, ignoring
  `fontFamily`, and the diagram's CSS (theme colours by class) is missing.
  With the dark theme, anchor labels, stage dividers and pipeline circles stay
  black.
- **Cause:** The renderer starts with `svg.selectAll('*').remove()`, which also
  removes the `<style>` element Mermaid inserted with the font and theme CSS.
  Anchor labels (`#000`), stage dividers (`#000`) and some circles (`#eee`,
  `#000`) are hard-coded.
- **Reproduction** (dark theme):

  ```mermaid
  wardley-beta
      title A tea stall
      anchor Customer [0.95, 0.6]
      component Cup of tea [0.8, 0.7]
      Customer -> Cup of tea
  ```

- **Workaround:** None in the renderer; the catalogue marks Wardley maps as not
  dark-safe.

## Kanban: column colours offset and lightened

- **Engine:** Mermaid 12.3.0, `kanban`.
- **Symptom:** The first column uses `cScale2`, the second `cScale3`, and so on;
  `cScale0` and `cScale1` are never used. Each column fill is also lightened by
  10 % in light mode, so pastel colours (for example `#A5B4FC`) come out nearly
  white.
- **Cause:** Columns get the class `section-<n>` with `n` starting at 1, and the
  styles map `section-(i-1)` to `cScale<i>`; the fill is `lighten(cScale, 10)`.
- **Reproduction:**

  ```mermaid
  %%{init: {"theme": "base", "themeVariables": {"cScale0": "#ff0000", "cScale1": "#00aa00", "cScale2": "#0000ff", "cScale3": "#A5B4FC"}}}%%
  kanban
    a[First]
      t1[Task one]
    b[Second]
      t2[Task two]
    c[Third]
      t3[Task three]
  ```

  The columns are blue, very light indigo and light green; red and green are
  unused.
- **Workaround:** Set `cScale2` onwards, with mid-tone colours.

## Treemap: washed-out colours

- **Engine:** Mermaid 12.3.0, `treemap-beta`.
- **Symptom:** Section fills are drawn at `fill-opacity: 0.6` and leaves at
  `0.3`, so the `cScale` colours can't be shown as given and light colours look
  white. Colours are assigned in drawing order, so a single top-level node
  takes `cScale0` and its children start at `cScale1`.
- **Reproduction:**

  ```mermaid
  %%{init: {"theme": "base", "themeVariables": {"cScale0": "#E2E8F0", "cScale1": "#A5B4FC"}}}%%
  treemap-beta
  "Week"
    "Create"
      "Writing": 10
      "Drawing": 20
  ```

- **Workaround:** Use saturated `cScale` colours and plan for the top-level
  node taking `cScale0`.

## Radar: labels and legend clipped

- **Engine:** Mermaid 12.3.0, `radar-beta`.
- **Symptom:** Axis labels to the left and right and the legend are cut off.
- **Cause:** The view box is `width + marginLeft + marginRight` by
  `height + marginTop + marginBottom` and doesn't grow to the drawn labels.
- **Reproduction:**

  ```mermaid
  radar-beta
      axis a["Communication"], b["Craftsmanship"], c["Focus"], d["Collaboration"]
      curve x["A rather long curve name"]{4, 3, 5, 2}
      curve y["Another long curve name"]{2, 5, 3, 4}
  ```

- **Workaround:** Raise `radar.marginLeft`, `marginRight` and `marginTop` in
  the configuration, as the catalogue's showcase example does.

## Agent flow: `-.->` is a parse error

- **Engine:** Mermaid 12.3.0, `agentflow-beta`.
- **Symptom:** The flowchart dotted arrow `-.->` fails with
  "Expecting 'AMP', 'COLON', ... got 'TAGEND'". Mermaid documents three agent
  flow edges (`-->`, `-.-`, `--x`), but the error doesn't say that `-.->` is
  unsupported, and the diagram is described as having a flowchart feel.
- **Reproduction:**

  ```mermaid
  agentflow-beta LR
    a["A"]
    b["B"]
    a -.-> b
  ```

- **Workaround:** Use `-.-` for a reference or `-->` for a sequence.
