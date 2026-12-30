import AppKit
let dir=URL(fileURLWithPath:CommandLine.arguments[1])
for size in [16,32,128,256,512] {
    for factor in 1...2 {
        let n=size*factor
        let pixels=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        let ctx=NSGraphicsContext(bitmapImageRep:pixels)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=ctx
        ctx.cgContext.scaleBy(x: CGFloat(n)/1024,y: CGFloat(n)/1024)
        let box=NSBezierPath(roundedRect:NSRect(x:93,y:93,width:838,height:838),xRadius:194,yRadius:194)
        NSGradient(starting:NSColor(calibratedRed:0.09,green:0.075,blue:0.095,alpha:1),ending:NSColor(calibratedRed:0.26,green:0.20,blue:0.19,alpha:1))!.draw(in:box,angle:72)
        NSColor.white.withAlphaComponent(0.15).setStroke()
        box.lineWidth=5;box.stroke()
        let moon=NSBezierPath()
        moon.move(to:NSPoint(x:533,y:824))
        moon.curve(to:NSPoint(x:811,y:415),controlPoint1:NSPoint(x:405,y:578),controlPoint2:NSPoint(x:609,y:360))
        moon.curve(to:NSPoint(x:533,y:824),controlPoint1:NSPoint(x:610,y:-62),controlPoint2:NSPoint(x:-61,y:586))
        NSGradient(starting:NSColor(calibratedRed:0.99,green:0.46,blue:0.065,alpha:1),ending:NSColor(calibratedRed:1,green:0.87,blue:0.53,alpha:1))!.draw(in:moon,angle:78)
        let line=NSBezierPath()
        line.move(to:NSPoint(x:576,y:640))
        for (x,y) in [(632,640),(668,718),(717,571),(750,640),(806,640)] {
            line.line(to:NSPoint(x:x,y:y))
        }
        line.lineWidth=32;line.lineCapStyle = .round;line.lineJoinStyle = .round
        NSColor(calibratedRed:1,green:0.82,blue:0.38,alpha:1).setStroke();line.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let file="icon_\(size)x\(size)"+(factor==2 ? "@2x":"")+".png"
        try pixels.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(file))
    }
}
