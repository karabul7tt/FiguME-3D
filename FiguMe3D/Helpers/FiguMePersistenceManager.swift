import Foundation
import Combine

/// FiguMe 3D Apple Yerel Kalıcı Veri ve iCloud Senkronizasyon Yöneticisi (0 Sunucu Maliyeti)
final class FiguMePersistenceManager {
    static let shared = FiguMePersistenceManager()
    
    private let iCloudStore = NSUbiquitousKeyValueStore.default
    private let localStore = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()
    
    // Veri Anahtarları
    private let gameStateKey = "FiguMe_GameState_Payload"
    private let charactersKey = "FiguMe_Characters_Payload"
    private let lastSyncTimestampKey = "FiguMe_LastSync_Timestamp"
    
    private init() {
        setupCloudSyncListener()
    }
    
    // ==========================================
    // 1. iCloud Değişiklik Dinleyicisi
    // ==========================================
    private func setupCloudSyncListener() {
        NotificationCenter.default.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            .sink { [weak self] notification in
                guard let self = self else { return }
                self.handleExternalCloudChange(notification)
            }
            .store(in: &cancellables)
        
        // İlk açılışta iCloud ile eşitle
        iCloudStore.synchronize()
    }
    
    private func handleExternalCloudChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let changeReason = userInfo[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int else {
            return
        }
        
        // iCloud'dan yeni veri geldiğinde (başka cihazda veya yedekten dönüldüğünde)
        if changeReason == NSUbiquitousKeyValueStoreServerChange ||
           changeReason == NSUbiquitousKeyValueStoreInitialSyncChange {
            
            NotificationCenter.default.post(name: NSNotification.Name("FiguMeCloudDataDidUpdate"), object: nil)
        }
    }
    
    // ==========================================
    // 2. Oyun Durumu (GameState) Kaydetme / Yükleme
    // ==========================================
    func saveGameState(dict: [String: Any]) {
        if let data = try? JSONSerialization.data(withJSONObject: dict) {
            // 1. Yerel Cihaza Kaydet
            localStore.set(data, forKey: gameStateKey)
            
            // 2. Apple iCloud'a Kaydet (Kullanıcının tüm cihazlarına aktar)
            iCloudStore.set(data, forKey: gameStateKey)
            iCloudStore.set(Date().timeIntervalSince1970, forKey: lastSyncTimestampKey)
            iCloudStore.synchronize()
        }
    }
    
    func loadGameState() -> [String: Any]? {
        // Öncelik: En güncel veri (iCloud veya Yerel)
        if let cloudData = iCloudStore.data(forKey: gameStateKey),
           let cloudDict = try? JSONSerialization.jsonObject(with: cloudData) as? [String: Any] {
            return cloudDict
        }
        
        if let localData = localStore.data(forKey: gameStateKey),
           let localDict = try? JSONSerialization.jsonObject(with: localData) as? [String: Any] {
            return localDict
        }
        
        return nil
    }
    
    // ==========================================
    // 3. Özel 3D Karakterler Listesi Kaydetme / Yükleme
    // ==========================================
    func saveCharactersData(_ data: Data) {
        // 1. Yerel Cihaza Kaydet
        localStore.set(data, forKey: charactersKey)
        
        // 2. Apple iCloud'a Kaydet
        iCloudStore.set(data, forKey: charactersKey)
        iCloudStore.synchronize()
    }
    
    func loadCharactersData() -> Data? {
        if let cloudData = iCloudStore.data(forKey: charactersKey) {
            return cloudData
        }
        return localStore.data(forKey: charactersKey)
    }
    
    // ==========================================
    // 4. Manuel iCloud Senkronizasyon Tetikleyici
    // ==========================================
    func forceSyncWithCloud() {
        iCloudStore.synchronize()
    }
}
