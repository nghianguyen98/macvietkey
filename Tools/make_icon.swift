// Ve logo MacKeyViet va xuat bo anh .iconset.
// Dung:  swift Tools/make_icon.swift <thu_muc>.iconset
//        iconutil -c icns <thu_muc>.iconset -o Sources/OpenKey/macOS/ModernKey/Resources/Icon.icns
import AppKit

func rgb(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func draw(_ c: CGContext) {   // he toa do 1024x1024, goc duoi trai
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let body = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                      cornerWidth: 186, cornerHeight: 186, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -12 * c.ctm.a), blur: 28 * c.ctm.a, color: rgb(0x000000, 0.30))
    c.addPath(body); c.setFillColor(rgb(0xC81E2B)); c.fillPath()
    c.restoreGState()

    c.saveGState()
    c.addPath(body); c.clip()
    let g = CGGradient(colorsSpace: space, colors: [rgb(0xF04A50), rgb(0xA80F1E)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(g, start: CGPoint(x: 300, y: 924), end: CGPoint(x: 724, y: 100),
                         options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.restoreGState()

    c.setLineCap(.round); c.setLineJoin(.round)
    // chu V
    c.setStrokeColor(rgb(0xFFFFFF)); c.setLineWidth(112)
    c.move(to: CGPoint(x: 318, y: 566)); c.addLine(to: CGPoint(x: 512, y: 250)); c.addLine(to: CGPoint(x: 706, y: 566))
    c.strokePath()
    // dau mu + dau sac
    c.setStrokeColor(rgb(0xFFD65A)); c.setLineWidth(60)
    c.move(to: CGPoint(x: 410, y: 674)); c.addLine(to: CGPoint(x: 502, y: 748)); c.addLine(to: CGPoint(x: 594, y: 674))
    c.strokePath()
    c.move(to: CGPoint(x: 632, y: 746)); c.addLine(to: CGPoint(x: 694, y: 808))
    c.strokePath()
}

let out = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
        draw(c)
        let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
        let suffix = scale == 2 ? "@2x" : ""
        try! png.write(to: URL(fileURLWithPath: "\(out)/icon_\(base)x\(base)\(suffix).png"))
    }
}
