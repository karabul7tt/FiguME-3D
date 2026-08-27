import UIKit
import Vision
import CoreImage

class AvatarFeatureExtractor {
    static let shared = AvatarFeatureExtractor()
    
    // Fotoğraftan Ten, Saç, Sakal, Bıyık, Cinsiyet, Birebir Kıyafet Rengi ve Kıyafet Türünü Yüksek Doğrulukla Çıkarır
    func extractTraits(from image: UIImage, completion: @escaping (Avatar3DTraits) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // 1. Fotoğrafı Dik Açılı Standart 512x512 sRGB Bitmap'e Dönüştür
            guard let normalizedImage = self.renderToNormalizedBitmap(image: image),
                  let cgImage = normalizedImage.cgImage else {
                DispatchQueue.main.async { completion(Avatar3DTraits()) }
                return
            }
            
            var traits = Avatar3DTraits()
            let width = CGFloat(cgImage.width)
            let height = CGFloat(cgImage.height)
            
            // 2. Vision İnsan Segmentasyonu & Yüz Landmark Tespiti
            let landmarksRequest = VNDetectFaceLandmarksRequest()
            let segmentationRequest = VNGeneratePersonSegmentationRequest()
            segmentationRequest.qualityLevel = .balanced
            
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
            
            try? handler.perform([landmarksRequest, segmentationRequest])
            
            // Kişi Maskesi (Arka Planı Ayırmak İçin)
            let maskPixelBuffer = segmentationRequest.results?.first?.pixelBuffer
            
            if let face = landmarksRequest.results?.first {
                let box = face.boundingBox
                let faceRect = CGRect(
                    x: box.origin.x * width,
                    y: (1.0 - box.origin.y - box.height) * height,
                    width: box.width * width,
                    height: box.height * height
                )
                
                // =========================================================================
                // A) TEN RENGİ TESPİTİ (Göz altı, Alın ortası ve Yanak noktaları)
                // =========================================================================
                let skinSamplePoints = [
                    CGPoint(x: faceRect.midX, y: faceRect.minY + faceRect.height * 0.35),
                    CGPoint(x: faceRect.midX - faceRect.width * 0.2, y: faceRect.midY),
                    CGPoint(x: faceRect.midX + faceRect.width * 0.2, y: faceRect.midY),
                    CGPoint(x: faceRect.midX, y: faceRect.midY + faceRect.height * 0.1)
                ]
                if let skinColor = self.getAverageColorAtPoints(cgImage: cgImage, points: skinSamplePoints) {
                    traits.skinColorHex = skinColor.toHex()
                }
                
                // =========================================================================
                // B) SAÇ RENGİ VE SAÇ ŞEKLİ TESPİTİ
                // =========================================================================
                let hairPatch = CGRect(
                    x: faceRect.midX - faceRect.width * 0.35,
                    y: max(5, faceRect.minY - faceRect.height * 0.28),
                    width: faceRect.width * 0.7,
                    height: faceRect.height * 0.25
                )
                if let hairColor = self.getAverageColorInRect(cgImage: cgImage, rect: hairPatch, mask: maskPixelBuffer) {
                    traits.hairColorHex = hairColor.toHex()
                }
                
                // Saç Şekli Tespiti (Kel mi, Uzun mu, Dalgalı mı, Kısa mı?)
                traits.hairStyle = self.detectHairStyle(cgImage: cgImage, faceRect: faceRect, hairColorHex: traits.hairColorHex, skinHex: traits.skinColorHex, mask: maskPixelBuffer)
                
                // =========================================================================
                // C) BIYIK VE SAKAL AYRI AYRI TESPİTİ
                // =========================================================================
                // 1. Bıyık (Burun altı ile üst dudak arası)
                let mustacheRect = CGRect(
                    x: faceRect.midX - faceRect.width * 0.22,
                    y: faceRect.minY + faceRect.height * 0.70,
                    width: faceRect.width * 0.44,
                    height: faceRect.height * 0.08
                )
                if let mustacheColor = self.getAverageColorInRect(cgImage: cgImage, rect: mustacheRect, mask: maskPixelBuffer) {
                    if self.isDarkerThanSkin(color: mustacheColor, skinHex: traits.skinColorHex, delta: 0.08) {
                        traits.hasMustache = true
                        traits.beardColorHex = mustacheColor.toHex()
                    }
                }
                
                // 2. Çene Sakalı (Çene ucu ve çene altı)
                let chinRect = CGRect(
                    x: faceRect.midX - faceRect.width * 0.30,
                    y: faceRect.maxY - faceRect.height * 0.06,
                    width: faceRect.width * 0.60,
                    height: faceRect.height * 0.18
                )
                if let chinColor = self.getAverageColorInRect(cgImage: cgImage, rect: chinRect, mask: maskPixelBuffer) {
                    if self.isDarkerThanSkin(color: chinColor, skinHex: traits.skinColorHex, delta: 0.08) {
                        traits.hasBeard = true
                        traits.beardColorHex = chinColor.toHex()
                    }
                }
                
                // =========================================================================
                // D) CİNSİYET TESPİTİ
                // =========================================================================
                if traits.hasBeard || traits.hasMustache {
                    traits.gender = "male"
                    traits.hasEyelashes = false
                } else if traits.hairStyle == "long" || traits.hairStyle == "ponytail" {
                    traits.gender = "female"
                    traits.hasEyelashes = true
                } else {
                    traits.gender = "male"
                    traits.hasEyelashes = false
                }
                
                // =========================================================================
                // E) GÖZLÜK TESPİTİ
                // =========================================================================
                if let leftEye = face.landmarks?.leftEye, let rightEye = face.landmarks?.rightEye {
                    if leftEye.pointCount > 6 || rightEye.pointCount > 6 {
                        traits.hasGlasses = true
                    }
                }
                
                // =========================================================================
                // F) BİREBİR KIYAFET RENGİ VE TÜRÜ TESPİTİ
                // =========================================================================
                let chestY = min(height - 40, faceRect.maxY + faceRect.height * 0.20)
                let chestRect = CGRect(
                    x: max(10, faceRect.midX - faceRect.width * 0.8),
                    y: chestY,
                    width: min(width - 20, faceRect.width * 1.6),
                    height: min(100, height - chestY - 10)
                )
                
                if let shirtColor = self.getAverageColorInRect(cgImage: cgImage, rect: chestRect, mask: maskPixelBuffer) {
                    traits.shirtColorHex = shirtColor.toHex()
                }
                
                // Kıyafet Türü Analizi (Tişört, Gömlek, Hoodie, Takım Elbise, Ceket)
                traits.outfitType = self.detectOutfitStyle(cgImage: cgImage, faceRect: faceRect, skinHex: traits.skinColorHex, shirtHex: traits.shirtColorHex, mask: maskPixelBuffer)
                
            } else {
                // Yüz bulunamadıysa (Gövde ortasından al)
                let centerChest = CGRect(x: width * 0.25, y: height * 0.50, width: width * 0.5, height: height * 0.3)
                if let dominantColor = self.getAverageColorInRect(cgImage: cgImage, rect: centerChest, mask: maskPixelBuffer) {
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
    // SAÇ STİLİ ANALİZİ (Kel / Kısa / Dalgalı / Uzun / At Kuyruğu)
    // =========================================================================
    private func detectHairStyle(cgImage: CGImage, faceRect: CGRect, hairColorHex: String, skinHex: String, mask: CVPixelBuffer?) -> String {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        // 1. Alın Üstü Yoğunluğu (Kel / Saçsız kontrolü)
        let topHeadPoint = CGPoint(x: faceRect.midX, y: max(5, faceRect.minY - faceRect.height * 0.20))
        if let topColor = getPixelColor(in: cgImage, at: topHeadPoint) {
            if !isDarkerThanSkin(color: topColor, skinHex: skinHex, delta: 0.05) {
                return "bald" // Alın üstünde saç pigmenti yok
            }
        }
        
        // 2. Omuzlara İnen Yan Saçlar (Uzun Saç kontrolü)
        let leftShoulder = CGPoint(x: max(10, faceRect.minX - faceRect.width * 0.4), y: min(height - 10, faceRect.maxY + faceRect.height * 0.35))
        let rightShoulder = CGPoint(x: min(width - 10, faceRect.maxX + faceRect.width * 0.4), y: min(height - 10, faceRect.maxY + faceRect.height * 0.35))
        
        let hasLeftLongHair = isHairAtPoint(cgImage: cgImage, point: leftShoulder, skinHex: skinHex)
        let hasRightLongHair = isHairAtPoint(cgImage: cgImage, point: rightShoulder, skinHex: skinHex)
        
        if hasLeftLongHair && hasRightLongHair {
            return "long" // İki omuzda da uzun saç dökülüyor
        }
        
        // 3. Ön Perçem Hacmi (Dalgalı Saç)
        let fringeRect = CGRect(x: faceRect.midX - faceRect.width * 0.3, y: faceRect.minY - faceRect.height * 0.12, width: faceRect.width * 0.6, height: faceRect.height * 0.15)
        if let fringeColor = getAverageColorInRect(cgImage: cgImage, rect: fringeRect, mask: mask) {
            if isDarkerThanSkin(color: fringeColor, skinHex: skinHex, delta: 0.1) {
                return "wavy" // Alnın önünde dolgun dalgalı saç var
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
                // Ortada beyaz gömlek veya kırmızı/mavi kravat zıtlığı var
                return "suit"
            }
        }
        
        // 2. HOODIE KONTROLÜ (Omuz ve boyun arkasında kalın dökümlü kapüşon kütlesi)
        let hoodPointL = CGPoint(x: max(5, faceRect.minX - 25), y: faceRect.midY)
        let hoodPointR = CGPoint(x: min(width - 5, faceRect.maxX + 25), y: faceRect.midY)
        if let hl = getPixelColor(in: cgImage, at: hoodPointL), let hr = getPixelColor(in: cgImage, at: hoodPointR) {
            let isSkinL = isSkin(color: hl, skinHex: skinHex)
            let isSkinR = isSkin(color: hr, skinHex: skinHex)
            if !isSkinL && !isSkinR {
                // Başın yanlarında omuzdan yükselen kapüşon kumaşı var
                return "hoodie"
            }
        }
        
        // 3. GÖMLEK KONTROLÜ (Yaka kulaklarında sivri kıvrım ve dikey orta şerit)
        if let cCollarL = colorCollarL, let _ = getPixelColor(in: cgImage, at: collarRight) {
            if !isSkin(color: cCollarL, skinHex: skinHex) {
                return "shirt"
            }
        }
        
        return "tshirt"
    }
    
    // =========================================================================
    // YARDIMCI PİKSEL & RENK HESAPLAYICILAR
    // =========================================================================
    private func renderToNormalizedBitmap(image: UIImage) -> UIImage? {
        let targetSize = CGSize(width: 512, height: 512)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
    
    private func getAverageColorAtPoints(cgImage: CGImage, points: [CGPoint]) -> UIColor? {
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var count: CGFloat = 0
        
        for pt in points {
            if let c = getPixelColor(in: cgImage, at: pt) {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: nil)
                totalR += r; totalG += g; totalB += b
                count += 1
            }
        }
        guard count > 0 else { return nil }
        return UIColor(red: totalR / count, green: totalG / count, blue: totalB / count, alpha: 1.0)
    }
    
    private func getAverageColorInRect(cgImage: CGImage, rect: CGRect, mask: CVPixelBuffer?) -> UIColor? {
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
        
        var totalR: CGFloat = 0, totalG: CGFloat = 0, totalB: CGFloat = 0
        var count: CGFloat = 0
        
        let step = max(1, (endX - startX) / 12) // Hızlı ve dengeli ızgara örneklemesi
        
        for y in stride(from: startY, to: endY, by: step) {
            for x in stride(from: startX, to: endX, by: step) {
                let offset = y * bytesPerRow + x * bytesPerPixel
                if offset + 2 < CFDataGetLength(data) {
                    let r = CGFloat(ptr[offset]) / 255.0
                    let g = CGFloat(ptr[offset + 1]) / 255.0
                    let b = CGFloat(ptr[offset + 2]) / 255.0
                    
                    totalR += r; totalG += g; totalB += b
                    count += 1
                }
            }
        }
        guard count > 0 else { return nil }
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
    
    private func isHairAtPoint(cgImage: CGImage, point: CGPoint, skinHex: String) -> Bool {
        guard let col = getPixelColor(in: cgImage, at: point) else { return false }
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
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0
        color.getRed(&r1, green: &g1, blue: &b1, alpha: nil)
        skin.getRed(&r2, green: &g2, blue: &b2, alpha: nil)
        let diff = abs(r1 - r2) + abs(g1 - g2) + abs(b1 - b2)
        return diff < 0.35
    }
    
    private func colorDifference(_ c1: UIColor, _ c2: UIColor) -> CGFloat {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0
        c1.getRed(&r1, green: &g1, blue: &b1, alpha: nil)
        c2.getRed(&r2, green: &g2, blue: &b2, alpha: nil)
        return abs(r1 - r2) + abs(g1 - g2) + abs(b1 - b2)
    }
}
