import UIKit
import Vision
import CoreImage

class AvatarFeatureExtractor {
    static let shared = AvatarFeatureExtractor()
    
    // Fotoğraftan Ten, Saç, Sakal, Bıyık, Cinsiyet, Birebir Kıyafet Rengi ve Kıyafet Türünü Yüksek Doğrulukla Çıkarır
    func extractTraits(from image: UIImage, completion: @escaping (Avatar3DTraits) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // 1. Fotoğrafı Yüksek Çözünürlüklü Standart (1024x1024) Bitmap'e Dönüştür
            // UIKit'in draw(in:) metodu EXIF yönlendirmesini otomatik uygulayarak görseli fiziksel olarak DİK (.up) konuma getirir.
            guard let normalizedImage = self.renderToNormalizedBitmap(image: image, targetDimension: 1024),
                  let cgImage = normalizedImage.cgImage else {
                DispatchQueue.main.async { completion(Avatar3DTraits()) }
                return
            }
            
            var traits = Avatar3DTraits()
            let width = CGFloat(cgImage.width)
            let height = CGFloat(cgImage.height)
            
            // 2. Vision İnsan Segmentasyonu, Yüz Landmark, Hayvan & Vücut Duruşu Tespiti
            // ÖNEMLİ: normalizedImage piksel olarak ZATEN DİKTİR (.up). Bu nedenle Vision'a DAİMA .up verilmelidir!
            let landmarksRequest = VNDetectFaceLandmarksRequest()
            landmarksRequest.revision = VNDetectFaceLandmarksRequestRevision3
            
            let segmentationRequest = VNGeneratePersonSegmentationRequest()
            segmentationRequest.qualityLevel = .accurate
            
            let animalRequest = VNRecognizeAnimalsRequest()
            let bodyPoseRequest = VNDetectHumanBodyPoseRequest()
            
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
            try? handler.perform([landmarksRequest, segmentationRequest, animalRequest, bodyPoseRequest])
            
            // Kişi Maskesi (Arka Planı Ayırmak İçin)
            let maskPixelBuffer = segmentationRequest.results?.first?.pixelBuffer
            
            // =========================================================================
            // 🐾 KEDİ & KÖPEK EVCİL HAYVAN ALGILAMA (Animal Recognition)
            // =========================================================================
            var detectedAnimalObservation: VNRecognizedObjectObservation? = nil
            var detectedAnimalKind: String = "cat"
            
            if let animalResults = animalRequest.results {
                for obs in animalResults {
                    for label in obs.labels {
                        let id = label.identifier.lowercased()
                        if (id == "cat" || id.contains("cat")) && label.confidence > 0.35 {
                            detectedAnimalObservation = obs
                            detectedAnimalKind = "cat"
                            break
                        } else if (id == "dog" || id.contains("dog")) && label.confidence > 0.35 {
                            detectedAnimalObservation = obs
                            detectedAnimalKind = "dog"
                            break
                        }
                    }
                    if detectedAnimalObservation != nil { break }
                }
            }
            
            let faceResult = landmarksRequest.results?.first
            let isAnimalDetected = (detectedAnimalObservation != nil) && (faceResult == nil || detectedAnimalObservation!.confidence >= (faceResult?.confidence ?? 0.0))
            
            if isAnimalDetected, let animalObs = detectedAnimalObservation {
                let box = animalObs.boundingBox
                let animalRect = CGRect(
                    x: box.origin.x * width,
                    y: (1.0 - box.origin.y - box.height) * height,
                    width: box.width * width,
                    height: box.height * height
                )
                
                traits.isAnimal = true
                traits.animalType = detectedAnimalKind
                traits.gender = detectedAnimalKind == "dog" ? "male" : "female"
                traits.outfitType = "collar"
                traits.hasBeard = false
                traits.hasMustache = false
                traits.hasGlasses = false
                traits.hasEyelashes = false
                
                // 1. Hayvan Kürk Rengi (Baskın Renk)
                if let furColor = self.getDominantColorInRect(cgImage: cgImage, rect: animalRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    traits.hairColorHex = furColor.toHex()
                    traits.skinColorHex = furColor.toHex()
                    traits.pantsColorHex = furColor.toHex()
                } else {
                    traits.hairColorHex = detectedAnimalKind == "dog" ? "#8D6E63" : "#E67E22"
                    traits.skinColorHex = traits.hairColorHex
                    traits.pantsColorHex = traits.hairColorHex
                }
                
                // 2. Göbek / Göğüs Beyazlığı (Açık tonlu yama)
                let bellyRect = CGRect(
                    x: animalRect.midX - animalRect.width * 0.25,
                    y: animalRect.midY,
                    width: animalRect.width * 0.50,
                    height: animalRect.height * 0.40
                )
                if let bellyColor = self.getDominantColorInRect(cgImage: cgImage, rect: bellyRect, mask: maskPixelBuffer, filterSkinHex: nil) {
                    traits.secondaryColorHex = bellyColor.toHex()
                } else {
                    traits.secondaryColorHex = "#FFF5E6"
                }
                
                // 3. Göz Rengi Tespiti (Üst Yüz Bölgesi)
                let eyeRect = CGRect(
                    x: animalRect.midX - animalRect.width * 0.30,
                    y: animalRect.minY + animalRect.height * 0.15,
                    width: animalRect.width * 0.60,
                    height: animalRect.height * 0.25
                )
                if let eyeCol = self.getEyeColorInRect(cgImage: cgImage, rect: eyeRect) {
                    traits.eyeColorHex = eyeCol.toHex()
                } else {
                    traits.eyeColorHex = detectedAnimalKind == "dog" ? "#4A235A" : "#2ECC71"
                }
                
                // 4. Tasma Rengi (Köpek için Mavi, Kedi için Kırmızı)
                traits.shirtColorHex = detectedAnimalKind == "dog" ? "#2980B9" : "#E74C3C"
                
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
                // A) GERÇEK YÜZ LANDMARK NOKTALARI İLE DOĞAL TEN RENGİ TESPİTİ (YAW & MEDYAN KALİBRASYONLU)
                // =========================================================================
                let yaw = (face.yaw?.doubleValue ?? 0.0)
                var skinSamplePoints: [CGPoint] = []
                
                // 1. Burun Köprüsü (Gözler arası, saç ve gölgeden en uzak kusursuz referans)
                if let nose = landmarks?.nose {
                    let nosePoints = self.pointsInImage(nose.normalizedPoints, rect: faceRect)
                    if let noseTop = nosePoints.first {
                        skinSamplePoints.append(CGPoint(x: noseTop.x, y: noseTop.y - faceRect.height * 0.04))
                        skinSamplePoints.append(CGPoint(x: noseTop.x, y: noseTop.y + faceRect.height * 0.03))
                    }
                }
                
                // 2. Yanaklar (Yaw açısına göre dönük tarafı önceliklendir)
                if let nose = landmarks?.nose, let contour = landmarks?.faceContour {
                    let nosePoints = self.pointsInImage(nose.normalizedPoints, rect: faceRect)
                    let contourPoints = self.pointsInImage(contour.normalizedPoints, rect: faceRect)
                    
                    if let noseMid = nosePoints.dropFirst(nosePoints.count / 3).first,
                       let leftCheekBound = contourPoints.first,
                       let rightCheekBound = contourPoints.last {
                        
                        let leftWeight = yaw > 0.10 ? 0.35 : (yaw < -0.10 ? 0.65 : 0.50)
                        let rightWeight = 1.0 - leftWeight
                        
                        let leftCheekPoint = CGPoint(x: (noseMid.x * (1.0 - leftWeight) + leftCheekBound.x * leftWeight), y: noseMid.y)
                        let rightCheekPoint = CGPoint(x: (noseMid.x * (1.0 - rightWeight) + rightCheekBound.x * rightWeight), y: noseMid.y)
                        let leftCheekPoint2 = CGPoint(x: leftCheekPoint.x, y: noseMid.y + faceRect.height * 0.06)
                        let rightCheekPoint2 = CGPoint(x: rightCheekPoint.x, y: noseMid.y + faceRect.height * 0.06)
                        
                        if yaw < -0.15 {
                            // Sola dönük -> Sağ yanak temizdir
                            skinSamplePoints.append(contentsOf: [rightCheekPoint, rightCheekPoint2])
                        } else if yaw > 0.15 {
                            // Sağa dönük -> Sol yanak temizdir
                            skinSamplePoints.append(contentsOf: [leftCheekPoint, leftCheekPoint2])
                        } else {
                            skinSamplePoints.append(contentsOf: [leftCheekPoint, rightCheekPoint, leftCheekPoint2, rightCheekPoint2])
                        }
                    }
                }
                
                // 3. Alın Ortası (Kaşların üstü)
                if let leftBrow = landmarks?.leftEyebrow, let rightBrow = landmarks?.rightEyebrow {
                    let leftBrowPoints = self.pointsInImage(leftBrow.normalizedPoints, rect: faceRect)
                    let rightBrowPoints = self.pointsInImage(rightBrow.normalizedPoints, rect: faceRect)
                    if let lMid = leftBrowPoints.dropFirst(leftBrowPoints.count / 2).first,
                       let rMid = rightBrowPoints.dropFirst(rightBrowPoints.count / 2).first {
                        let foreheadCenter = CGPoint(x: (lMid.x + rMid.x) * 0.5, y: min(lMid.y, rMid.y) - faceRect.height * 0.07)
                        skinSamplePoints.append(foreheadCenter)
                    }
                }
                
                // Yedek kontrol (Landmark noktaları yetersizse klasik güvenli alanlar)
                if skinSamplePoints.isEmpty {
                    skinSamplePoints = [
                        CGPoint(x: faceRect.midX, y: faceRect.minY + faceRect.height * 0.32),
                        CGPoint(x: faceRect.midX - faceRect.width * 0.22, y: faceRect.midY),
                        CGPoint(x: faceRect.midX + faceRect.width * 0.22, y: faceRect.midY)
                    ]
                }
                
                // Ten rengini al ve MUTLAKA doğal insan ten gamutu filtresinden geçir (ASLA MOR OLAMAZ!)
                if let rawSkin = self.getRobustSkinColorAtPoints(cgImage: cgImage, points: skinSamplePoints) {
                    let calibratedSkin = self.clampToNaturalSkinTone(rawSkin)
                    traits.skinColorHex = calibratedSkin.toHex()
                } else {
                    traits.skinColorHex = "#E0B084" // Doğal sıcak buğday ten
                }
                
                // =========================================================================
                // B) SAÇ RENGİ VE SAÇ ŞEKLİ TESPİTİ (Gelişmiş Çok Noktalı Tepe Analizi)
                // =========================================================================
                let (detectedHairStyle, detectedHairColor) = self.analyzeHair(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    skinHex: traits.skinColorHex,
                    mask: maskPixelBuffer,
                    landmarks: landmarks
                )
                traits.hairStyle = detectedHairStyle
                if let hColor = detectedHairColor {
                    traits.hairColorHex = hColor.toHex()
                } else {
                    traits.hairColorHex = "#2B1D16" // Koyu kestane / siyah
                }
                
                // =========================================================================
                // C) BIYIK VE SAKAL TESPİTİ (Landmark Dudak/Burun Tabanlı Kontrast Analizi)
                // =========================================================================
                let (hasMustache, hasBeard, beardColor) = self.detectFacialHair(
                    cgImage: cgImage,
                    faceRect: faceRect,
                    landmarks: landmarks,
                    skinHex: traits.skinColorHex,
                    hairHex: traits.hairColorHex
                )
                traits.hasMustache = hasMustache
                traits.hasBeard = hasBeard
                if let bColor = beardColor {
                    traits.beardColorHex = bColor.toHex()
                } else {
                    traits.beardColorHex = traits.hairColorHex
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
                // E) YÜZ ORANLARI, SAKAL/BIYIK VE METRİKLER İLE GÜVENLİ CİNSİYET TESPİTİ
                // =========================================================================
                let isFemale = self.detectGenderByMetrics(
                    landmarks: landmarks,
                    faceRect: faceRect,
                    hairStyle: traits.hairStyle,
                    hasBeard: traits.hasBeard,
                    hasMustache: traits.hasMustache
                )
                
                if isFemale {
                    traits.gender = "female"
                    traits.hasEyelashes = true
                    traits.hasBeard = false
                    traits.hasMustache = false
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
                    traits.skinColorHex = "#E0B084"
                    traits.shirtColorHex = dominantColor.toHex()
                }
                traits.outfitType = "tshirt"
                traits.hairStyle = "short"
                traits.gender = "male"
            }
            
            DispatchQueue.main.async {
                completion(traits)
            }
        }
    }
    
    // =========================================================================
    // YÜZ METRİKLERİ İLE GÜVENLİ CİNSİYET TESPİTİ
    // =========================================================================
    private func detectGenderByMetrics(
        landmarks: VNFaceLandmarks2D?,
        faceRect: CGRect,
        hairStyle: String,
        hasBeard: Bool,
        hasMustache: Bool
    ) -> Bool {
        // 1. Kesin Erkeklik Göstergesi: Belirgin Sakal / Bıyık Varsa ASLA KADIN OLAMAZ!
        if hasBeard || hasMustache {
            return false // male
        }
        
        // 2. Belirgin Kadınlık Göstergesi: Omuzlara dökülen uzun saç
        if hairStyle == "long" || hairStyle == "ponytail" {
            return true // female
        }
        
        guard let landmarks = landmarks,
              let contour = landmarks.faceContour,
              let leftEye = landmarks.leftEye,
              let rightEye = landmarks.rightEye,
              let leftBrow = landmarks.leftEyebrow,
              let rightBrow = landmarks.rightEyebrow else {
            return false // Varsayılan Erkek
        }
        
        var femaleScore = 0
        
        // Metrik 1: Çene Genişliği vs Yüz Genişliği Oranı
        let contourPts = pointsInImage(contour.normalizedPoints, rect: faceRect)
        if contourPts.count >= 12 {
            let jawLeftIdx = max(1, contourPts.count * 3 / 10)
            let jawRightIdx = min(contourPts.count - 2, contourPts.count * 7 / 10)
            let jawWidth = abs(contourPts[jawRightIdx].x - contourPts[jawLeftIdx].x)
            let cheekWidth = faceRect.width
            
            if cheekWidth > 0 {
                let ratio = jawWidth / cheekWidth
                if ratio < 0.65 {
                    femaleScore += 2 // Dar V-çene (kadın)
                } else if ratio > 0.78 {
                    femaleScore -= 2 // Geniş köşeli çene (erkek)
                }
            }
        }
        
        // Metrik 2: Kaş-Göz Mesafesi & Kaş Kavisi
        let leftEyePts = pointsInImage(leftEye.normalizedPoints, rect: faceRect)
        let rightEyePts = pointsInImage(rightEye.normalizedPoints, rect: faceRect)
        let leftBrowPts = pointsInImage(leftBrow.normalizedPoints, rect: faceRect)
        let rightBrowPts = pointsInImage(rightBrow.normalizedPoints, rect: faceRect)
        
        if let eyeL = leftEyePts.first, let browL = leftBrowPts.first,
           let eyeR = rightEyePts.first, let browR = rightBrowPts.first {
            let browEyeDist = (abs(eyeL.y - browL.y) + abs(eyeR.y - browR.y)) * 0.5
            let relativeDist = browEyeDist / faceRect.height
            if relativeDist > 0.085 {
                femaleScore += 2 // Yüksek kavisli ince kadın kaşı
            } else if relativeDist < 0.052 {
                femaleScore -= 2 // Alçak, göze yakın kalın erkek kaşı
            }
        }
        
        // Metrik 3: Dudak Dolgunluğu
        if let lips = landmarks.outerLips {
            let lipPts = pointsInImage(lips.normalizedPoints, rect: faceRect)
            if let topLip = lipPts.min(by: { $0.y < $1.y }),
               let btmLip = lipPts.max(by: { $0.y < $1.y }) {
                let lipHeight = btmLip.y - topLip.y
                let lipRatio = lipHeight / faceRect.height
                if lipRatio > 0.13 {
                    femaleScore += 1 // Dolgun dudaklar
                }
            }
        }
        
        // Kısa/orta saçlı bir erkeğin kadın olarak algılanmasını önlemek için yüksek eşik (>= 3) gerekir
        return femaleScore >= 3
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
        
        guard let leftInner = leftEyePts.max(by: { $0.x < $1.x }),
              let rightInner = rightEyePts.min(by: { $0.x < $1.x }),
              rightInner.x > leftInner.x else {
            return false
        }
        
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
        
        return darkBridgeCount >= 3
    }
    
    // =========================================================================
    // SAÇ STİLİ VE SAÇ RENGİ ANALİZİ (ÇOKLU SPEKTRUM: SARI, SİYAH, KESTANE, KIZIL, GRİ & KEL)
    // =========================================================================
    private func analyzeHair(
        cgImage: CGImage,
        faceRect: CGRect,
        skinHex: String,
        mask: CVPixelBuffer?,
        landmarks: VNFaceLandmarks2D?
    ) -> (String, UIColor?) {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let skinColor = UIColor.fromHex(skinHex)
        
        var skinLum: CGFloat = 0.65
        var sr: CGFloat = 0, sg: CGFloat = 0, sb: CGFloat = 0
        if skinColor.getRed(&sr, green: &sg, blue: &sb, alpha: nil) {
            skinLum = 0.299 * sr + 0.587 * sg + 0.114 * sb
        }
        
        // 1. Alın Üstü Saç Tacı Bölgesi (Crown Zone)
        let crownMinY = max(5, faceRect.minY - faceRect.height * 0.32)
        let crownMaxY = min(height - 10, faceRect.minY + faceRect.height * 0.04)
        let crownMinX = max(5, faceRect.minX + faceRect.width * 0.10)
        let crownMaxX = min(width - 5, faceRect.maxX - faceRect.width * 0.10)
        
        var hairColors: [UIColor] = []
        var detectedHairPixelCount = 0
        var skinMatchCount = 0
        var totalSamples = 0
        var blondeEvidenceCount = 0
        var redEvidenceCount = 0
        var grayEvidenceCount = 0
        var darkEvidenceCount = 0
        
        let stepsX = 8
        let stepsY = 6
        let stepX = max(1.0, (crownMaxX - crownMinX) / CGFloat(stepsX))
        let stepY = max(1.0, (crownMaxY - crownMinY) / CGFloat(stepsY))
        
        for iy in 0..<stepsY {
            for ix in 0..<stepsX {
                let px = crownMinX + CGFloat(ix) * stepX
                let py = crownMinY + CGFloat(iy) * stepY
                totalSamples += 1
                
                // İnsan segmentasyon maskesi kontrolü
                if let mask = mask, !isPersonMaskPixel(mask: mask, x: Int(px), y: Int(py), imageWidth: Int(width), imageHeight: Int(height)) {
                    continue
                }
                
                guard let color = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) else { continue }
                
                var pr: CGFloat = 0, pg: CGFloat = 0, pb: CGFloat = 0
                color.getRed(&pr, green: &pg, blue: &pb, alpha: nil)
                let pLum = 0.299 * pr + 0.587 * pg + 0.114 * pb
                let pDiffFromSkin = colorDifference(color, skinColor)
                
                // Ten rengiyle çok yakın mı? (Alın / Kel kontrolü)
                if pDiffFromSkin < 0.16 && abs(pLum - skinLum) < 0.12 {
                    skinMatchCount += 1
                    continue
                }
                
                // 1) Siyah / Koyu Kahve: Ten renginden belirgin koyu veya mutlak düşük parlaklık
                let isDark = (skinLum - pLum) > 0.07 || pLum < 0.30
                
                // 2) Sarışın / Açık Altın: Yüksek sarı/altın bileşeni (Kırmızı ve Yeşil yüksek, Mavi belirgin düşük)
                let isBlonde = pr > 0.48 && pg > 0.38 && pb < (pg * 0.88) && (pr - pb) > 0.14
                
                // 3) Kızıl / Bakır: Güçlü kırmızı fazlalığı
                let isGinger = pr > 0.52 && pg < 0.42 && (pr - pg) > 0.16 && (pr - pb) > 0.20
                
                // 4) Beyaz / Kır / Gümüş: Düşük doygunluk, ten renginden farklı nötr parlaklık
                let maxRGB = max(pr, max(pg, pb))
                let minRGB = min(pr, min(pg, pb))
                let pSat = maxRGB > 0 ? (maxRGB - minRGB) / maxRGB : 0
                let isGrayOrWhite = pSat < 0.12 && pDiffFromSkin > 0.18
                
                if isDark || isBlonde || isGinger || isGrayOrWhite || pDiffFromSkin > 0.22 {
                    detectedHairPixelCount += 1
                    hairColors.append(color)
                    
                    if isBlonde { blondeEvidenceCount += 1 }
                    else if isGinger { redEvidenceCount += 1 }
                    else if isGrayOrWhite { grayEvidenceCount += 1 }
                    else if isDark { darkEvidenceCount += 1 }
                }
            }
        }
        
        // Saç rengi hesabı
        var resolvedHairColor: UIColor? = nil
        if !hairColors.isEmpty {
            if blondeEvidenceCount > darkEvidenceCount && blondeEvidenceCount >= 3 {
                // Sarı / Açık Altın Paleti
                resolvedHairColor = UIColor(red: 0.88, green: 0.74, blue: 0.38, alpha: 1.0)
            } else if redEvidenceCount >= 3 && redEvidenceCount > darkEvidenceCount {
                // Kızıl / Sıcak Bakır Paleti
                resolvedHairColor = UIColor(red: 0.74, green: 0.30, blue: 0.15, alpha: 1.0)
            } else if grayEvidenceCount >= 4 && grayEvidenceCount > darkEvidenceCount {
                // Gümüş / Beyaz / Kır Saç
                resolvedHairColor = UIColor(red: 0.75, green: 0.75, blue: 0.78, alpha: 1.0)
            } else {
                // Koyu Kahve / Kestane / Siyah Ortalaması
                var sumR: CGFloat = 0, sumG: CGFloat = 0, sumB: CGFloat = 0
                for c in hairColors {
                    var cr: CGFloat = 0, cg: CGFloat = 0, cb: CGFloat = 0
                    c.getRed(&cr, green: &cg, blue: &cb, alpha: nil)
                    sumR += cr; sumG += cg; sumB += cb
                }
                let count = CGFloat(hairColors.count)
                resolvedHairColor = UIColor(red: sumR / count, green: sumG / count, blue: sumB / count, alpha: 1.0)
            }
        }
        
        // Kel (Tıraşlı) Kontrolü: Yalnızca tepe bölgesinin %65'inden fazlası doğrudan ten rengiyse KEL de!
        let skinRatio = totalSamples > 0 ? (Double(skinMatchCount) / Double(totalSamples)) : 0.0
        let hairRatio = totalSamples > 0 ? (Double(detectedHairPixelCount) / Double(totalSamples)) : 0.0
        
        if hairRatio < 0.10 && skinRatio > 0.65 {
            return ("bald", resolvedHairColor)
        }
        
        // 2. Omuzlara Dökülen Uzun Saç Kontrolü
        let leftShoulder = CGPoint(x: max(10, faceRect.minX - faceRect.width * 0.35), y: min(height - 10, faceRect.maxY + faceRect.height * 0.25))
        let rightShoulder = CGPoint(x: min(width - 10, faceRect.maxX + faceRect.width * 0.35), y: min(height - 10, faceRect.maxY + faceRect.height * 0.25))
        
        let hasLeftLong = isHairAtPoint(cgImage: cgImage, point: leftShoulder, skinHex: skinHex, hairHex: resolvedHairColor?.toHex() ?? "#3D2314")
        let hasRightLong = isHairAtPoint(cgImage: cgImage, point: rightShoulder, skinHex: skinHex, hairHex: resolvedHairColor?.toHex() ?? "#3D2314")
        
        if hasLeftLong && hasRightLong {
            return ("long", resolvedHairColor)
        }
        
        // 3. Dalgalı / Hacimli Saç Kontrolü (Erkeklerde yaygın şık Pixar stili)
        if hairRatio >= 0.30 {
            return ("wavy", resolvedHairColor)
        }
        
        return ("short", resolvedHairColor)
    }
    
    // =========================================================================
    // BIYIK VE SAKAL TESPİTİ (Gelişmiş Çok Noktalı Kontrast Taraması)
    // =========================================================================
    private func detectFacialHair(
        cgImage: CGImage,
        faceRect: CGRect,
        landmarks: VNFaceLandmarks2D?,
        skinHex: String,
        hairHex: String
    ) -> (hasMustache: Bool, hasBeard: Bool, color: UIColor?) {
        guard let landmarks = landmarks,
              let nose = landmarks.nose,
              let lips = landmarks.outerLips else {
            return (false, false, nil)
        }
        
        let nosePts = pointsInImage(nose.normalizedPoints, rect: faceRect)
        let lipsPts = pointsInImage(lips.normalizedPoints, rect: faceRect)
        
        guard let noseBottom = nosePts.max(by: { $0.y < $1.y }),
              let lipTop = lipsPts.min(by: { $0.y < $1.y }),
              let lipBottom = lipsPts.max(by: { $0.y < $1.y }) else {
            return (false, false, nil)
        }
        
        let skinColor = UIColor.fromHex(skinHex)
        var sr: CGFloat = 0, sg: CGFloat = 0, sb: CGFloat = 0
        skinColor.getRed(&sr, green: &sg, blue: &sb, alpha: nil)
        let skinLum = 0.299 * sr + 0.587 * sg + 0.114 * sb
        
        var darkHairSamples: [UIColor] = []
        
        // 1. BIYIK KONTROLÜ (Burun tabanı ile üst dudak arası)
        var hasMustache = false
        if lipTop.y > noseBottom.y + 4 {
            let mY = (noseBottom.y + lipTop.y) * 0.5
            let mSpan = faceRect.width * 0.36
            let mStartX = faceRect.midX - mSpan * 0.5
            
            var mustacheDarkCount = 0
            let sampleCount = 8
            for i in 0..<sampleCount {
                let px = mStartX + mSpan * (CGFloat(i) / CGFloat(sampleCount - 1))
                if let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: mY)) {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                    col.getRed(&r, green: &g, blue: &b, alpha: nil)
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    if (skinLum - lum) > 0.05 || lum < 0.32 {
                        mustacheDarkCount += 1
                        darkHairSamples.append(col)
                    }
                }
            }
            if mustacheDarkCount >= 3 {
                hasMustache = true
            }
        }
        
        // 2. ÇENE & YANAK SAKALI KONTROLÜ (Alt dudak altından çene ucuna)
        var hasBeard = false
        var chinBottomY = faceRect.maxY - faceRect.height * 0.02
        if let contour = landmarks.faceContour {
            let contourPts = pointsInImage(contour.normalizedPoints, rect: faceRect)
            if let maxC = contourPts.max(by: { $0.y < $1.y }) {
                chinBottomY = maxC.y
            }
        }
        
        if chinBottomY > lipBottom.y + 6 {
            let chinMidY = (lipBottom.y + chinBottomY) * 0.55
            let chinSpan = faceRect.width * 0.44
            let chinStartX = faceRect.midX - chinSpan * 0.5
            
            var chinDarkCount = 0
            let chinSampleCount = 10
            for i in 0..<chinSampleCount {
                let px = chinStartX + chinSpan * (CGFloat(i) / CGFloat(chinSampleCount - 1))
                let py = chinMidY + (i % 2 == 0 ? -3 : 3)
                if let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                    col.getRed(&r, green: &g, blue: &b, alpha: nil)
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    if (skinLum - lum) > 0.05 || lum < 0.32 {
                        chinDarkCount += 1
                        darkHairSamples.append(col)
                    }
                }
            }
            
            // Yanak çizgilerini de örnekle
            let leftJaw = CGPoint(x: faceRect.minX + faceRect.width * 0.15, y: chinMidY)
            let rightJaw = CGPoint(x: faceRect.maxX - faceRect.width * 0.15, y: chinMidY)
            for pt in [leftJaw, rightJaw] {
                if let col = getPixelColor(in: cgImage, at: pt) {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                    col.getRed(&r, green: &g, blue: &b, alpha: nil)
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    if (skinLum - lum) > 0.05 || lum < 0.30 {
                        chinDarkCount += 1
                        darkHairSamples.append(col)
                    }
                }
            }
            
            if chinDarkCount >= 4 {
                hasBeard = true
            }
        }
        
        // Sakal rengi
        var resolvedColor: UIColor? = nil
        if !darkHairSamples.isEmpty {
            var sumR: CGFloat = 0, sumG: CGFloat = 0, sumB: CGFloat = 0
            for c in darkHairSamples {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: nil)
                sumR += r; sumG += g; sumB += b
            }
            let count = CGFloat(darkHairSamples.count)
            resolvedColor = UIColor(red: sumR / count, green: sumG / count, blue: sumB / count, alpha: 1.0)
        }
        
        return (hasMustache, hasBeard, resolvedColor)
    }
    
    // =========================================================================
    // KIYAFET TÜRÜ ANALİZİ (Hoodie / Gömlek / Takım Elbise / Tişört)
    // =========================================================================
    private func detectOutfitStyle(cgImage: CGImage, faceRect: CGRect, skinHex: String, shirtHex: String, mask: CVPixelBuffer?) -> String {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let neckY = min(height - 15, faceRect.maxY + faceRect.height * 0.08)
        let upperChestY = min(height - 15, faceRect.maxY + faceRect.height * 0.22)
        let midChestY = min(height - 15, faceRect.maxY + faceRect.height * 0.40)
        
        let chestCenterX = faceRect.midX
        let chestLeftX = max(10, faceRect.midX - faceRect.width * 0.38)
        let chestRightX = min(width - 10, faceRect.midX + faceRect.width * 0.38)
        
        let colorChestCenter = getPixelColor(in: cgImage, at: CGPoint(x: chestCenterX, y: midChestY))
        let colorChestLeft = getPixelColor(in: cgImage, at: CGPoint(x: chestLeftX, y: midChestY))
        
        // 1. TAKIM ELBİSE / CEKET KONTROLÜ (İki omuzda koyu ceket, ortada açık V-yaka veya kravat)
        if let cLeft = colorChestLeft, let cCenter = colorChestCenter {
            let diff = colorDifference(cLeft, cCenter)
            if diff > 0.38 {
                return "suit"
            }
        }
        
        // 2. GÖMLEK KONTROLÜ (Dikey Düğme Şeridi & V-Yaka Açıklığı)
        var buttonContrastCount = 0
        let placketPoints = [
            CGPoint(x: chestCenterX, y: upperChestY),
            CGPoint(x: chestCenterX, y: upperChestY + (midChestY - upperChestY) * 0.33),
            CGPoint(x: chestCenterX, y: upperChestY + (midChestY - upperChestY) * 0.66),
            CGPoint(x: chestCenterX, y: midChestY)
        ]
        
        for pt in placketPoints {
            if let centerCol = getPixelColor(in: cgImage, at: pt),
               let leftSideCol = getPixelColor(in: cgImage, at: CGPoint(x: pt.x - faceRect.width * 0.18, y: pt.y)) {
                let diff = colorDifference(centerCol, leftSideCol)
                if diff > 0.12 {
                    buttonContrastCount += 1
                }
            }
        }
        
        let neckPoint = CGPoint(x: chestCenterX, y: neckY)
        let collarWingL = CGPoint(x: chestCenterX - faceRect.width * 0.25, y: neckY + faceRect.height * 0.08)
        let collarWingR = CGPoint(x: chestCenterX + faceRect.width * 0.25, y: neckY + faceRect.height * 0.08)
        
        let isNeckSkin = getPixelColor(in: cgImage, at: neckPoint).map { isSkin(color: $0, skinHex: skinHex) } ?? false
        let isWingLNotSkin = getPixelColor(in: cgImage, at: collarWingL).map { !isSkin(color: $0, skinHex: skinHex) } ?? false
        let isWingRNotSkin = getPixelColor(in: cgImage, at: collarWingR).map { !isSkin(color: $0, skinHex: skinHex) } ?? false
        
        if buttonContrastCount >= 2 || (isNeckSkin && isWingLNotSkin && isWingRNotSkin) {
            return "shirt"
        }
        
        // 3. HOODIE KONTROLÜ (Boyun arkasında dökümlü kapüşon kıvrımı)
        let shoulderFoldL = CGPoint(x: max(10, faceRect.minX - faceRect.width * 0.22), y: faceRect.maxY + 10)
        let shoulderFoldR = CGPoint(x: min(width - 10, faceRect.maxX + faceRect.width * 0.22), y: faceRect.maxY + 10)
        
        if let sL = getPixelColor(in: cgImage, at: shoulderFoldL),
           let sR = getPixelColor(in: cgImage, at: shoulderFoldR),
           let chestC = colorChestCenter {
            let matchesChestL = colorDifference(sL, chestC) < 0.28
            let matchesChestR = colorDifference(sR, chestC) < 0.28
            if matchesChestL && matchesChestR && !isSkin(color: sL, skinHex: skinHex) {
                return "hoodie"
            }
        }
        
        return "tshirt"
    }
    
    // =========================================================================
    // DOMINANT RENK KÜMELEME (Garantili Izgara Örnekleme + Doygunluk Ağırlığı)
    // =========================================================================
    private func getDominantColorInRect(
        cgImage: CGImage,
        rect: CGRect,
        mask: CVPixelBuffer?,
        filterSkinHex: String?
    ) -> UIColor? {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let startX = max(0, min(width - 1, rect.minX))
        let startY = max(0, min(height - 1, rect.minY))
        let endX = max(startX + 1, min(width, rect.maxX))
        let endY = max(startY + 1, min(height, rect.maxY))
        
        var bucketCounts: [Int: (r: CGFloat, g: CGFloat, b: CGFloat, count: Int, weight: CGFloat)] = [:]
        
        let gridCols = 12
        let gridRows = 12
        let stepX = max(1.0, (endX - startX) / CGFloat(gridCols))
        let stepY = max(1.0, (endY - startY) / CGFloat(gridRows))
        
        var filterSkinColor: UIColor? = nil
        if let hex = filterSkinHex {
            filterSkinColor = UIColor.fromHex(hex)
        }
        
        for iy in 0..<gridRows {
            for ix in 0..<gridCols {
                let px = startX + CGFloat(ix) * stepX
                let py = startY + CGFloat(iy) * stepY
                
                if let mask = mask, !isPersonMaskPixel(mask: mask, x: Int(px), y: Int(py), imageWidth: Int(width), imageHeight: Int(height)) {
                    continue
                }
                
                guard let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) else { continue }
                
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                col.getRed(&r, green: &g, blue: &b, alpha: nil)
                
                let luminance = 0.299 * r + 0.587 * g + 0.114 * b
                if luminance < 0.04 || luminance > 0.98 {
                    continue
                }
                
                if let skin = filterSkinColor, isSkinColorMatch(col, skin, tolerance: 0.24) {
                    continue
                }
                
                var hue: CGFloat = 0, sat: CGFloat = 0, bri: CGFloat = 0
                col.getHue(&hue, saturation: &sat, brightness: &bri, alpha: nil)
                
                // Kıyafetlerde renkli/canlı tonlara (doygunluk) öncelik ver
                let sampleWeight = 1.0 + (sat * 1.5)
                
                let qr = Int(r * 15.0)
                let qg = Int(g * 15.0)
                let qb = Int(b * 15.0)
                let key = (qr << 8) | (qg << 4) | qb
                
                if let existing = bucketCounts[key] {
                    bucketCounts[key] = (existing.r + r * sampleWeight,
                                         existing.g + g * sampleWeight,
                                         existing.b + b * sampleWeight,
                                         existing.count + 1,
                                         existing.weight + sampleWeight)
                } else {
                    bucketCounts[key] = (r * sampleWeight, g * sampleWeight, b * sampleWeight, 1, sampleWeight)
                }
            }
        }
        
        guard let topBucket = bucketCounts.values.max(by: { $0.weight < $1.weight }), topBucket.count > 0 else {
            return nil
        }
        
        let totalW = topBucket.weight
        return UIColor(
            red: topBucket.r / totalW,
            green: topBucket.g / totalW,
            blue: topBucket.b / totalW,
            alpha: 1.0
        )
    }
    
    // =========================================================================
    // YARDIMCI VE MATEMATİKSEL İŞLEMLER
    // =========================================================================
    private func renderToNormalizedBitmap(image: UIImage, targetDimension: CGFloat) -> UIImage? {
        let maxSide = max(image.size.width, image.size.height)
        guard maxSide > 0 else { return nil }
        let scale = min(1.0, targetDimension / maxSide)
        let targetSize = CGSize(width: round(image.size.width * scale), height: round(image.size.height * scale))
        
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        format.opaque = true
        if #available(iOS 12.0, *) {
            format.preferredRange = .standard // Standart sRGB renk uzayını garanti eder
        }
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
    
    /// Belirtilen noktadan CoreGraphics cropping ile %100 garantili sRGB piksel rengi çıkarır.
    private func getPixelColor(in cgImage: CGImage, at point: CGPoint) -> UIColor? {
        let px = Int(round(max(0, min(CGFloat(cgImage.width - 1), point.x))))
        let py = Int(round(max(0, min(CGFloat(cgImage.height - 1), point.y))))
        
        guard let cropped = cgImage.cropping(to: CGRect(x: px, y: py, width: 1, height: 1)) else { return nil }
        
        var pixel = [UInt8](repeating: 0, count: 4)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        // Byte order Big Endian: Byte 0=R, Byte 1=G, Byte 2=B, Byte 3=A
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        
        guard let ctx = CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        
        ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        
        let r = CGFloat(pixel[0]) / 255.0
        let g = CGFloat(pixel[1]) / 255.0
        let b = CGFloat(pixel[2]) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: 1.0)
    }
    
    /// Parlama ve gölgeleri eleyen, kırpılmış medyan (trimmed-median) ten rengi hesaplayıcı
    private func getRobustSkinColorAtPoints(cgImage: CGImage, points: [CGPoint]) -> UIColor? {
        struct SkinSample {
            let r: CGFloat
            let g: CGFloat
            let b: CGFloat
            let lum: CGFloat
        }
        
        var samples: [SkinSample] = []
        for pt in points {
            if let c = getPixelColor(in: cgImage, at: pt) {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: nil)
                let lum = 0.299 * r + 0.587 * g + 0.114 * b
                
                // İnsan teni fizyolojisi:
                // Aşırı patlamış ışık (lum > 0.90) ve koyu gölgeler (lum < 0.18) elenir.
                // Kırmızı kanal daima mavi kanaldan belirgin yüksektir.
                if lum >= 0.18 && lum <= 0.90 && r > b * 1.05 {
                    samples.append(SkinSample(r: r, g: g, b: b, lum: lum))
                }
            }
        }
        guard !samples.isEmpty else { return nil }
        
        // Luminance değerine göre sırala
        samples.sort { $0.lum < $1.lum }
        
        // Eğer yeterli örnek varsa (%15 en koyu gölge ve %15 en açık parlamayı) buda
        let trimmed: [SkinSample]
        if samples.count >= 6 {
            let trimCount = max(1, Int(Double(samples.count) * 0.15))
            trimmed = Array(samples[trimCount..<(samples.count - trimCount)])
        } else {
            trimmed = samples
        }
        
        // Kalan temiz örneklerin medyanını al
        let rSorted = trimmed.map { $0.r }.sorted()
        let gSorted = trimmed.map { $0.g }.sorted()
        let bSorted = trimmed.map { $0.b }.sorted()
        let mid = trimmed.count / 2
        
        let medR = rSorted[mid]
        let medG = gSorted[mid]
        let medB = bSorted[mid]
        
        return UIColor(red: medR, green: medG, blue: medB, alpha: 1.0)
    }
    
    /// Ten rengini doğal insan ten gamutu sınırlarına çeker (ASLA mor, mavi veya yeşil olamaz).
    private func clampToNaturalSkinTone(_ raw: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        raw.getRed(&r, green: &g, blue: &b, alpha: nil)
        
        let lum = 0.299 * r + 0.587 * g + 0.114 * b
        
        // Mor / Mavi / Aşırı soğuk sapma kontrolü:
        // Doğal insan derisinde B daima G ve R'den düşüktür. Eğer B >= G veya B >= R ise kesinlikle bozulma vardır!
        if b >= g * 0.98 || b >= r * 0.85 {
            // Parlaklığa (luminance) göre doğal sıcak insan tenine eşle:
            if lum > 0.80 {
                return UIColor(red: 0.98, green: 0.84, blue: 0.73, alpha: 1.0) // Açık beyaz ten (#FBD7BA)
            } else if lum > 0.62 {
                return UIColor(red: 0.90, green: 0.72, blue: 0.56, alpha: 1.0) // Buğday / Sıcak Akdeniz (#E6B88F)
            } else if lum > 0.45 {
                return UIColor(red: 0.78, green: 0.56, blue: 0.38, alpha: 1.0) // Esmer / Bronz (#C78F61)
            } else {
                return UIColor(red: 0.55, green: 0.36, blue: 0.22, alpha: 1.0) // Koyu Esmer (#8C5C38)
            }
        }
        
        // Doğal insan teninde R en yüksek, G orta, B en düşük olmalıdır.
        let safeR = max(r, max(g * 1.12, b * 1.30))
        let safeG = min(safeR * 0.90, max(g, b * 1.05))
        let safeB = min(safeG * 0.82, b)
        
        return UIColor(red: safeR, green: safeG, blue: safeB, alpha: 1.0)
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
        
        return val > 128
    }
    
    private func isHairAtPoint(cgImage: CGImage, point: CGPoint, skinHex: String, hairHex: String) -> Bool {
        guard let col = getPixelColor(in: cgImage, at: point) else { return false }
        let hair = UIColor.fromHex(hairHex)
        if colorDifference(col, hair) < 0.35 {
            return true
        }
        return isDarkerThanSkin(color: col, skinHex: skinHex, delta: 0.10)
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
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let startX = max(0, min(width - 1, rect.minX))
        let startY = max(0, min(height - 1, rect.minY))
        let endX = max(startX + 1, min(width, rect.maxX))
        let endY = max(startY + 1, min(height, rect.maxY))
        
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var eyePixelCount: CGFloat = 0
        
        let grid = 6
        let stepX = max(1.0, (endX - startX) / CGFloat(grid))
        let stepY = max(1.0, (endY - startY) / CGFloat(grid))
        
        for iy in 0..<grid {
            for ix in 0..<grid {
                let px = startX + CGFloat(ix) * stepX
                let py = startY + CGFloat(iy) * stepY
                if let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                    col.getRed(&r, green: &g, blue: &b, alpha: nil)
                    let maxVal = max(r, max(g, b))
                    let minVal = min(r, min(g, b))
                    let sat = maxVal > 0 ? (maxVal - minVal) / maxVal : 0
                    let lum = 0.299 * r + 0.587 * g + 0.114 * b
                    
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
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let startX = max(0, min(width - 1, rect.minX))
        let startY = max(0, min(height - 1, rect.minY))
        let endX = max(startX + 1, min(width, rect.maxX))
        let endY = max(startY + 1, min(height, rect.maxY))
        
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var count: CGFloat = 0
        
        let grid = 4
        let stepX = max(1.0, (endX - startX) / CGFloat(grid))
        let stepY = max(1.0, (endY - startY) / CGFloat(grid))
        
        for iy in 0..<grid {
            for ix in 0..<grid {
                let px = startX + CGFloat(ix) * stepX
                let py = startY + CGFloat(iy) * stepY
                if let col = getPixelColor(in: cgImage, at: CGPoint(x: px, y: py)) {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                    col.getRed(&r, green: &g, blue: &b, alpha: nil)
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
        
        if count >= 2 {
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
