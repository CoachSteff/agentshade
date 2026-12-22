import Foundation

func returnCornerTests() {
    check(ShadeSettings().returnCorner == .topRight, "return corner: top right by default")
    // Settings saved before the choice existed: everything stored except the new key.
    var old = ShadeSettings(); old.awayDelay = 300
    var dict = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as! [String: Any]
    check(dict.removeValue(forKey: "returnCorner") as? String == "topRight", "return corner: saved under its own key")
    let loaded = ShadeSettings.decoded(from: try! JSONSerialization.data(withJSONObject: dict))
    check(loaded.returnCorner == .topRight && loaded.awayDelay == 300, "return corner: older settings keep top right and the rest")
    for corner in ReturnCorner.allCases {
        var s = ShadeSettings(); s.returnCorner = corner
        check(ShadeSettings.decoded(from: try! JSONEncoder().encode(s)).returnCorner == corner, "return corner: \(corner.rawValue) survives saving and loading")
    }

    // A panel that fits stays centred; one that would reach a button on its side slides just clear of it.
    for corner in ReturnCorner.allCases {
        check(corner.panelTop(height: 560, screen: 1125) == 282.5, "return corner: \(corner.rawValue) leaves a panel that fits centred")
    }
    check(ReturnCorner.topRight.panelTop(height: 800, screen: 900) == ReturnCorner.strip, "return corner: a tall panel starts below a top right button")
    check(ReturnCorner.bottomRight.panelTop(height: 800, screen: 900) + 800 == 900 - ReturnCorner.strip, "return corner: a tall panel ends above a bottom right button")
    check(ReturnCorner.topLeft.panelTop(height: 800, screen: 900) == 50 && ReturnCorner.bottomLeft.panelTop(height: 800, screen: 900) == 50,
          "return corner: a button on the left never moves the panel")
}
