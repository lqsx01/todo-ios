import SwiftUI

/// 白底 + 黑字，和安卓版 v2.x 的配色对齐
enum Theme {
    static let bg = Color.white
    static let text = Color.black
    static let card = Color(red: 0.969, green: 0.976, blue: 0.992)   // #F7F9FD
    static let border = Color(red: 0.839, green: 0.867, blue: 0.918) // #D6DDEA
    static let accent = Color(red: 0.918, green: 0.945, blue: 1.0)   // #EAF1FF
    static let accentBorder = Color(red: 0.749, green: 0.827, blue: 0.969)
    static let addFill = Color(red: 0.737, green: 0.839, blue: 1.0)  // #BCD6FF
}
