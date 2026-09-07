import SwiftUI
import UIKit

class HapticsManager {
    static let shared = HapticsManager()
    
    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()
    
    private init() {
        impactLight.prepare()
        impactMedium.prepare()
    }
    
    func light() {
        impactLight.impactOccurred()
    }
    
    func medium() {
        impactMedium.impactOccurred()
    }
    
    func heavy() {
        impactHeavy.impactOccurred()
    }
    
    func select() {
        selection.selectionChanged()
    }
    
    func success() {
        notification.notificationOccurred(.success)
    }
    
    func purr() {
        // Mırıldanma titreşimi
        impactLight.impactOccurred(intensity: 0.6)
    }
}

extension UIColor {
    static func fromHex(_ hexString: String) -> UIColor {
        var cString = hexString.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cString.hasPrefix("#") {
            cString.remove(at: cString.startIndex)
        }
        if cString.count == 3 {
            cString = cString.map { "\($0)\($0)" }.joined()
        }
        guard cString.count == 6 else {
            return UIColor.gray
        }
        var rgbValue: UInt64 = 0
        Scanner(string: cString).scanHexInt64(&rgbValue)
        return UIColor(
            red: CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(rgbValue & 0x0000FF) / 255.0,
            alpha: 1.0
        )
    }
    
    func toHex() -> String {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        let rgb: Int = (Int(max(0, min(1, r)) * 255) << 16) |
                       (Int(max(0, min(1, g)) * 255) << 8) |
                       (Int(max(0, min(1, b)) * 255))
        return String(format: "#%06X", rgb)
    }
}
