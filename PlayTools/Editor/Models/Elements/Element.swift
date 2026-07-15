import GameController

// Data structure definition should match those in
// https://github.com/PlayCover/PlayCover/blob/develop/PlayCover/Model/Keymapping.swift
struct KeyModelTransform: Codable {
    var size: CGFloat
    var xCoord: CGFloat
    var yCoord: CGFloat
}

protocol BaseElement: Codable {
    var keyName: String { get set }
    var transform: KeyModelTransform { get set }
}

// controller buttons are indexed with names
struct Button: BaseElement {
    var keyCode: Int
    var keyName: String
    var transform: KeyModelTransform

    init(keyCode: Int, keyName: String, transform: KeyModelTransform) {
        self.keyCode = keyCode
        self.keyName = keyName
        self.transform = transform
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let keyCode = try container.decode(Int.self, forKey: .keyCode)
        let keyName = try container.decodeIfPresent(String.self, forKey: .keyName) ?? ""
        let transform = try container.decode(KeyModelTransform.self, forKey: .transform)
        self.init(keyCode: keyCode, keyName: keyName, transform: transform)
    }
}

enum JoystickMode: Int, Codable {
    case FIXED
    case FLOATING
}

struct Joystick: BaseElement {
    static let defaultMode = JoystickMode.FIXED
    var upKeyCode: Int
    var rightKeyCode: Int
    var downKeyCode: Int
    var leftKeyCode: Int
    var keyName: String
    var transform: KeyModelTransform
    var mode: JoystickMode?

    init(upKeyCode: Int, rightKeyCode: Int, downKeyCode: Int, leftKeyCode: Int,
         keyName: String = "Keyboard", transform: KeyModelTransform, mode: JoystickMode? = nil) {
        self.upKeyCode = upKeyCode
        self.rightKeyCode = rightKeyCode
        self.downKeyCode = downKeyCode
        self.leftKeyCode = leftKeyCode
        self.keyName = keyName
        self.transform = transform
        self.mode = mode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            upKeyCode: try container.decode(Int.self, forKey: .upKeyCode),
            rightKeyCode: try container.decode(Int.self, forKey: .rightKeyCode),
            downKeyCode: try container.decode(Int.self, forKey: .downKeyCode),
            leftKeyCode: try container.decode(Int.self, forKey: .leftKeyCode),
            keyName: try container.decodeIfPresent(String.self, forKey: .keyName) ?? "Keyboard",
            transform: try container.decode(KeyModelTransform.self, forKey: .transform),
            mode: try container.decodeIfPresent(JoystickMode.self, forKey: .mode)
        )
    }
}

struct MouseArea: BaseElement {
    var keyName: String
    var transform: KeyModelTransform
    init(transform: KeyModelTransform) {
        self.transform = transform
        self.keyName = "Mouse"
    }
    init(keyName: String, transform: KeyModelTransform) {
        self.transform = transform
        self.keyName = keyName
    }
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let transform = try container.decode(KeyModelTransform.self, forKey: .transform)
        let keyName = try container.decodeIfPresent(String.self, forKey: .keyName) ?? "Mouse"
        self.init(keyName: keyName, transform: transform)
    }
}

// This is currently not stored
// Prepare to add swipe mapping
// Swipe mapping starts from a user-defined pos,
// and move to a user-defined pos (polar coordinate system defined by size and angle)
// and end.
struct Swipe: BaseElement {
    var keyName: String
    var transform: KeyModelTransform
    // [0, 2 * PI)
    var angle: CGFloat
}
