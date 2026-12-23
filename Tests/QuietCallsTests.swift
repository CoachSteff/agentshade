import Foundation

func quietCallsTests() {
    check(!ShadeSettings().quietCalls, "call check: off by default")

    /// Settings as stored on disk, changed by hand.
    func stored(_ s: ShadeSettings, _ change: (inout [String: Any]) -> Void = { _ in }) -> Data {
        var dict = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(s)) as! [String: Any]
        change(&dict)
        return try! JSONSerialization.data(withJSONObject: dict)
    }
    var other = ShadeSettings()
    other.awayDelay = 300; other.quietMeetings = true; other.quietDisplayAwake = false; other.chime = false

    // Up to 1.9.1 every save stored quietCalls, on unless turned off, and never whether anyone chose it.
    for old in [true, false] {
        let loaded = ShadeSettings.decoded(from: stored(other) { $0["quietCalls"] = old; $0["quietCallsChosen"] = nil })
        check(!loaded.quietCalls && !loaded.quietCallsChosen, "call check: \(old) from an older version loads as off")
        check(loaded == other, "call check: the other settings from an older version stay")
        check(ShadeSettings.decoded(from: stored(loaded)) == loaded, "call check: still off after the next save")
    }
    let missing = ShadeSettings.decoded(from: stored(other) { $0["quietCalls"] = nil; $0["quietCallsChosen"] = nil })
    check(missing == other, "call check: off when nothing was stored for it")

    // Turning it on or off is a choice, and a choice survives saving and loading.
    var on = other; on.quietCalls = true
    check(on.quietCallsChosen, "call check: turning it on records the choice")
    check(ShadeSettings.decoded(from: stored(on)) == on, "call check: turned on stays on, with the other settings")
    var off = on; off.quietCalls = false
    check(off.quietCallsChosen, "call check: turning it off records the choice")
    check(ShadeSettings.decoded(from: stored(off)) == off, "call check: turned off stays off, with the other settings")
    check(ShadeSettings.decoded(from: stored(on) { $0["fromANewerVersion"] = 1 }) == on, "call check: unknown keys from a newer version change nothing")
}
