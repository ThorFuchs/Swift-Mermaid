// SPDX-License-Identifier: Apache-2.0
// Spike: SVG -> vector PDF (usvg + krilla-svg) and SVG -> PNG (resvg), with timings.
// Usage: svgpdf-tool <in-dir> <out-dir> <png-scale>
use std::{env, fs, path::Path, sync::Arc, time::Instant};

use krilla::{geom::Size, page::PageSettings, Document};
use krilla_svg::{SurfaceExt, SvgSettings};
use resvg::tiny_skia;

fn main() {
    let args: Vec<String> = env::args().collect();
    let (input, output) = (Path::new(&args[1]), Path::new(&args[2]));
    let scale: f32 = args.get(3).and_then(|s| s.parse().ok()).unwrap_or(2.0);
    fs::create_dir_all(output).unwrap();

    let start = Instant::now();
    let mut db = usvg::fontdb::Database::new();
    db.load_system_fonts();
    // Match Chromium's generic families on this machine (fc-match).
    db.set_sans_serif_family("Inter");
    db.set_serif_family("DejaVu Serif");
    db.set_monospace_family("DejaVu Sans Mono");
    let fontdb = Arc::new(db);
    eprintln!("fontdb: {} faces in {:.1} ms", fontdb.len(), start.elapsed().as_secs_f64() * 1000.0);

    let mut entries: Vec<_> = fs::read_dir(input).unwrap().filter_map(|e| e.ok()).map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|e| e == "svg")).collect();
    entries.sort();
    println!("name,parse_ms,pdf_ms,png_ms,pdf_bytes,width,height,status");
    for path in entries {
        let name = path.file_stem().unwrap().to_string_lossy().to_string();
        let text = fs::read_to_string(&path).unwrap();
        let options = usvg::Options { fontdb: fontdb.clone(), font_family: "Inter".into(), ..Default::default() };

        let t0 = Instant::now();
        let tree = match usvg::Tree::from_str(&text, &options) {
            Ok(tree) => tree,
            Err(e) => { println!("{name},,,,,,,parse-error: {e}"); continue; }
        };
        let parse_ms = t0.elapsed().as_secs_f64() * 1000.0;

        let t1 = Instant::now();
        let size = tree.size();
        let mut document = Document::new();
        let mut page = document.start_page_with(PageSettings::new(Size::from_wh(size.width(), size.height()).unwrap()));
        let mut surface = page.surface();
        let drawn = surface.draw_svg(&tree, Size::from_wh(size.width(), size.height()).unwrap(), SvgSettings::default());
        surface.finish();
        page.finish();
        let pdf = match document.finish() {
            Ok(pdf) => pdf,
            Err(e) => { println!("{name},{parse_ms:.2},,,,,,pdf-error: {e:?}"); continue; }
        };
        let pdf_ms = t1.elapsed().as_secs_f64() * 1000.0;
        fs::write(output.join(format!("{name}.pdf")), &pdf).unwrap();

        let t2 = Instant::now();
        let (w, h) = ((size.width() * scale).ceil() as u32, (size.height() * scale).ceil() as u32);
        let mut pixmap = tiny_skia::Pixmap::new(w, h).unwrap();
        pixmap.fill(tiny_skia::Color::WHITE);
        resvg::render(&tree, tiny_skia::Transform::from_scale(scale, scale), &mut pixmap.as_mut());
        let png_ms = t2.elapsed().as_secs_f64() * 1000.0;
        pixmap.save_png(output.join(format!("{name}.resvg.png"))).unwrap();

        let status = if drawn.is_some() { "ok" } else { "draw-failed" };
        println!("{name},{parse_ms:.2},{pdf_ms:.2},{png_ms:.2},{},{:.1},{:.1},{status}", pdf.len(), size.width(), size.height());
    }
}
