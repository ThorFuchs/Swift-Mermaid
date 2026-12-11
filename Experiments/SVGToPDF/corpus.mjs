// SPDX-License-Identifier: Apache-2.0
// Mermaid test corpus: rich labels, wrapping, edge labels, Unicode, every common diagram type.
export const mermaid = {
  '01-flowchart-rich': `flowchart LR
  A["**Bold** start with a fairly long label that has to wrap onto more lines"] --> B{"Decision<br/>über Ä/Ö/Ü?"}
  B -->|"yes, *really*"| C(["Rounded: done ✓"])
  B -- "no — retry" --> D[[Subroutine]]
  D -.-> A
  subgraph S["Subgraph with a title"]
    C --> E[("Database")]
  end
  classDef hot fill:#fde,stroke:#c06,stroke-width:2px,color:#600
  class D hot`,
  '02-flowchart-markdown': 'flowchart TD\n  A["`**Markdown** string with _emphasis_ and\na manual line break`"] --> B["`Another **node** with a much longer markdown text that wraps automatically in the box`"]\n  B --> C["Plain"]',
  '03-sequence': `sequenceDiagram
  autonumber
  participant U as User
  participant A as Assistant
  U->>A: Question with a fairly long message text
  activate A
  Note right of A: A note that is<br/>split on two lines
  loop Every minute
    A-->>U: Partial answer
  end
  alt success
    A->>U: Final answer ✓
  else failure
    A-xU: Error
  end
  deactivate A`,
  '04-class': `classDiagram
  class Library~T~ {
    +String id
    -List~T~ items
    +open() bool
    +find(query: String) List~T~$
  }
  class Corpus {
    <<interface>>
    +size() int
  }
  Library <|-- Corpus : extends
  Library "1" *-- "many" Book : contains`,
  '05-state': `stateDiagram-v2
  [*] --> Idle
  Idle --> Rendering : render()
  state Rendering {
    [*] --> Layout
    Layout --> Paint
    Paint --> [*]
  }
  Rendering --> Done : success
  Rendering --> Failed : error
  note right of Failed : Shows a diagnostic
  Done --> [*]`,
  '06-er': `erDiagram
  CUSTOMER ||--o{ ORDER : places
  ORDER ||--|{ LINE_ITEM : contains
  CUSTOMER {
    string name
    string email PK
  }
  ORDER {
    int id PK
    date created
  }`,
  '07-gantt': `gantt
  title Release plan
  dateFormat YYYY-MM-DD
  section Engines
  Mermaid 0.3 :done, m1, 2026-12-01, 10d
  KaTeX 0.5   :done, k1, 2026-12-03, 8d
  section New
  ECharts 0.1 :active, e1, 2026-12-08, 5d
  SVG to PDF  :s1, after e1, 7d`,
  '08-pie': `pie showData
  title Diagram types in documents
  "Flowchart" : 42
  "Sequence" : 25
  "Class" : 12
  "Other" : 21`,
  '09-mindmap': `mindmap
  root((Engine packages))
    JavaScriptCore
      KaTeX
      ECharts
    WebKit
      Mermaid
      AntV
    Rust
      Typst
      Graphviz
      SVG to PDF`,
  '10-timeline': `timeline
  title Swift engine packages
  2026-11 : Swift-Mermaid 0.1 : Swift-KaTeX 0.1
  2026-12 : Harmonization : Swift-ECharts 0.1
  2027    : SVG to PDF core : Graphviz`,
  '11-journey': `journey
  title Rendering a document
  section Open
    Load file: 5: User
    Parse Markdown: 4: App
  section Render
    Diagrams: 3: App, Engine
    Export PDF: 5: App`,
  '12-gitgraph': `gitGraph
  commit
  branch feature
  checkout feature
  commit
  commit
  checkout main
  merge feature
  commit`,
  '13-quadrant': `quadrantChart
  title Engine candidates
  x-axis Low effort --> High effort
  y-axis Low value --> High value
  quadrant-1 Do next
  quadrant-2 Plan
  quadrant-3 Skip
  quadrant-4 Maybe
  SVG to PDF: [0.3, 0.9]
  Graphviz: [0.5, 0.75]
  AntV G2: [0.6, 0.5]
  D2: [0.8, 0.3]`,
  '14-sankey': `sankey-beta
Source,Mermaid,30
Source,ECharts,20
Mermaid,PDF,25
ECharts,PDF,18
Mermaid,PNG,5`,
};
