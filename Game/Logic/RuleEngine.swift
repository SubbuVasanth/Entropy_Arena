import SwiftUI

struct RuleEngine {

    static func violates(
        rule: RuleType,
        object: FallingObject
    ) -> Bool {
        switch rule {
        case .avoidColor(let color):
            return object.color == color
        case .avoidShape(let shape):
            return object.shape == shape
        }
    }

    static func ruleText(for rule: RuleType) -> String {
        switch rule {
        case .avoidColor(let color):
            return "Avoid \(colorName(color).uppercased())"
        case .avoidShape(let shape):
            return "Avoid \(String(describing: shape).uppercased())"
        }
    }

    static func colorName(_ color: Color) -> String {
        switch color {
        case .red: return "Red"
        case .green: return "Green"
        case .yellow: return "Yellow"
        default: return "Color"
        }
    }
}
