import SwiftUI

enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case space, lore, forest, grid, ocean, aurora, christmas
    var id: String { rawValue }
    var theme: Theme { Theme.all[self]! }
}

/// Everything that gives the overlay its mood. The layout and the meaning stay the same in every theme.
struct Theme {
    enum Layer { case none, parchment, canopy, grid, rays, aurora, christmas }
    enum Motes { case orbit, rise, drift, fall }
    enum Paths { case spiral, circuit, vine }

    var name: String
    var tagline: String
    var base: RGB                  // the darkness behind everything
    var nebula: [RGB]              // three slow clouds of colour
    var ink: RGB                   // rings, ticks and words
    var core: RGB                  // the core when nothing is working; it mixes with model colours when they are
    var models: [ModelFamily: RGB]
    var motes: RGB
    var moteMotion: Motes
    var stars: RGB
    var plate: RGB                 // fill of the harness hexagons
    var layer: Layer
    var paths: Paths
    var design: Font.Design

    func tint(_ m: ModelFamily) -> RGB { models[m] ?? m.rgb }

    static let all: [ThemeID: Theme] = [
        .space: Theme(name: "Deep Space", tagline: "Nebulae, starlight and a galactic core",
                      base: RGB(hex: "03040A"), nebula: [RGB(hex: "3B2D8F"), RGB(hex: "0E4C7A"), RGB(hex: "5A1E6E")],
                      ink: .white, core: RGB(hex: "8FA8FF"), models: [:], motes: RGB(hex: "BFD4FF"), moteMotion: .orbit,
                      stars: .white, plate: RGB(hex: "0A0D18"), layer: .none, paths: .spiral, design: .default),

        .lore: Theme(name: "Elder Lore", tagline: "Gold, parchment and drifting embers, as in an old tale",
                     base: RGB(hex: "0C0905"), nebula: [RGB(hex: "6B4A1A"), RGB(hex: "3A2A12"), RGB(hex: "2B3A26")],
                     ink: RGB(hex: "F1E2BE"), core: RGB(hex: "FFC46B"),
                     models: [.claude: RGB(hex: "E2AE52"), .chatgpt: RGB(hex: "CFD6DE"), .gemini: RGB(hex: "86AED0"),
                              .mistral: RGB(hex: "D0814A"), .local: RGB(hex: "93B470"), .other: RGB(hex: "A89C86")],
                     motes: RGB(hex: "FFB35A"), moteMotion: .rise, stars: RGB(hex: "FFE6AE"), plate: RGB(hex: "17110A"),
                     layer: .parchment, paths: .spiral, design: .serif),

        .forest: Theme(name: "Living Forest", tagline: "Fireflies, moss light and sunbeams through leaves",
                       base: RGB(hex: "040A06"), nebula: [RGB(hex: "1F4D2B"), RGB(hex: "0F3326"), RGB(hex: "3D5A1E")],
                       ink: RGB(hex: "E2F1D9"), core: RGB(hex: "D6F27A"),
                       models: [.claude: RGB(hex: "EFAE72"), .chatgpt: RGB(hex: "7EE0A5"), .gemini: RGB(hex: "86C8E8"),
                                .mistral: RGB(hex: "F2D46B"), .local: RGB(hex: "C9A6EA"), .other: RGB(hex: "A7B89C")],
                       motes: RGB(hex: "D8FF7A"), moteMotion: .drift, stars: RGB(hex: "CFE8C0"), plate: RGB(hex: "0A140C"),
                       layer: .canopy, paths: .vine, design: .rounded),

        .grid: Theme(name: "Neon Grid", tagline: "Light trails racing over a glowing digital floor",
                     base: RGB(hex: "000306"), nebula: [RGB(hex: "00393F"), RGB(hex: "001A2E"), RGB(hex: "2A1000")],
                     ink: RGB(hex: "BFF7FF"), core: RGB(hex: "7FF6FF"),
                     models: [.claude: RGB(hex: "FF9A2E"), .chatgpt: RGB(hex: "2EF2FF"), .gemini: RGB(hex: "4D86FF"),
                              .mistral: RGB(hex: "FFE14D"), .local: RGB(hex: "FF3DCB"), .other: RGB(hex: "9FB3C0")],
                     motes: RGB(hex: "2EF2FF"), moteMotion: .fall, stars: RGB(hex: "7FF6FF"), plate: RGB(hex: "000A10"),
                     layer: .grid, paths: .circuit, design: .monospaced),

        .ocean: Theme(name: "Deep Ocean", tagline: "Bioluminescence, light shafts and rising bubbles",
                      base: RGB(hex: "010812"), nebula: [RGB(hex: "063A55"), RGB(hex: "042033"), RGB(hex: "0B4A4A")],
                      ink: RGB(hex: "D2F4FF"), core: RGB(hex: "8FF0FF"),
                      models: [.claude: RGB(hex: "FF8FA3"), .chatgpt: RGB(hex: "4FFFD2"), .gemini: RGB(hex: "4FA8FF"),
                               .mistral: RGB(hex: "FFD36B"), .local: RGB(hex: "B58CFF"), .other: RGB(hex: "8FB0C0")],
                      motes: RGB(hex: "A8E9FF"), moteMotion: .rise, stars: RGB(hex: "9FDFFF"), plate: RGB(hex: "03111C"),
                      layer: .rays, paths: .vine, design: .default),

        .aurora: Theme(name: "Northern Lights", tagline: "Aurora curtains over a polar night, with falling snow",
                       base: RGB(hex: "02060B"), nebula: [RGB(hex: "0D3B3A"), RGB(hex: "1E1446"), RGB(hex: "08283A")],
                       ink: RGB(hex: "E8F6FF"), core: RGB(hex: "B9FFE0"),
                       models: [.claude: RGB(hex: "FF9EB5"), .chatgpt: RGB(hex: "5CFFB0"), .gemini: RGB(hex: "6FA8FF"),
                                .mistral: RGB(hex: "FFE38A"), .local: RGB(hex: "C79BFF"), .other: RGB(hex: "AFC0D0")],
                       motes: RGB(hex: "F2F8FF"), moteMotion: .fall, stars: .white, plate: RGB(hex: "060D16"),
                       layer: .aurora, paths: .spiral, design: .default),

        .christmas: Theme(name: "Christmas Eve", tagline: "Fairy lights, decorated firs and quiet snowfall",
                          base: RGB(hex: "050A12"), nebula: [RGB(hex: "5A1420"), RGB(hex: "0F4028"), RGB(hex: "4A3210")],
                          ink: RGB(hex: "FFF4E2"), core: RGB(hex: "FFCF70"),
                          models: [.claude: RGB(hex: "FF6459"), .chatgpt: RGB(hex: "4FD67E"), .gemini: RGB(hex: "7CB8FF"),
                                   .mistral: RGB(hex: "FFC24A"), .local: RGB(hex: "F2A0D0"), .other: RGB(hex: "C9CDD6")],
                          motes: RGB(hex: "F7FAFF"), moteMotion: .fall, stars: RGB(hex: "FFF3D6"), plate: RGB(hex: "10131A"),
                          layer: .christmas, paths: .spiral, design: .serif),
    ]
}
