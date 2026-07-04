import Foundation

enum LayoutDirection {
    case enToRu
    case ruToEn
}

enum LayoutConverter {
    private static let enToRu: [Character: Character] = {
        var map: [Character: Character] = [:]
        let pairs: [(Character, Character)] = [
            ("`", "ё"), ("q", "й"), ("w", "ц"), ("e", "у"), ("r", "к"),
            ("t", "е"), ("y", "н"), ("u", "г"), ("i", "ш"), ("o", "щ"),
            ("p", "з"), ("a", "ф"), ("s", "ы"), ("d", "в"), ("f", "а"),
            ("g", "п"), ("h", "р"), ("j", "о"), ("k", "л"), ("l", "д"),
            ("z", "я"), ("x", "ч"), ("c", "с"), ("v", "м"), ("b", "и"),
            ("n", "т"), ("m", "ь"),
        ]
        for (en, ru) in pairs {
            map[en] = ru
            if let enUpper = en.uppercased().first, enUpper != en {
                let ruUpper = String(ru).uppercased()
                if ruUpper.count == 1, let ruChar = ruUpper.first {
                    map[enUpper] = ruChar
                }
            }
        }
        map["~"] = "Ё"
        return map
    }()

    private static let ruToEn: [Character: Character] = {
        var map: [Character: Character] = [:]
        for (en, ru) in enToRu {
            map[ru] = en
        }
        return map
    }()

    static func convert(_ text: String) -> String {
        convert(text, direction: detectDirection(text))
    }

    static func detectDirection(_ text: String) -> LayoutDirection {
        var latin = 0
        var cyrillic = 0
        for char in text {
            if enToRu[char] != nil {
                latin += 1
            } else if ruToEn[char] != nil {
                cyrillic += 1
            }
        }
        return latin >= cyrillic ? .enToRu : .ruToEn
    }

    static func convert(_ text: String, direction: LayoutDirection) -> String {
        let map = direction == .enToRu ? enToRu : ruToEn
        return String(text.map { map[$0] ?? $0 })
    }
}
