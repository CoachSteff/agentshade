// Guest-side stage hand for the B-055 throwaway VM: records the display and moves the mouse.
// stage rec <out.mov> <seconds> [fps] [mbps] | stage drive <script> | stage windows
import AppKit
import AVFoundation
import ScreenCaptureKit
import VideoToolbox

final class Recorder: NSObject, SCStreamOutput, SCStreamDelegate {
    var writer: AVAssetWriter!, input: AVAssetWriterInput!, started = false, frames = 0, dropped = 0
    var last = CMTime.zero
    let q = DispatchQueue(label: "rec")
    func stream(_ s: SCStream, didStopWithError e: Error) { print("stream error", e); exit(3) }
    func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of t: SCStreamOutputType) {
        guard t == .screen, let a = CMSampleBufferGetSampleAttachmentsArray(b, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = a.first?[.status] as? Int, raw == SCFrameStatus.complete.rawValue else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(b)
        if !started { started = true; writer.startSession(atSourceTime: pts); print("first-frame", Date().timeIntervalSince1970); fflush(stdout) }
        last = pts
        if input.isReadyForMoreMediaData { if input.append(b) { frames += 1 } else { print("append failed", writer.error ?? ""); exit(4) } } else { dropped += 1 }
    }
    func run(_ out: String, _ secs: Double, _ fps: Int, _ mbps: Int) async throws {
        let c = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let d = c.displays[0]
        let f = SCContentFilter(display: d, excludingWindows: [])
        let cfg = SCStreamConfiguration()
        cfg.width = Int(Float(d.width) * f.pointPixelScale); cfg.height = Int(Float(d.height) * f.pointPixelScale)
        cfg.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        cfg.showsCursor = true; cfg.queueDepth = 8; cfg.captureResolution = .best
        cfg.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        cfg.colorSpaceName = CGColorSpace.sRGB
        cfg.colorMatrix = CGDisplayStream.yCbCrMatrix_ITU_R_709_2
        print("size", cfg.width, cfg.height)
        let url = URL(fileURLWithPath: out); try? FileManager.default.removeItem(at: url)
        writer = try AVAssetWriter(url: url, fileType: .mov)
        input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.hevc, AVVideoWidthKey: cfg.width, AVVideoHeightKey: cfg.height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: mbps * 1_000_000, AVVideoExpectedSourceFrameRateKey: fps,
                                              AVVideoMaxKeyFrameIntervalKey: 60, kVTCompressionPropertyKey_RealTime as String: true]])
        input.expectsMediaDataInRealTime = true
        writer.add(input); writer.startWriting()
        let s = SCStream(filter: f, configuration: cfg, delegate: self)
        try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: q)
        try await s.startCapture()
        try await Task.sleep(for: .seconds(secs))
        try await s.stopCapture()
        q.sync {}
        input.markAsFinished(); await writer.finishWriting()
        print("done frames", frames, "dropped", dropped, "fps", Double(frames) / secs, writer.error ?? "")
    }
}

func pos() -> CGPoint { CGEvent(source: nil)!.location }
let src = CGEventSource(stateID: .hidSystemState)
var held = false
func post(_ t: CGEventType, _ p: CGPoint) {
    let e = CGEvent(mouseEventSource: src, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!
    if t == .leftMouseDown || t == .leftMouseUp { e.setIntegerValueField(.mouseEventClickState, value: 1) }
    e.post(tap: .cghidEventTap)
}
func glide(to b: CGPoint, _ dur: Double) {
    let a = pos(), n = max(1, Int(dur * 60)), t0 = Date()
    for i in 1...n {
        let x = Double(i) / Double(n), k = x * x * x * (x * (x * 6 - 15) + 10)
        post(held ? .leftMouseDragged : .mouseMoved, CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k))
        let due = t0.addingTimeInterval(dur * x).timeIntervalSinceNow
        if due > 0 { Thread.sleep(forTimeInterval: due) }
    }
}
let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "rec":
    _ = NSApplication.shared
    let r = Recorder()
    Task { do { try await r.run(args[2], Double(args[3])!, args.count > 4 ? Int(args[4])! : 60, args.count > 5 ? Int(args[5])! : 120); exit(0) } catch { print("ERR", error); exit(2) } }
    RunLoop.main.run()
case "drive":
    for line in try! String(contentsOfFile: args[2], encoding: .utf8).split(separator: "\n") {
        let w = line.split(separator: " ").map(String.init); guard let c = w.first, !c.hasPrefix("#") else { continue }
        print(Date().timeIntervalSince1970, line); fflush(stdout)
        switch c {
        case "move": glide(to: CGPoint(x: Double(w[1])!, y: Double(w[2])!), Double(w[3])!)
        case "down": post(.leftMouseDown, pos()); held = true
        case "up": post(.leftMouseUp, pos()); held = false
        case "click": post(.leftMouseDown, pos()); Thread.sleep(forTimeInterval: 0.09); post(.leftMouseUp, pos())
        case "wait": Thread.sleep(forTimeInterval: Double(w[1])!)
        default: print("?", line)
        }
    }
case "windows":
    for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] {
        let b = w[kCGWindowBounds as String] as! [String: Any]
        print(w[kCGWindowOwnerName as String] ?? "", w[kCGWindowLayer as String]!, b["X"]!, b["Y"]!, b["Width"]!, b["Height"]!, w[kCGWindowName as String] ?? "")
    }
    print("screen", NSScreen.main!.frame, NSScreen.main!.backingScaleFactor)
case "trust": print("ax", AXIsProcessTrusted(), "sr", CGPreflightScreenCaptureAccess())
default: print("usage")
}
