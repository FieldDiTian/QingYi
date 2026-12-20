import Cocoa
import Vision

let im = NSImage(contentsOfFile: CommandLine.arguments[1])!.cgImage(
  forProposedRect: nil, context: nil, hints: nil)!
let req = VNRecognizeTextRequest()
req.recognitionLevel = .fast
try VNImageRequestHandler(cgImage: im).perform([req])
let screen = NSScreen.screens[0].frame
for obs in req.results! {
  let c = obs.topCandidates(1)[0]
  if c.string.contains("robot"), let r = c.string.range(of: "account"),
    let box = try c.boundingBox(for: r)?.boundingBox
  {
    print(Int(box.midX * screen.width), Int((1 - box.midY) * screen.height))
    break
  }
}
