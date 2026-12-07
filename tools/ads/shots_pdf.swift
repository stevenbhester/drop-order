// Lays the screenshot pass's frames out as a sheet (PDF): three to a page, each with its caption underneath.
//   swiftc -O tools/ads/shots_pdf.swift -o <bin>; <bin> <frames dir with shots.json> <out.pdf>
import AppKit
import CoreGraphics

let a = CommandLine.arguments
let dir = URL(fileURLWithPath: a[1]); let out = URL(fileURLWithPath: a[2])
struct Shot: Decodable { let file: String; let caption: String }
struct Sheet: Decodable { let shots: [Shot] }
let sheet = try JSONDecoder().decode(Sheet.self, from: Data(contentsOf: dir.appendingPathComponent("shots.json")))

let W: CGFloat = 792, H: CGFloat = 612            // US Letter, landscape
var box = CGRect(x: 0, y: 0, width: W, height: H)
let ctx = CGContext(out as CFURL, mediaBox: &box, nil)!
let ink = NSColor(calibratedRed: 0.17, green: 0.13, blue: 0.2, alpha: 1)
let soft = NSColor(calibratedRed: 0.17, green: 0.13, blue: 0.2, alpha: 0.6)
func text(_ s: String, _ r: CGRect, _ size: CGFloat, _ weight: NSFont.Weight, _ col: NSColor, _ align: NSTextAlignment = .center) {
	let p = NSMutableParagraphStyle(); p.alignment = align; p.lineBreakMode = .byWordWrapping; p.lineSpacing = 1.5
	let str = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: col, .paragraphStyle: p])
	let g = NSGraphicsContext(cgContext: ctx, flipped: false)
	NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = g
	str.draw(with: r, options: [.usesLineFragmentOrigin])
	NSGraphicsContext.restoreGraphicsState()
}
let per = 3
let pages = (sheet.shots.count + per - 1) / per
for page in 0..<pages {
	ctx.beginPDFPage(nil)
	ctx.setFillColor(NSColor(calibratedRed: 0.99, green: 0.97, blue: 0.93, alpha: 1).cgColor)
	ctx.fill(box)
	text("Last Mile", CGRect(x: 40, y: H - 62, width: 300, height: 34), 24, .heavy, ink, .left)
	text("Gameplay screenshots, captured from the game  ·  \(page + 1) of \(pages)", CGRect(x: W - 440, y: H - 56, width: 400, height: 20), 10.5, .regular, soft, .right)
	let imgH: CGFloat = 420, gap: CGFloat = 44
	var imgW = imgH * 9 / 16
	if let f0 = sheet.shots.first, let i0 = NSImage(contentsOf: dir.appendingPathComponent(f0.file + ".png")) { imgW = imgH * i0.size.width / i0.size.height }
	let total = CGFloat(per) * imgW + CGFloat(per - 1) * gap
	for k in 0..<per {
		let i = page * per + k
		if i >= sheet.shots.count { break }
		let s = sheet.shots[i]
		let x = (W - total) / 2 + CGFloat(k) * (imgW + gap), y: CGFloat = 108
		let url = dir.appendingPathComponent(s.file + ".png")
		guard let img = NSImage(contentsOf: url) else { continue }
		var r = CGRect(origin: .zero, size: img.size)
		let cg = img.cgImage(forProposedRect: &r, context: nil, hints: nil)!
		let frame = CGRect(x: x, y: y, width: imgW, height: imgH)
		ctx.saveGState()
		ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 10, color: NSColor(white: 0, alpha: 0.22).cgColor)
		ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 14, cornerHeight: 14, transform: nil))
		ctx.setFillColor(NSColor.white.cgColor); ctx.fillPath()
		ctx.restoreGState()
		ctx.saveGState()
		ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 14, cornerHeight: 14, transform: nil)); ctx.clip()
		ctx.interpolationQuality = .high
		ctx.draw(cg, in: frame)
		ctx.restoreGState()
		text(s.caption, CGRect(x: x - 20, y: 30, width: imgW + 40, height: 66), 10.5, .medium, ink)
	}
	ctx.endPDFPage()
}
ctx.closePDF()
print("wrote \(out.path): \(sheet.shots.count) screenshots on \(pages) page(s)")
