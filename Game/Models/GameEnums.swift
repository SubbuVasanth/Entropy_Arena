import SwiftUI

enum ShapeType: CaseIterable {
    case circle
    case square
    case triangle
}

enum RuleType {
    case avoidColor(Color)
    case avoidShape(ShapeType)
}
