// SPDX-License-Identifier: Apache-2.0
// Called with arguments only (callAsyncJavaScript); the diagram source is never part of the script.
'use strict';

// Keys that diagram source (front matter or %%{init}%% directives) may not change.
// Mermaid's own defaults come first; the rest are added when the theme is locked.
const BASE_SECURE = ['secure', 'securityLevel', 'startOnLoad', 'maxTextSize', 'suppressErrorRendering', 'maxEdges'];
const THEME_SECURE = ['theme', 'themeVariables', 'themeCSS', 'fontFamily', 'darkMode', 'look'];

// Mermaid's directive pattern (mermaid 12.3.0, removeDirectives); used only to map error positions.
const DIRECTIVE = /%{2}{\s*(?:(\w+)\s*:|(\w+))\s*(?:(\w+)|((?:(?!}%{2}).|\r?\n)*))?\s*(?:}%{2})?/gi;
const COMMENT = /^\s*%%(?!{)[^\n]+\n?/gm;
const FRONT_MATTER = /^([ \t]*)---[ \t]*\n[\s\S]*?\n\1---[ \t]*(?:\n|$)/;

// WebKit may pass Swift booleans as numbers.
function flag(value) {
  if (value === true || value === 1) { return true; }
  if (value === false || value === 0) { return false; }
  return undefined;
}

function configure(options) {
  const fontFamily = options.fontFamily;
  const themeVariables = Object.assign({ background: 'transparent', fontFamily: fontFamily }, options.themeVariables || {});
  const config = {
    startOnLoad: false,
    securityLevel: 'strict',
    theme: options.theme,
    themeVariables: themeVariables,
    fontFamily: fontFamily,
    deterministicIds: true,
    deterministicIDSeed: 'swift-mermaid',
    handDrawnSeed: 1,
    maxTextSize: 50000,
    maxEdges: 2000,
    secure: BASE_SECURE.concat(flag(options.lockTheme) === false ? [] : THEME_SECURE),
  };
  const darkMode = flag(options.darkMode);
  if (darkMode !== undefined) {
    config.darkMode = darkMode;
    themeVariables.darkMode = darkMode;
  }
  const htmlLabels = flag(options.htmlLabels);
  if (htmlLabels !== undefined) {
    config.htmlLabels = htmlLabels;
    config.flowchart = { htmlLabels: htmlLabels };
    // User journeys place task text in foreignObject unless told otherwise.
    if (!htmlLabels) { config.journey = { textPlacement: 'tspan' }; }
    config.secure.push('htmlLabels');
  }
  if (flag(options.notebook)) {
    // Mermaid's own hand-drawn look would be drawn over a second time.
    config.secure.push('look');
  }
  mermaid.initialize(config);
}

const SHAPES = 'path, rect, circle, ellipse, line, polyline, polygon';
const DEFINITIONS = 'defs, clipPath, mask, pattern, marker, symbol, filter';
const PAINT = ['fill', 'stroke', 'stroke-width', 'stroke-dasharray', 'stroke-dashoffset', 'fill-opacity', 'stroke-opacity',
  'fill-rule', 'marker-start', 'marker-mid', 'marker-end'];

// The lightness of a computed color from 0 to 1, or undefined for an invisible one and for a gradient.
function lightnessOf(color) {
  const c = (/^rgba?\(([^)]*)\)/.exec(color) || ['', ''])[1].split(/[\s,/]+/).map(Number);
  return c.length >= 3 && c[3] !== 0 ? (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255 : undefined;
}

// Whether the drawing is meant for dark paper, and whether its labels and icons can be read only on
// plain areas, because they are as light or as dark as the paper. Mermaid's SVG has no background.
// Where the theme doesn't say either, light text that stands on no area can only be meant for dark paper.
function readPaper(el, shapes) {
  const labels = [];
  const add = function (element, color) {
    const lightness = lightnessOf(color);
    if (lightness !== undefined) { labels.push({ element: element, lightness: lightness }); }
  };
  el.querySelectorAll('text, tspan, foreignObject *').forEach(function (label) {
    const hasWords = Array.from(label.childNodes).some(function (node) { return node.nodeType === 3 && node.data.trim() !== ''; });
    if (!hasWords || label.closest(DEFINITIONS)) { return; }
    const computed = getComputedStyle(label);
    if (computed.display === 'none' || computed.visibility === 'hidden') { return; }
    add(label, label instanceof SVGElement ? computed.fill : computed.color);
  });
  const areas = [];
  shapes.forEach(function (shape) {
    const computed = getComputedStyle(shape);
    if (computed.display === 'none' || computed.visibility === 'hidden') { return; }
    if (shape.ownerSVGElement !== el) {
      add(shape, computed.fill);
      add(shape, computed.stroke);
    } else if (computed.fill !== 'none' && lightnessOf(computed.fill) !== undefined && !/^(line|polyline)$/.test(shape.localName)) {
      areas.push(shape);
    }
  });
  const isOnArea = function (label) {
    const a = label.element.getBoundingClientRect();
    return areas.some(function (area) {
      const b = area.getBoundingClientRect();
      return a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;
    });
  };
  const config = mermaid.mermaidAPI.getConfig();
  const isDark = config.theme === 'dark' || config.darkMode === true ||
    labels.some(function (label) { return label.lightness > 0.86 && !isOnArea(label); });
  return {
    paper: isDark ? 'dark' : 'light',
    plainFills: labels.some(function (label) { return isDark ? label.lightness < 0.3 : label.lightness > 0.86; }),
  };
}

// Replaces the drawing in `box` by one with its shapes redrawn as if by hand (Swift-DiagramKit's
// notebook.js). That script reads paint from the shapes, and Mermaid keeps it in a stylesheet, so
// each shape first gets its computed paint. All of it is read before any is written, because a
// written one changes what later shapes inherit.
function drawAsNotebook(box, el) {
  const shapes = Array.from(el.querySelectorAll(SHAPES)).filter(function (shape) { return !shape.closest(DEFINITIONS); });
  const paints = shapes.map(function (shape) {
    const computed = getComputedStyle(shape);
    if (computed.display === 'none' || computed.visibility === 'hidden') { return null; }
    return PAINT.map(function (name) {
      return computed.getPropertyValue(name).replace(/"/g, '').replace(/([\d.])px/g, '$1');
    });
  });
  const options = Object.assign({ important: true }, readPaper(el, shapes));
  shapes.forEach(function (shape, index) {
    PAINT.forEach(function (name, i) {
      shape.style.removeProperty(name);
      if (paints[index]) {
        shape.setAttribute(name, paints[index][i]);
      } else {
        shape.removeAttribute(name);
      }
    });
    if (!paints[index]) { shape.setAttribute('display', 'none'); }
  });
  const markup = DiagramKitNotebook.sketch(new XMLSerializer().serializeToString(el), options);
  const drawn = new DOMParser().parseFromString(markup, 'image/svg+xml').documentElement;
  if (drawn.localName !== 'svg') { throw new Error('the notebook look returned no SVG'); }
  const result = document.importNode(drawn, true);
  box.replaceChildren(result);
  return result;
}

// Returns one entry per code point of Mermaid's cleaned text, with its position in the
// caller's source: 1-based line, 1-based column in UTF-16 code units, and UTF-16 offset.
// CRLF and CR count as one newline, as in Mermaid.
function cleanedPositions(source) {
  let chars = [];
  let line = 1;
  let col = 1;
  for (let i = 0; i < source.length;) {
    let ch = String.fromCodePoint(source.codePointAt(i));
    let width = ch.length;
    if (ch === '\r') { ch = '\n'; if (source[i + 1] === '\n') { width = 2; } }
    chars.push({ ch: ch, line: line, col: col, off: i });
    i += width;
    if (ch === '\n') { line += 1; col = 1; } else { col += width; }
  }
  const remove = function (pattern) {
    const joined = chars.map(function (c) { return c.ch; }).join('');
    const ranges = [];
    pattern.lastIndex = 0;
    let m;
    while ((m = pattern.exec(joined)) !== null) {
      if (m[0].length === 0) { pattern.lastIndex += 1; continue; }
      ranges.push([m.index, m.index + m[0].length]);
      if (!pattern.global) { break; }
    }
    const kept = [];
    let offset = 0;
    let r = 0;
    for (const c of chars) {
      while (r < ranges.length && ranges[r][1] <= offset) { r += 1; }
      if (!(r < ranges.length && offset >= ranges[r][0])) { kept.push(c); }
      offset += c.ch.length;
    }
    chars = kept;
  };
  remove(FRONT_MATTER);
  remove(DIRECTIVE);
  remove(COMMENT);
  while (chars.length && /\s/.test(chars[0].ch)) { chars.shift(); }
  return chars;
}

// Maps a 1-based line and UTF-16 column in Mermaid's cleaned text back to the caller's source.
function originalPosition(source, line, column) {
  const chars = cleanedPositions(source);
  let current = 1;
  let index = 0;
  while (index < chars.length && current < line) {
    if (chars[index].ch === '\n') { current += 1; }
    index += 1;
  }
  if (current !== line || chars.length === 0) { return { line: line, column: column }; }
  let advanced = 1;
  const target = column === undefined ? 1 : Math.max(1, column);
  while (index < chars.length - 1 && advanced < target && chars[index].ch !== '\n') {
    advanced += chars[index].ch.length;
    index += 1;
  }
  const c = chars[Math.min(index, chars.length - 1)];
  if (advanced < target) {
    // Past the end of the line or text: just after the last character.
    const width = c.ch === '\n' ? 0 : c.ch.length;
    return { line: c.line, column: column === undefined ? undefined : c.col + width, offset: c.off + width };
  }
  return { line: c.line, column: column === undefined ? undefined : c.col, offset: c.off };
}

function detect(source) {
  try { return mermaid.detectType(source); } catch (e) { return null; }
}

// Extracts a 1-based position from Mermaid's jison (hash.loc) or Langium (result) errors.
function diagnostic(error, source) {
  const message = String(error && error.message ? error.message : error);
  let line;
  let column;
  const loc = error && error.hash && error.hash.loc;
  if (loc && Number.isInteger(loc.first_line)) {
    line = loc.first_line;
    if (Number.isInteger(loc.first_column)) { column = loc.first_column + 1; }
  } else if (error && error.result) {
    const lexer = (error.result.lexerErrors || [])[0];
    const parser = (error.result.parserErrors || [])[0];
    if (lexer && Number.isInteger(lexer.line)) {
      line = lexer.line;
      column = Number.isInteger(lexer.column) ? lexer.column : undefined;
    } else if (parser && parser.token && Number.isInteger(parser.token.startLine)) {
      line = parser.token.startLine;
      column = Number.isInteger(parser.token.startColumn) ? parser.token.startColumn : undefined;
    }
  }
  const result = { message: message };
  if (line !== undefined && line > 0) {
    const mapped = originalPosition(source, line, column);
    result.line = mapped.line;
    if (mapped.column !== undefined) { result.column = mapped.column; }
    if (mapped.offset !== undefined) { result.offset = mapped.offset; }
  }
  const type = detect(source);
  if (type) { result.diagramType = type; }
  return result;
}

// Renames every ID below the root to `<prefix>-<n>` in document order and rewrites references.
// Mermaid's own IDs embed page-global counters and random values, so they differ between renders.
function scopeIdentifiers(svg, prefix) {
  svg.setAttribute('id', prefix);
  const renamed = new Map();
  for (const element of Array.from(svg.querySelectorAll('[id]'))) {
    const id = element.getAttribute('id');
    if (!renamed.has(id)) { renamed.set(id, prefix + '-' + (renamed.size + 1)); }
    element.setAttribute('id', renamed.get(id));
  }
  if (renamed.size === 0) { return; }
  const escape = function (s) { return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); };
  const ids = Array.from(renamed.keys()).sort(function (a, b) { return b.length - a.length; }).map(escape).join('|');
  const urlRef = new RegExp('url\\((["\']?)#(' + ids + ')\\1\\)', 'g');
  // Skip IDs that could be mistaken for hexadecimal colours in CSS.
  const cssIds = Array.from(renamed.keys()).filter(function (id) { return !/^[0-9a-f]{3,8}$/i.test(id); })
    .sort(function (a, b) { return b.length - a.length; }).map(escape).join('|');
  const cssRef = cssIds ? new RegExp('#(' + cssIds + ')(?![\\w-])', 'g') : null;
  const fix = function (value) {
    return value.replace(urlRef, function (_, q, id) { return 'url(' + q + '#' + renamed.get(id) + q + ')'; });
  };
  for (const element of [svg].concat(Array.from(svg.querySelectorAll('*')))) {
    for (const attribute of Array.from(element.attributes)) {
      const name = attribute.name;
      let value = attribute.value;
      if ((name === 'href' || name === 'xlink:href') && value.startsWith('#') && renamed.has(value.slice(1))) {
        value = '#' + renamed.get(value.slice(1));
      } else if (name === 'aria-labelledby' || name === 'aria-describedby') {
        value = value.split(/\s+/).map(function (id) { return renamed.get(id) || id; }).join(' ');
      } else if (value.indexOf('url(') !== -1) {
        value = fix(value);
      }
      if (value !== attribute.value) { element.setAttributeNS(attribute.namespaceURI, name, value); }
    }
  }
  for (const style of Array.from(svg.querySelectorAll('style'))) {
    let css = fix(style.textContent);
    if (cssRef) { css = css.replace(cssRef, function (_, id) { return '#' + renamed.get(id); }); }
    style.textContent = css;
  }
}

// HTML labels sit in foreignObject boxes measured with this system's fonts, and browsers clip
// foreignObject by default. Where the SVG is shown with a wider substitute font, the label must
// reach past its box instead of losing its last letters.
function showWholeLabels(svg) {
  for (const box of Array.from(svg.querySelectorAll('foreignObject'))) {
    if (!box.hasAttribute('overflow')) { box.setAttribute('overflow', 'visible'); }
  }
}

// Mermaid 12.3.0 measures an empty text line (two `<br/>` in a row, or the gap before an
// event-modeling frame's inline data) as SVG text holding only U+200B and takes a 0×0 box
// for "svg element not in render tree". WebKit's getBBox is 0×0 for such text, so give it
// one line's height and no width, as Chrome does. Only that exact case is changed; see
// Documentation/KNOWN-UPSTREAM-ISSUES.md.
const ZERO_WIDTH_ONLY = /^​+$/;
const nativeGetBBox = SVGGraphicsElement.prototype.getBBox;
SVGGraphicsElement.prototype.getBBox = function (options) {
  const box = nativeGetBBox.call(this, options);
  if (box.width !== 0 || box.height !== 0 || !(this instanceof SVGTextElement) ||
      !this.isConnected || !ZERO_WIDTH_ONLY.test(this.textContent)) {
    return box;
  }
  const probe = this.cloneNode(true);
  const walker = document.createTreeWalker(probe, NodeFilter.SHOW_TEXT);
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    node.data = node.data.replace(/​/g, 'X');
  }
  this.parentNode.insertBefore(probe, this.nextSibling);
  const line = nativeGetBBox.call(probe);
  probe.remove();
  return new DOMRect(box.x, line.y, 0, line.height);
};

// Mermaid and its layout libraries call Math.random; reseed it before every render.
let randomState = 0;
Math.random = function () {
  randomState = (randomState + 0x6D2B79F5) | 0;
  let t = randomState;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
function reseed() { randomState = 0x5eed; }

function clearScratch(id) {
  for (const candidate of [id, 'd' + id, 'i' + id]) {
    const node = document.getElementById(candidate);
    if (node && node.parentNode) { node.parentNode.removeChild(node); }
  }
}

// options: { id, theme, themeVariables, darkMode, fontFamily, lockTheme, htmlLabels, notebook }
window.renderMermaid = async function (source, options) {
  const box = document.getElementById('box');
  box.textContent = '';
  try {
    configure(options);
  } catch (e) {
    return { optionsError: String(e && e.message ? e.message : e) };
  }
  const id = options.id;
  reseed();
  try {
    await mermaid.parse(source);
    const { svg } = await mermaid.render(id, source);
    box.innerHTML = svg;
  } catch (e) {
    clearScratch(id);
    box.textContent = '';
    return { error: diagnostic(e, source) };
  }
  let el = box.querySelector('svg');
  if (!el) { return { error: { message: 'no diagram produced' } }; }
  scopeIdentifiers(el, id);
  showWholeLabels(el);
  const vb = el.viewBox && el.viewBox.baseVal;
  if (vb && vb.width > 0 && vb.height > 0) {
    el.setAttribute('width', String(Math.ceil(vb.width)));
    el.setAttribute('height', String(Math.ceil(vb.height)));
    el.style.maxWidth = 'none';
  }
  await document.fonts.ready;
  if (flag(options.notebook)) { el = drawAsNotebook(box, el); }
  const r = el.getBoundingClientRect();
  return { x: r.left, y: r.top, width: Math.ceil(r.width), height: Math.ceil(r.height),
           svg: new XMLSerializer().serializeToString(el) };
};

// Returns Mermaid's diagram identifier, or the first keyword of an unregistered type.
window.detectMermaidType = function (source) {
  configure({ theme: 'default', fontFamily: 'sans-serif', lockTheme: true });
  const type = detect(source);
  if (type) { return { type: type, supported: true }; }
  const chars = cleanedPositions(source).map(function (c) { return c.ch; }).join('');
  const keyword = /^[A-Za-z][\w-]*/.exec(chars);
  return keyword ? { type: keyword[0], supported: false } : {};
};

// Evaluates Mermaid's renderers and layout once so the first real diagram is faster.
window.prewarmMermaid = async function (fontFamily) {
  const box = document.getElementById('box');
  configure({ theme: 'default', fontFamily: fontFamily, lockTheme: true });
  const id = 'swift-mermaid-prewarm';
  try {
    await mermaid.render(id, 'flowchart LR\n  A[Warm] --> B[Up]');
  } catch (e) {
    clearScratch(id);
    return { error: String(e && e.message ? e.message : e) };
  }
  clearScratch(id);
  box.textContent = '';
  return { ready: true };
};
