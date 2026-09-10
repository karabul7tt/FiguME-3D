import UIKit
import Vision
import CoreImage

class AvatarFeatureExtractor {
    static let shared = AvatarFeatureExtractor()
    
    // Fotoğraftan Ten, Saç, Sakal, Bıyık, Cinsiyet, Birebir Kıyafet Rengi ve Kıyafet Türünü Yüksek Doğrulukla Çıkarır
    func extractTraits(from image: UIImage, completion: @escaping (Avatar3DTraits) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // 1. Fotoğrafı Yüksek Çözünürlüklü Standart (1024x1024) Bitmap'e Dönüştür
            guard let normalizedImage = self.renderToNormalizedBitmap(image: image, targetDimension: 1024),
                  let cgImage = normalizedImage.cgImage else {
                DispatchQueue.main.async { completion(Avatar3DTraits()) }
                return
            }
            
            var traits = Avatar3DTraits()
            let width = CGFloat(cgImage.width)
            let height = CGFloat(cgImage.height)
            
            // EXIF Yönünü Ayarla (Selfie, Yan veya Ters Çekimleri Düzelt)
            var orientation: CGImagePropertyOrientation = .up
            switch image.imageOrientation {
            case .up: orientation = .up
            case .down: orientation = .down
            case .left: orientation = .left
            case .right: orientation = .right
            case .upMirrored: orientation = .upMirrored
            case .downMirrored: orientation = .downMirrored
            case .leftMirrored: orientation = .leftMirrored
            case .rightMirrored: orientation = .rightMirrored
            @unknown default: orientation = .up
            }
            
            // 2. Vision İnsan Segmentasyonu, Yüz Landmark, Hayvan & Vücut Duruşu Tespiti
            let landmarksRequest = VNDetectFaceLandmarksRequest()
            landmarksRequest.revision = VNDetectFaceLandmarksRequestRevision3
            
            let segmentationRequest = VNGeneratePersonSegmentationRequest()
            segmentationRequest.qualityLevel = .accurate
            
            let animalRequest = VNRecognizeAnimalsRequest()
            let bodyPoseRequest = VNDetectHumanBodyPoseRequest()
            
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            try? handler.perform([landmarksRequest, segmentationRequest, animalRequest, bodyPoseRequest])
            
            // Fallback: Eğer yönlendirme kaynaklı tespit yapılamadıysa .up ile ikinci bir tarama dene
            if landmarksRequest.results?.first == nil && (animalRequest.results?.isEmpty ?? true) && orientation != .up {
                let fallbackHandler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
                try? fallbackHandler.perform([landmarksRequest, segmentationRequest, animalRequest, bodyPoseRequest])
            }
            
            // Kişi Maskesi (Arka Planı Ayırmak İçin)
            let maskPixelBuffer = segmentationRequest.results?.first?.pixelBuffer
            
            // =========================================================================
            // 🐾 KEDİ & EVCİL HAYVAN ALGILAMA (Animal Recognition)
            // =========================================================================
            var detectedCatObservation: VNRecognizedObjectObservation? = nil
            if let animalResults = animalRequest.results {
                for obs in animalResults {
                    for label in obs.labels {
                        let id = label.identifier.lowercased()
                        if (id == "cat" || id.contains("cat")) && label.confidence > 0.35 {
                            detectedCatObservation = obs
                            break
                        }
                    }
                    if detectedCatObservation != nil { break }
                }
            }
            
            let faceResult = landmarksRequest.results?.first
            let isCatDetected = (detectedCatObservation != nil) && (faceResult == nil || detectedCatObservation!.confidence >= (faceResult?.confidence ?? 0.0))
            
            if isCatDetected, let catObs = detectedCatObservation {
                let box = catObs.boundingBox
                let catRect = CGRect(
                    x: box.origin.x * width,
                    y: (1.0 - box.origin.y - box.height) * height,
                    width: box.width * width,
                    height: box.height * height
                )
                
                traits.isAnimal = true
                traits.animalType = "cat"
                traits.gender = "female"
                traits.outfitType = "collar"
                traits.hasBeard = false
                traits.hasMustache = false
                traits.hasGlasses = false
                traits.hasEyelashes = false
                
                // 1. Kedi Kürk Rengi (Baskın Renk)
                if let furColor = self.getDominantColorInRect(cgImage: cgImage, rect: catRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    traits.hairColorHex = furColor.toHex()
                    traits.skinColorHex = furColor.toHex()
                    traits.pantsColorHex = furColor.toHex()
                } else {
                    traits.hairColorHex = "#E67E22"
                    traits.skinColorHex = "#E67E22"
                }
                
                // 2. Kedi Göbek / Göğüs Beyazlığı (Açık tonlu yama)
                let bellyRect = CGRect(
                    x: catRect.midX - catRect.width * 0.25,
                    y: catRect.midY,
                    width: catRect.width * 0.50,
                    height: catRect.height * 0.40
                )
                if let bellyColor = self.getDominantColorInRect(cgImage: cgImage, rect: bellyRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    traits.secondaryColorHex = bellyColor.toHex()
                } else {
                    traits.secondaryColorHex = "#FFF5E6"
                }
                
                // 3. Kedi Göz Rengi Tespiti (Üst Yüz Bölgesi)
                let eyeRect = CGRect(
                    x: catRect.midX - catRect.width * 0.30,
                    y: catRect.minY + catRect.height * 0.15,
                    width: catRect.width * 0.60,
                    height: catRect.height * 0.25
                )
                if let eyeCol = self.getEyeColorInRect(cgImage: cgImage, rect: eyeRect) {
                    traits.eyeColorHex = eyeCol.toHex()
                } else {
                    traits.eyeColorHex = "#2ECC71" // Zümrüt Yeşili
                }
                
                // 4. Kedi Tasması (Canlı Kırmızı)
                traits.shirtColorHex = "#E74C3C"
                
                DispatchQueue.main.async {
                    completion(traits)
                }
                return
            }
            
            // =========================================================================
            // 👤 İNSAN 3D FİGÜR ÖZELLİK ÇIKARIMI (Landmark & Segmentasyon)
            // =========================================================================
            if let face = faceResult {
                let box = face.boundingBox
                let faceRect = CGRect(
                    x: box.origin.x * width,
                    y: (1.0 - box.origin.y - box.height) * height,
                    width: box.width * width,
                    height: box.height * height
                )
                
                let landmarks = face.landmarks
                
                // =========================================================================
                // A) GERÇEK YÜZ LANDMARK NOKTALARI İLE TEN RENGİ TESPİTİ
                // =========================================================================
                var skinSamplePoints: [CGPoint] = []
                
                // 1. Yanaklar (Nose ve Contour arasındaki gölgesiz alan)
                if let nose = landmarks?.nose, let contour = landmarks?.faceContour {
                    let nosePoints = self.pointsInImage(nose.normalizedPoints, rect: faceRect)
                    let contourPoints = self.pointsInImage(contour.normalizedPoints, rect: faceRect)
                    
                    if let noseMid = nosePoints.dropFirst(nosePoints.count / 3).first,
                       let leftCheekBound = contourPoints.first,
                       let rightCheekBound = contourPoints.last {
                        let leftCheekPoint = CGPoint(x: (noseMid.x + leftCheekBound.x) * 0.5, y: noseMid.y)
                        let rightCheekPoint = CGPoint(x: (noseMid.x + rightCheekBound.x) * 0.5, y: noseMid.y)
                        skinSamplePoints.append(contentsOf: [leftCheekPoint, rightCheekPoint])
                    }
                }
                
                // 2. Alın Ortası (Kaşların üstü)
                if let leftBrow = landmarks?.leftEyebrow, let rightBrow = landmarks?.rightEyebrow {
                    let leftBrowPoints = self.pointsInImage(leftBrow.normalizedPoints, rect: faceRect)
                    let rightBrowPoints = self.pointsInImage(rightBrow.normalizedPoints, rect: faceRect)
                    if let lMid = leftBrowPoints.dropFirst(leftBrowPoints.count / 2).first,
                       let rMid = rightBrowPoints.dropFirst(rightBrowPoints.count / 2).first {
                        let foreheadCenter = CGPoint(x: (lMid.x + rMid.x) * 0.5, y: min(lMid.y, rMid.y) - faceRect.height * 0.08)
                        skinSamplePoints.append(foreheadCenter)
                    }
                }
                
                // Yedek kontrol (Landmark noktaları yetersizse klasik güvenli alanlar)
                if skinSamplePoints.isEmpty {
                    skinSamplePoints = [
                        CGPoint(x: faceRect.midX, y: faceRect.minY + faceRect.height * 0.35),
                        CGPoint(x: faceRect.midX - faceRect.width * 0.2, y: faceRect.midY),
                        CGPoint(x: faceRect.midX + faceRect.width * 0.2, y: faceRect.midY)
                    ]
                }
                
                if let skinColor = self.getRobustColorAtPoints(cgImage: cgImage, points: skinSamplePoints) {
                    traits.skinColorHex = skinColor.toHex()
                }
                
                // =========================================================================
                // B) SAÇ RENGİ VE SAÇ ŞEKLİ TESPİTİ (Dominant Renk & Segmentasyon Destekli)
                // =========================================================================
                let hairPatch = CGRect(
                    x: max(5, faceRect.midX - faceRect.width * 0.40),
                    y: max(5, faceRect.minY - faceRect.height * 0.32),
                    width: min(width - 10, faceRect.width * 0.80),
                    height: faceRect.height * 0.28
                )
                
                if let hairColor = self.getDominantColorInRect(cgImage: cgImage, rect: hairPatch, mask: maskPixelBuffer, filterSkinHex: traits.skinColorHex) {
                    traits.hairColorHex = hairColor.toHex()
                }
                
                // Saç Şekli Tespiti (Kel / Uzun / Dalgalı / Kısa / At Kuyruğu)
                traits.hairStyle = self.detectHairStyle(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    hairColorHex: traits.hairColorHex,
                    skinHex: traits.skinColorHex,
                    mask: maskPixelBuffer,
                    landmarks: landmarks
                )
                
                // =========================================================================
                // C) BIYIK VE SAKAL TESPİTİ (Landmark Dudak/Burun Tabanlı)
                // =========================================================================
                // 1. Bıyık Alanı: Burun tabanı ile üst dudak arası
                var mustacheRect = CGRect(
                    x: faceRect.midX - faceRect.width * 0.20,
                    y: faceRect.minY + faceRect.height * 0.68,
                    width: faceRect.width * 0.40,
                    height: faceRect.height * 0.08
                )
                
                if let nose = landmarks?.nose, let lips = landmarks?.outerLips {
                    let nosePts = self.pointsInImage(nose.normalizedPoints, rect: faceRect)
                    let lipsPts = self.pointsInImage(lips.normalizedPoints, rect: faceRect)
                    if let noseBottom = nosePts.max(by: { $0.y < $1.y }),
                       let lipTop = lipsPts.min(by: { $0.y < $1.y }),
                       lipTop.y > noseBottom.y {
                        let mHeight = max(8, (lipTop.y - noseBottom.y) * 0.9)
                        mustacheRect = CGRect(
                            x: faceRect.midX - faceRect.width * 0.22,
                            y: noseBottom.y + 2,
                            width: faceRect.width * 0.44,
                            height: mHeight
                        )
                    }
                }
                
                if let mustacheColor = self.getDominantColorInRect(cgImage: cgImage, rect: mustacheRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    if self.isSignificantFacialHair(color: mustacheColor, skinHex: traits.skinColorHex) {
                        traits.hasMustache = true
                        traits.beardColorHex = mustacheColor.toHex()
                    }
                }
                
                // 2. Çene Sakalı (Alt dudak altı ile çene ucu)
                var chinRect = CGRect(
                    x: faceRect.midX - faceRect.width * 0.30,
                    y: faceRect.maxY - faceRect.height * 0.10,
                    width: faceRect.width * 0.60,
                    height: faceRect.height * 0.18
                )
                
                if let lips = landmarks?.outerLips, let contour = landmarks?.faceContour {
                    let lipsPts = self.pointsInImage(lips.normalizedPoints, rect: faceRect)
                    let contourPts = self.pointsInImage(contour.normalizedPoints, rect: faceRect)
                    if let lipBottom = lipsPts.max(by: { $0.y < $1.y }),
                       let chinBottom = contourPts.max(by: { $0.y < $1.y }),
                       chinBottom.y > lipBottom.y {
                        chinRect = CGRect(
                            x: faceRect.midX - faceRect.width * 0.28,
                            y: lipBottom.y + (chinBottom.y - lipBottom.y) * 0.2,
                            width: faceRect.width * 0.56,
                            height: (chinBottom.y - lipBottom.y) * 0.9
                        )
                    }
                }
                
                if let chinColor = self.getDominantColorInRect(cgImage: cgImage, rect: chinRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    if self.isSignificantFacialHair(color: chinColor, skinHex: traits.skinColorHex) {
                        traits.hasBeard = true
                        traits.beardColorHex = chinColor.toHex()
                    }
                }
                
                // =========================================================================
                // D) GELİŞMİŞ GÖZLÜK TESPİTİ (Burun Köprüsü & Göz Kenarları Kontrastı)
                // =========================================================================
                traits.hasGlasses = self.detectGlasses(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    landmarks: landmarks,
                    skinHex: traits.skinColorHex
                )
                
                // =========================================================================
                // E) YÜZ ORANLARI VE METRİKLER İLE DOĞRU CİNSİYET TESPİTİ
                // =========================================================================
                let isFemaleByMetrics = self.detectGenderByMetrics(
                    landmarks: landmarks,
                    faceRect: faceRect,
                    hairStyle: traits.hairStyle,
                    hasBeard: traits.hasBeard,
                    hasMustache: traits.hasMustache
                )
                
                if isFemaleByMetrics {
                    traits.gender = "female"
                    traits.hasEyelashes = true
                } else {
                    traits.gender = "male"
                    traits.hasEyelashes = false
                }
                
                // =========================================================================
                // F) İNSAN İRİS / GÖZ RENGİ TESPİTİ (Yeşil, Mavi, Ela, Kahverengi)
                // =========================================================================
                if let leftEye = landmarks?.leftEye, let rightEye = landmarks?.rightEye {
                    let leftEyePts = self.pointsInImage(leftEye.normalizedPoints, rect: faceRect)
                    let rightEyePts = self.pointsInImage(rightEye.normalizedPoints, rect: faceRect)
                    if let detectedEyeColor = self.extractHumanEyeColor(cgImage: cgImage, leftEyePts: leftEyePts, rightEyePts: rightEyePts) {
                        traits.eyeColorHex = detectedEyeColor.toHex()
                    }
                }
                
                // =========================================================================
                // G) ŞAPKA / BERE / KEP TESPİTİ
                // =========================================================================
                let (hasHat, hatColor) = self.detectHatAndColor(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    skinHex: traits.skinColorHex,
                    hairHex: traits.hairColorHex,
                    mask: maskPixelBuffer
                )
                if hasHat {
                    traits.hasHat = true
                    if let hc = hatColor {
                        traits.hatColorHex = hc.toHex()
                    }
                }
                
                // =========================================================================
                // H) BİREBİR KIYAFET RENGİ, TÜRÜ VE PANTOLON TESPİTİ (Vücut İskeleti & Kümeler)
                // =========================================================================
                var hasBodyPoseChest = false
                
                if let bodyObs = bodyPoseRequest.results?.first {
                    let leftShoulder = try? bodyObs.recognizedPoint(.leftShoulder)
                    let rightShoulder = try? bodyObs.recognizedPoint(.rightShoulder)
                    let leftHip = try? bodyObs.recognizedPoint(.leftHip)
                    let rightHip = try? bodyObs.recognizedPoint(.rightHip)
                    let leftKnee = try? bodyObs.recognizedPoint(.leftKnee)
                    let rightKnee = try? bodyObs.recognizedPoint(.rightKnee)
                    
                    // 1. Omuz-Kalça ile Gövde / Üst Kıyafet Taraması
                    if let ls = leftShoulder, let rs = rightShoulder, ls.confidence > 0.25, rs.confidence > 0.25 {
                        let minX = min(ls.location.x, rs.location.x) * width
                        let maxX = max(ls.location.x, rs.location.x) * width
                        let topY = (1.0 - max(ls.location.y, rs.location.y)) * height
                        
                        var bottomY = min(height - 10, topY + faceRect.height * 1.6)
                        if let lh = leftHip, let rh = rightHip, lh.confidence > 0.25, rh.confidence > 0.25 {
                            bottomY = (1.0 - min(lh.location.y, rh.location.y)) * height
                        }
                        
                        let torsoRect = CGRect(x: max(5, minX - 15), y: topY, width: min(width - 10, (maxX - minX) + 30), height: max(30, bottomY - topY))
                        if let accurateShirt = self.getDominantColorInRect(cgImage: cgImage, rect: torsoRect, mask: maskPixelBuffer, filterSkinHex: traits.skinColorHex) {
                            traits.shirtColorHex = accurateShirt.toHex()
                            hasBodyPoseChest = true
                        }
                    }
                    
                    // 2. Kalça-Diz ile Birebir Pantolon / Kot / Şort Rengi Tespiti
                    if let lh = leftHip, let rh = rightHip, lh.confidence > 0.20, rh.confidence > 0.20 {
                        let minX = min(lh.location.x, rh.location.x) * width
                        let maxX = max(lh.location.x, rh.location.x) * width
                        let hipY = (1.0 - min(lh.location.y, rh.location.y)) * height
                        
                        var legBottomY = min(height - 5, hipY + faceRect.height * 1.5)
                        if let lk = leftKnee, let rk = rightKnee, lk.confidence > 0.20, rk.confidence > 0.20 {
                            legBottomY = (1.0 - min(lk.location.y, rk.location.y)) * height
                        }
                        
                        let pantsRect = CGRect(
                            x: max(5, minX - 15),
                            y: hipY,
                            width: min(width - 10, (maxX - minX) + 30),
                            height: max(25, legBottomY - hipY)
                        )
                        if let detectedPants = self.getDominantColorInRect(cgImage: cgImage, rect: pantsRect, mask: maskPixelBuffer, filterSkinHex: traits.skinColorHex) {
                            traits.pantsColorHex = detectedPants.toHex()
                        }
                    }
                }
                
                // Vücut iskeleti yetersizse klasik göğüs penceresinden renk al
                if !hasBodyPoseChest {
                    let chestY = min(height - 50, faceRect.maxY + faceRect.height * 0.15)
                    let chestRect = CGRect(
                        x: max(10, faceRect.midX - faceRect.width * 0.75),
                        y: chestY,
                        width: min(width - 20, faceRect.width * 1.5),
                        height: min(150, height - chestY - 10)
                    )
                    
                    if let shirtColor = self.getDominantColorInRect(cgImage: cgImage, rect: chestRect, mask: maskPixelBuffer, filterSkinHex: traits.skinColorHex) {
                        traits.shirtColorHex = shirtColor.toHex()
                    }
                }
                
                // İkincil Kıyafet / Yaka Rengi Analizi
                let collarRect = CGRect(
                    x: faceRect.midX - faceRect.width * 0.35,
                    y: faceRect.maxY + 5,
                    width: faceRect.width * 0.70,
                    height: min(40, faceRect.height * 0.20)
                )
                if let collarColor = self.getDominantColorInRect(cgImage: cgImage, rect: collarRect, mask: maskPixelBuffer, filterSkinHex: traits.skinColorHex) {
                    traits.secondaryColorHex = collarColor.toHex()
                }
                
                // Kıyafet Türü Analizi (Tişört, Gömlek, Hoodie, Takım Elbise, Ceket)
                traits.outfitType = self.detectOutfitStyle(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    skinHex: traits.skinColorHex,
                    shirtHex: traits.shirtColorHex,
                    mask: maskPixelBuffer
                )
                
            } else {
                // Yüz bulunamadıysa (Gövde ortasından al)
                let centerChest = CGRect(x: width * 0.25, y: height * 0.45, width: width * 0.5, height: height * 0.3)
                if let dominantColor = self.getDominantColorInRect(cgImage: cgImage, rect: centerChest, mask: maskPixelBuffer, filterSkinHex: nil) {
                    traits.skinColorHex = dominantColor.toHex()
                    traits.shirtColorHex = dominantColor.toHex()
                }
                traits.outfitType = "tshirt"
                traits.hairStyle = "short"
            }
            
            DispatchQueue.main.async {
                completion(traits)
            }
        }
    }
    
    // =========================================================================
    // YÜZ METRİKLERİ İLE CİNSİYET TESPİTİ (Göz, Çene, Kaş ve Saç Analizi)
    // =========================================================================
    private func detectGenderByMetrics(
        landmarks: VNFaceLandmarks2D?,
        faceRect: CGRect,
        hairStyle: String,
        hasBeard: Bool,
        hasMustache: Bool
    ) -> Bool {
        // 1. Kesin Erkeklik Göstergesi: Belirgin Sakal / Bıyık
        if hasBeard || hasMustache {
            return false // male
        }
        
        // 2. Kesin Kadınlık Göstergesi: Omuzlara dökülen uzun saç
        if hairStyle == "long" || hairStyle == "ponytail" {
            return true // female
        }
        
        guard let landmarks = landmarks,
              let contour = landmarks.faceContour,
              let leftEye = landmarks.leftEye,
              let rightEye = landmarks.rightEye,
              let leftBrow = landmarks.leftEyebrow,
              let rightBrow = landmarks.rightEyebrow else {
            // Varsayılan
            return false
        }
        
        var femaleScore = 0
        
        // Metrik 1: Çene / Elmacık Kemiği Oranı (Jaw-to-Cheekbone Width)
        // Kadın yüzleri daha sivri V-şekilli veya oval çeneye sahiptir (çene dar, elmacıklar geniştir).
        let contourPts = pointsInImage(contour.normalizedPoints, rect: faceRect)
        if contourPts.count >= 10 {
            let leftCheek = contourPts[contourPts.count / 4]
            let rightCheek = contourPts[contourPts.count * 3 / 4]
            let cheekWidth = abs(rightCheek.x - leftCheek.x)
            
            let jawLeft = contourPts[contourPts.count / 8]
            let jawRight = contourPts[contourPts.count * 7 / 8]
            let jawWidth = abs(jawRight.x - jawLeft.x)
            
            if cheekWidth > 0 {
                let ratio = jawWidth / cheekWidth
                if ratio < 0.80 {
                    femaleScore += 2 // Belirgin kadınsı oval/V çene yapısı
                } else if ratio > 0.88 {
                    femaleScore -= 2 // Belirgin köşeli/kare erkeksi çene
                }
            }
        }
        
        // Metrik 2: Kaş-Göz Mesafesi & Kaş Kavisi
        // Kadın kaşları göz çukurundan daha yüksekte yer alır ve daha belirgin bir kavise sahiptir.
        let leftEyePts = pointsInImage(leftEye.normalizedPoints, rect: faceRect)
        let rightEyePts = pointsInImage(rightEye.normalizedPoints, rect: faceRect)
        let leftBrowPts = pointsInImage(leftBrow.normalizedPoints, rect: faceRect)
        let rightBrowPts = pointsInImage(rightBrow.normalizedPoints, rect: faceRect)
        
        if let eyeL = leftEyePts.first, let browL = leftBrowPts.first,
           let eyeR = rightEyePts.first, let browR = rightBrowPts.first {
            let browEyeDist = (abs(eyeL.y - browL.y) + abs(eyeR.y - browR.y)) * 0.5
            let relativeDist = browEyeDist / faceRect.height
            if relativeDist > 0.08 {
                femaleScore += 2 // Yüksek kavisli kadın kaşları
            } else if relativeDist < 0.055 {
                femaleScore -= 1 // Alçak, göze yakın erkeksi kaşlar
            }
        }
        
        // Metrik 3: Dudak Dolgunluğu
        if let lips = landmarks.outerLips {
            let lipPts = pointsInImage(lips.normalizedPoints, rect: faceRect)
            if let topLip = lipPts.min(by: { $0.y < $1.y }),
               let btmLip = lipPts.max(by: { $0.y < $1.y }) {
                let lipHeight = btmLip.y - topLip.y
                let lipRatio = lipHeight / faceRect.height
                if lipRatio > 0.12 {
                    femaleScore += 1 // Dolgun kadınsı dudaklar
                }
            }
        }
        
        return femaleScore >= 1
    }
    
    // =========================================================================
    // GELİŞMİŞ GÖZLÜK TESPİTİ (Burun Köprüsü Çerçeve Kontrastı)
    // =========================================================================
    private func detectGlasses(
        cgImage: CGImage,
        faceRect: CGRect,
        landmarks: VNFaceLandmarks2D?,
        skinHex: String
    ) -> Bool {
        guard let landmarks = landmarks,
              let leftEye = landmarks.leftEye,
              let rightEye = landmarks.rightEye else {
            return false
        }
        
        let leftEyePts = pointsInImage(leftEye.normalizedPoints, rect: faceRect)
        let rightEyePts = pointsInImage(rightEye.normalizedPoints, rect: faceRect)
        
        // Gözlerin iç kenarlarını bul (Burun köprüsüne en yakın noktalar)
        guard let leftInner = leftEyePts.max(by: { $0.x < $1.x }),
              let rightInner = rightEyePts.min(by: { $0.x < $1.x }),
              rightInner.x > leftInner.x else {
            return false
        }
        
        // Burun köprüsü hattında (gözlük köprüsünün geçtiği yer) 5-7 nokta örnekle
        let bridgeWidth = rightInner.x - leftInner.x
        let bridgeY = (leftInner.y + rightInner.y) * 0.5
        
        var darkBridgeCount = 0
        let sampleCount = 6
        
        for i in 1..<sampleCount {
            let px = leftInner.x + bridgeWidth * (CGFloat(i) / CGFloat(sampleCount))
            let py = bridgeY
            if let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) {
                if isDarkerThanSkin(color: col, skinHex: skinHex, delta: 0.12) {
                    darkBridgeCount += 1
                }
            }
        }
        
        // Gözlük çerçevesi varsa burun köprüsünün üstünde cilde göre koyu veya parlak çerçeve köprüsü olur
        return darkBridgeCount >= 3
    }
    
    // =========================================================================
    // SAÇ STİLİ ANALİZİ (Kel / Kısa / Dalgalı / Uzun / At Kuyruğu)
    // =========================================================================
    private func detectHairStyle(
        cgImage: CGImage,
        faceRect: CGRect,
        hairColorHex: String,
        skinHex: String,
        mask: CVPixelBuffer?,
        landmarks: VNFaceLandmarks2D?
    ) -> String {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        // 1. Alın Üstü Yoğunluğu (Kel / Saçsız kontrolü)
        let topHeadPoint = CGPoint(x: faceRect.midX, y: max(5, faceRect.minY - faceRect.height * 0.20))
        if let topColor = getPixelColor(in: cgImage, at: topHeadPoint) {
            if !isDarkerThanSkin(color: topColor, skinHex: skinHex, delta: 0.05) {
                // Alın üstünde saç pigmenti yok veya ten rengi ile aynı
                return "bald"
            }
        }
        
        // 2. Omuzlara İnen Yan Saçlar (Uzun Saç kontrolü)
        let leftShoulder = CGPoint(x: max(10, faceRect.minX - faceRect.width * 0.35), y: min(height - 10, faceRect.maxY + faceRect.height * 0.30))
        let rightShoulder = CGPoint(x: min(width - 10, faceRect.maxX + faceRect.width * 0.35), y: min(height - 10, faceRect.maxY + faceRect.height * 0.30))
        
        let hasLeftLongHair = isHairAtPoint(cgImage: cgImage, point: leftShoulder, skinHex: skinHex, hairHex: hairColorHex)
        let hasRightLongHair = isHairAtPoint(cgImage: cgImage, point: rightShoulder, skinHex: skinHex, hairHex: hairColorHex)
        
        if hasLeftLongHair && hasRightLongHair {
            return "long" // İki omuzda da belirgin saç dökülmesi
        }
        
        // 3. Ön Perçem Hacmi & Dalgalı Saç
        let fringeRect = CGRect(
            x: faceRect.midX - faceRect.width * 0.35,
            y: max(5, faceRect.minY - faceRect.height * 0.15),
            width: faceRect.width * 0.70,
            height: faceRect.height * 0.18
        )
        if let fringeColor = getDominantColorInRect(cgImage: cgImage, rect: fringeRect, mask: mask, filterSkinHex: skinHex) {
            if isDarkerThanSkin(color: fringeColor, skinHex: skinHex, delta: 0.08) {
                return "wavy" // Alnın önünde dolgun dalgalı saç hacmi var
            }
        }
        
        return "short"
    }
    
    // =========================================================================
    // KIYAFET TÜRÜ ANALİZİ (Hoodie / Gömlek / Takım Elbise / Tişört / Ceket)
    // =========================================================================
    private func detectOutfitStyle(cgImage: CGImage, faceRect: CGRect, skinHex: String, shirtHex: String, mask: CVPixelBuffer?) -> String {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let neckY = min(height - 20, faceRect.maxY + faceRect.height * 0.10)
        let chestCenterY = min(height - 20, faceRect.maxY + faceRect.height * 0.35)
        
        let collarLeft = CGPoint(x: max(10, faceRect.midX - faceRect.width * 0.4), y: neckY)
        let collarRight = CGPoint(x: min(width - 10, faceRect.midX + faceRect.width * 0.4), y: neckY)
        let chestCenter = CGPoint(x: faceRect.midX, y: chestCenterY)
        let chestLeft = CGPoint(x: max(10, faceRect.midX - faceRect.width * 0.5), y: chestCenterY)
        
        let colorCollarL = getPixelColor(in: cgImage, at: collarLeft)
        let colorChestCenter = getPixelColor(in: cgImage, at: chestCenter)
        let colorChestLeft = getPixelColor(in: cgImage, at: chestLeft)
        
        // 1. TAKIM ELBİSE KONTROLÜ (Ceket yakaları koyu, iç gömlek açık/zıt V-yaka)
        if let cLeft = colorChestLeft, let cCenter = colorChestCenter {
            let diff = colorDifference(cLeft, cCenter)
            if diff > 0.45 {
                return "suit"
            }
        }
        
        // 2. HOODIE KONTROLÜ (Omuz ve boyun arkasında dökümlü kapüşon kütlesi)
        let hoodPointL = CGPoint(x: max(5, faceRect.minX - 25), y: faceRect.midY)
        let hoodPointR = CGPoint(x: min(width - 5, faceRect.maxX + 25), y: faceRect.midY)
        if let hl = getPixelColor(in: cgImage, at: hoodPointL), let hr = getPixelColor(in: cgImage, at: hoodPointR) {
            let isSkinL = isSkin(color: hl, skinHex: skinHex)
            let isSkinR = isSkin(color: hr, skinHex: skinHex)
            if !isSkinL && !isSkinR {
                return "hoodie"
            }
        }
        
        // 3. GÖMLEK KONTROLÜ (Yaka kulaklarında sivri kıvrım ve orta şerit)
        if let cCollarL = colorCollarL, let _ = getPixelColor(in: cgImage, at: collarRight) {
            if !isSkin(color: cCollarL, skinHex: skinHex) {
                return "shirt"
            }
        }
        
        return "tshirt"
    }
    
    // =========================================================================
    // DOMINANT RENK KÜMELEME (K-MEANS BENZERİ RENK FREKANSI)
    // =========================================================================
    /// Gölge, parlama ve arka planı eleyerek gerçek baskın kumaş / saç rengini bulur.
    private func getDominantColorInRect(
        cgImage: CGImage,
        rect: CGRect,
        mask: CVPixelBuffer?,
        filterSkinHex: String?
    ) -> UIColor? {
        let width = cgImage.width
        let height = cgImage.height
        
        let startX = max(0, min(width - 1, Int(rect.minX)))
        let startY = max(0, min(height - 1, Int(rect.minY)))
        let endX = max(startX + 1, min(width, Int(rect.maxX)))
        let endY = max(startY + 1, min(height, Int(rect.maxY)))
        
        guard let dataProvider = cgImage.dataProvider,
              let data = dataProvider.data,
              let ptr = CFDataGetBytePtr(data) else { return nil }
        
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow
        let dataLength = CFDataGetLength(data)
        
        // Renk kova haritası (Quantized Color Buckets)
        var bucketCounts: [Int: (r: CGFloat, g: CGFloat, b: CGFloat, count: Int)] = [:]
        
        let stepX = max(1, (endX - startX) / 16)
        let stepY = max(1, (endY - startY) / 16)
        
        var filterSkinColor: UIColor? = nil
        if let hex = filterSkinHex {
            filterSkinColor = UIColor.fromHex(hex)
        }
        
        for y in stride(from: startY, to: endY, by: stepY) {
            for x in stride(from: startX, to: endX, by: stepX) {
                // Segmentasyon maskesi varsa kontrol et: Kişi dışındaki arka plan piksellerini ele
                if let mask = mask, !isPersonMaskPixel(mask: mask, x: x, y: y, imageWidth: width, imageHeight: height) {
                    continue
                }
                
                let offset = y * bytesPerRow + x * bytesPerPixel
                if offset + 2 < dataLength {
                    let r = CGFloat(ptr[offset]) / 255.0
                    let g = CGFloat(ptr[offset + 1]) / 255.0
                    let b = CGFloat(ptr[offset + 2]) / 255.0
                    
                    // Çok aşırı parlak patlamaları (> 0.98) veya zifiri karanlık gölgeleri (< 0.04) ele
                    let luminance = 0.299 * r + 0.587 * g + 0.114 * b
                    if luminance < 0.04 || luminance > 0.98 {
                        continue
                    }
                    
                    let col = UIColor(red: r, green: g, blue: b, alpha: 1.0)
                    
                    // Ten rengi filtresi varsa ten piksellerini tişört/saçtan ayır
                    if let skin = filterSkinColor, isSkinColorMatch(col, skin, tolerance: 0.22) {
                        continue
                    }
                    
                    // Rengi 16 seviyeli kovalara kuantize et (4-bit per channel)
                    let qr = Int(r * 15.0)
                    let qg = Int(g * 15.0)
                    let qb = Int(b * 15.0)
                    let key = (qr << 8) | (qg << 4) | qb
                    
                    if let existing = bucketCounts[key] {
                        bucketCounts[key] = (existing.r + r, existing.g + g, existing.b + b, existing.count + 1)
                    } else {
                        bucketCounts[key] = (r, g, b, 1)
                    }
                }
            }
        }
        
        // En çok tekrarlanan dominant renk kovasını bul
        guard let topBucket = bucketCounts.values.max(by: { $0.count < $1.count }), topBucket.count > 0 else {
            return nil
        }
        
        let count = CGFloat(topBucket.count)
        return UIColor(
            red: topBucket.r / count,
            green: topBucket.g / count,
            blue: topBucket.b / count,
            alpha: 1.0
        )
    }
    
    // =========================================================================
    // YARDIMCI VE MATEMATİKSEL İŞLEMLER
    // =========================================================================
    private func renderToNormalizedBitmap(image: UIImage, targetDimension: CGFloat) -> UIImage? {
        let maxSide = max(image.size.width, image.size.height)
        let scale = min(1.0, targetDimension / max(1.0, maxSide))
        let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
    
    /// Vision'ın normalized noktalarını [0, 1] bitmap piksel koordinatlarına dönüştürür.
    private func pointsInImage(_ normalizedPoints: [CGPoint], rect: CGRect) -> [CGPoint] {
        return normalizedPoints.map { pt in
            CGPoint(
                x: rect.origin.x + pt.x * rect.width,
                y: rect.origin.y + (1.0 - pt.y) * rect.height
            )
        }
    }
    
    private func getRobustColorAtPoints(cgImage: CGImage, points: [CGPoint]) -> UIColor? {
        var validColors: [UIColor] = []
        for pt in points {
            if let c = getPixelColor(in: cgImage, at: pt) {
                validColors.append(c)
            }
        }
        guard !validColors.isEmpty else { return nil }
        
        // Medyan / ortalama renk hesabı
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        for c in validColors {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: nil)
            totalR += r; totalG += g; totalB += b
        }
        let count = CGFloat(validColors.count)
        return UIColor(red: totalR / count, green: totalG / count, blue: totalB / count, alpha: 1.0)
    }
    
    private func getPixelColor(in image: CGImage, at point: CGPoint) -> UIColor? {
        let x = Int(max(0, min(CGFloat(image.width - 1), point.x)))
        let y = Int(max(0, min(CGFloat(image.height - 1), point.y)))
        
        guard let dataProvider = image.dataProvider,
              let data = dataProvider.data,
              let ptr = CFDataGetBytePtr(data) else { return nil }
        
        let bytesPerPixel = image.bitsPerPixel / 8
        let bytesPerRow = image.bytesPerRow
        let offset = y * bytesPerRow + x * bytesPerPixel
        
        if offset + 2 < CFDataGetLength(data) {
            let r = CGFloat(ptr[offset]) / 255.0
            let g = CGFloat(ptr[offset + 1]) / 255.0
            let b = CGFloat(ptr[offset + 2]) / 255.0
            return UIColor(red: r, green: g, blue: b, alpha: 1.0)
        }
        return nil
    }
    
    private func isPersonMaskPixel(mask: CVPixelBuffer, x: Int, y: Int, imageWidth: Int, imageHeight: Int) -> Bool {
        CVPixelBufferLockBaseAddress(mask, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        
        let maskWidth = CVPixelBufferGetWidth(mask)
        let maskHeight = CVPixelBufferGetHeight(mask)
        guard maskWidth > 0 && maskHeight > 0 else { return true }
        
        let mx = min(maskWidth - 1, max(0, x * maskWidth / imageWidth))
        let my = min(maskHeight - 1, max(0, y * maskHeight / imageHeight))
        
        guard let base = CVPixelBufferGetBaseAddress(mask) else { return true }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(mask)
        let ptr = base.assumingMemoryBound(to: UInt8.self)
        let val = ptr[my * bytesPerRow + mx]
        
        // Değer 128'in üzerindeyse kişi piksellerine aittir
        return val > 128
    }
    
    private func isHairAtPoint(cgImage: CGImage, point: CGPoint, skinHex: String, hairHex: String) -> Bool {
        guard let col = getPixelColor(in: cgImage, at: point) else { return false }
        let hair = UIColor.fromHex(hairHex)
        if colorDifference(col, hair) < 0.35 {
            return true
        }
        return isDarkerThanSkin(color: col, skinHex: skinHex, delta: 0.12)
    }
    
    private func isSignificantFacialHair(color: UIColor, skinHex: String) -> Bool {
        return isDarkerThanSkin(color: color, skinHex: skinHex, delta: 0.09)
    }
    
    private func isDarkerThanSkin(color: UIColor, skinHex: String, delta: CGFloat) -> Bool {
        let skin = UIColor.fromHex(skinHex)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0
        color.getRed(&r1, green: &g1, blue: &b1, alpha: nil)
        skin.getRed(&r2, green: &g2, blue: &b2, alpha: nil)
        let lum1 = 0.299 * r1 + 0.587 * g1 + 0.114 * b1
        let lum2 = 0.299 * r2 + 0.587 * g2 + 0.114 * b2
        return (lum2 - lum1) > delta
    }
    
    private func isSkin(color: UIColor, skinHex: String) -> Bool {
        let skin = UIColor.fromHex(skinHex)
        return isSkinColorMatch(color, skin, tolerance: 0.35)
    }
    
    private func isSkinColorMatch(_ c1: UIColor, _ c2: UIColor, tolerance: CGFloat) -> Bool {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0
        c1.getRed(&r1, green: &g1, blue: &b1, alpha: nil)
        c2.getRed(&r2, green: &g2, blue: &b2, alpha: nil)
        let diff = abs(r1 - r2) + abs(g1 - g2) + abs(b1 - b2)
        return diff < tolerance
    }
    
    private func colorDifference(_ c1: UIColor, _ c2: UIColor) -> CGFloat {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0
        return abs(r1 - r2) + abs(g1 - g2) + abs(b1 - b2)
    }
    
    private func getEyeColorInRect(cgImage: CGImage, rect: CGRect) -> UIColor? {
        let width = cgImage.width
        let height = cgImage.height
        
        let startX = max(0, min(width - 1, Int(rect.minX)))
        let startY = max(0, min(height - 1, Int(rect.minY)))
        let endX = max(startX + 1, min(width, Int(rect.maxX)))
        let endY = max(startY + 1, min(height, Int(rect.maxY)))
        
        guard let dataProvider = cgImage.dataProvider,
              let data = dataProvider.data,
              let ptr = CFDataGetBytePtr(data) else { return nil }
        
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow
        let dataLength = CFDataGetLength(data)
        
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var eyePixelCount: CGFloat = 0
        
        let stepX = max(1, (endX - startX) / 12)
        let stepY = max(1, (endY - startY) / 12)
        
        for y in stride(from: startY, to: endY, by: stepY) {
            for x in stride(from: startX, to: endX, by: stepX) {
                let offset = y * bytesPerRow + x * bytesPerPixel
                if offset + 2 < dataLength {
                    let r = CGFloat(ptr[offset]) / 255.0
                    let g = CGFloat(ptr[offset + 1]) / 255.0
                    let b = CGFloat(ptr[offset + 2]) / 255.0
                    
                    let maxVal = max(r, max(g, b))
                    let minVal = min(r, min(g, b))
                    let sat = maxVal > 0 ? (maxVal - minVal) / maxVal : 0
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    
                    // Göz pikselleri genellikle kürkün ortasında canlı renkli (yeşil, mavi, altın) noktalardır
                    if sat > 0.22 && lum > 0.20 && lum < 0.88 {
                        totalR += r; totalG += g; totalB += b
                        eyePixelCount += 1
                    }
                }
            }
        }
        
        if eyePixelCount >= 2 {
            return UIColor(red: totalR / eyePixelCount, green: totalG / eyePixelCount, blue: totalB / eyePixelCount, alpha: 1.0)
        }
        return nil
    }
    
    // =========================================================================
    // İNSAN İRİS / GÖZ RENGİ TESPİTİ (Yeşil, Mavi, Ela, Kahverengi, Koyu)
    // =========================================================================
    private func extractHumanEyeColor(cgImage: CGImage, leftEyePts: [CGPoint], rightEyePts: [CGPoint]) -> UIColor? {
        var eyeColors: [UIColor] = []
        
        for pts in [leftEyePts, rightEyePts] {
            guard !pts.isEmpty else { continue }
            let minX = pts.map { $0.x }.min() ?? 0
            let maxX = pts.map { $0.x }.max() ?? 0
            let minY = pts.map { $0.y }.min() ?? 0
            let maxY = pts.map { $0.y }.max() ?? 0
            
            let eyeWidth = maxX - minX
            let eyeHeight = maxY - minY
            guard eyeWidth > 4 && eyeHeight > 2 else { continue }
            
            let centerRect = CGRect(
                x: minX + eyeWidth * 0.25,
                y: minY + eyeHeight * 0.15,
                width: eyeWidth * 0.50,
                height: eyeHeight * 0.70
            )
            
            if let col = getIrisColorInRect(cgImage: cgImage, rect: centerRect) {
                eyeColors.append(col)
            }
        }
        
        guard !eyeColors.isEmpty else { return nil }
        
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0
        for c in eyeColors {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: nil)
            tr += r; tg += g; tb += b
        }
        let count = CGFloat(eyeColors.count)
        let avgColor = UIColor(red: tr / count, green: tg / count, blue: tb / count, alpha: 1.0)
        
        return snapToNaturalEyeColor(avgColor)
    }
    
    private func getIrisColorInRect(cgImage: CGImage, rect: CGRect) -> UIColor? {
        let width = cgImage.width
        let height = cgImage.height
        
        let startX = max(0, min(width - 1, Int(rect.minX)))
        let startY = max(0, min(height - 1, Int(rect.minY)))
        let endX = max(startX + 1, min(width, Int(rect.maxX)))
        let endY = max(startY + 1, min(height, Int(rect.maxY)))
        
        guard let dataProvider = cgImage.dataProvider,
              let data = dataProvider.data,
              let ptr = CFDataGetBytePtr(data) else { return nil }
        
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow
        let dataLength = CFDataGetLength(data)
        
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var count: CGFloat = 0
        
        for y in startY..<endY {
            for x in startX..<endX {
                let offset = y * bytesPerRow + x * bytesPerPixel
                if offset + 2 < dataLength {
                    let r = CGFloat(ptr[offset]) / 255.0
                    let g = CGFloat(ptr[offset + 1]) / 255.0
                    let b = CGFloat(ptr[offset + 2]) / 255.0
                    
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    let maxV = max(r, max(g, b))
                    let minV = min(r, min(g, b))
                    let sat = maxV > 0 ? (maxV - minV) / maxV : 0
                    
                    if lum > 0.08 && lum < 0.85 && (sat > 0.12 || (lum > 0.12 && lum < 0.45)) {
                        totalR += r; totalG += g; totalB += b
                        count += 1
                    }
                }
            }
        }
        
        if count >= 3 {
            return UIColor(red: totalR / count, green: totalG / count, blue: totalB / count, alpha: 1.0)
        }
        return nil
    }
    
    private func snapToNaturalEyeColor(_ raw: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        raw.getRed(&r, green: &g, blue: &b, alpha: nil)
        
        // Mavi Göz
        if b > r * 1.15 && b > g * 1.05 && b > 0.35 {
            return UIColor(red: 0.18, green: 0.48, blue: 0.78, alpha: 1.0)
        }
        // Yeşil Göz
        if g > r * 1.05 && g > b * 1.12 && g > 0.30 {
            return UIColor(red: 0.18, green: 0.65, blue: 0.38, alpha: 1.0)
        }
        // Ela / Bal Rengi Göz
        if r > 0.45 && g > 0.35 && b < 0.28 {
            return UIColor(red: 0.72, green: 0.50, blue: 0.22, alpha: 1.0)
        }
        // Açık Kahverengi Göz
        if r > 0.32 && g > 0.22 && b < 0.20 {
            return UIColor(red: 0.45, green: 0.28, blue: 0.15, alpha: 1.0)
        }
        // Koyu Kahve / Siyah Göz
        return UIColor(red: 0.18, green: 0.14, blue: 0.12, alpha: 1.0)
    }
    
    // =========================================================================
    // ŞAPKA / BERE / KEP TESPİTİ
    // =========================================================================
    private func detectHatAndColor(
        cgImage: CGImage,
        faceRect: CGRect,
        skinHex: String,
        hairHex: String,
        mask: CVPixelBuffer?
    ) -> (Bool, UIColor?) {
        let width = CGFloat(cgImage.width)
        
        let hatRect = CGRect(
            x: max(5, faceRect.minX - faceRect.width * 0.10),
            y: max(5, faceRect.minY - faceRect.height * 0.38),
            width: min(width - 10, faceRect.width * 1.20),
            height: faceRect.height * 0.35
        )
        
        guard let hatColor = getDominantColorInRect(cgImage: cgImage, rect: hatRect, mask: mask, filterSkinHex: skinHex) else {
            return (false, nil)
        }
        
        let skin = UIColor.fromHex(skinHex)
        let hair = UIColor.fromHex(hairHex)
        
        let diffSkin = colorDifference(hatColor, skin)
        let diffHair = colorDifference(hatColor, hair)
        
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        hatColor.getRed(&r, green: &g, blue: &b, alpha: nil)
        let maxV = max(r, max(g, b))
        let minV = min(r, min(g, b))
        let sat = maxV > 0 ? (maxV - minV) / maxV : 0
        let lum = 0.299 * r + 0.587 * g + 0.114 * b
        
        let isDistinctFabric = (diffSkin > 0.40 && diffHair > 0.30) || (sat > 0.35 && diffSkin > 0.35) || (lum > 0.85 && diffHair > 0.35)
        
        if isDistinctFabric {
            return (true, hatColor)
        }
        return (false, nil)
    }
}

