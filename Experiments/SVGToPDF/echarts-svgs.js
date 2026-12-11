// SPDX-License-Identifier: Apache-2.0
// Writes the Swift-ECharts sample charts as SVG, using its engine.js and bundled ECharts in a bare
// Node vm context (text measured with a fixed width per character).
// Usage: node echarts-svgs.js <Swift-ECharts checkout> <output dir> [font family]
const vm = require('vm'), fs = require('fs');
const root = process.argv[2], out = process.argv[3];
const ctx = vm.createContext({});
ctx.__measureText = (t, f) => t.length * 7;
vm.runInContext(fs.readFileSync(root + '/Sources/ECharts/Resources/engine.js', 'utf8'), ctx);
vm.runInContext(fs.readFileSync(root + '/Sources/ECharts/Resources/echarts/echarts.min.js', 'utf8'), ctx);
const samples = fs.readFileSync(root + '/Tests/EChartsTests/Samples.swift', 'utf8');
const re = /static let (\w+) = #+"(.*)"#+/g; let m;
while ((m = re.exec(samples))) {
  const r = ctx.echartsSVG(m[2], { width: 600, height: 400, theme: 'default', fontFamily: process.argv[4] || 'sans-serif', lockTheme: true, idPrefix: 'chart' });
  fs.writeFileSync(out + '/' + m[1] + '.svg', r.svg || JSON.stringify(r));
}
