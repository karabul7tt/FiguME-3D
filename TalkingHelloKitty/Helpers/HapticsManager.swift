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
