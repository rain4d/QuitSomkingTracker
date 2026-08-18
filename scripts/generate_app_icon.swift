import AppKit
import CoreGraphics

// 生成 1024×1024 无 alpha 通道的 App 图标（App Store 硬性要求）。
// 设计：橙色渐变背景 + 白色禁烟符号（圆环 + 斜线 + 香烟）。
// 用法：swift scripts/generate_app_icon.swift <输出路径.png>
// 需在装有 macOS Swift 工具链的机器上运行（无需 Xcode）。

let size = 1024
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(
    data: nil, width: size, height: size,
    bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else { fatalError("无法创建画布") }

// 背景：顶部浅橙 → 底部深橙的垂直渐变
let top = CGColor(red: 1.00, green: 0.71, blue: 0.25, alpha: 1)
let bottom = CGColor(red: 0.95, green: 0.42, blue: 0.00, alpha: 1)
if let gradient = CGGradient(colorsSpace: colorSpace, colors: [top, bottom] as CFArray, locations: [0, 1]) {
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 1024), end: CGPoint(x: 512, y: 0), options: [])
}

let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
let accent = CGColor(red: 1.00, green: 0.58, blue: 0.00, alpha: 1)

// 禁烟圆环
ctx.setStrokeColor(white)
ctx.setLineWidth(72)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.strokeEllipse(in: CGRect(x: 512 - 310, y: 512 - 310, width: 620, height: 620))

// 禁烟斜线（从左上到右下）
ctx.move(to: CGPoint(x: 290, y: 734))
ctx.addLine(to: CGPoint(x: 734, y: 290))
ctx.strokePath()

// 香烟：白色烟身 + 橙色过滤嘴/烟头（水平，位于圆心下方）
ctx.setFillColor(white)
ctx.fill(CGRect(x: 380, y: 552, width: 240, height: 80))
ctx.setFillColor(accent)
ctx.fill(CGRect(x: 620, y: 552, width: 56, height: 80)) // 过滤嘴
ctx.fill(CGRect(x: 356, y: 552, width: 24, height: 80)) // 烟头

guard let image = ctx.makeImage() else { fatalError("生成图片失败") }
let rep = NSBitmapImageRep(cgImage: image)
guard let data = rep.representation(using: .png, properties: [:]) else { fatalError("编码 PNG 失败") }

let output = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png")
try data.write(to: output)
print("已生成 \(output.path)（\(size)×\(size)）")
