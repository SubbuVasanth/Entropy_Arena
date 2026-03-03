import SwiftUI
import Foundation 
import CoreGraphics 

struct FallingObject: Identifiable {
    let id: UUID = UUID() 
    let type: ObjectType
    let shape: ShapeType
    let color: Color
    var position: CGPoint
}

enum ObjectType {
    case shape, coin, bomb, shield, ruleBreaker, magnet
}
