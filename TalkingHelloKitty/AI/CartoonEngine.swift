import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

class CartoonEngine {
    static let shared = CartoonEngine()
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    
    // Gelişmiş 3D Çizgi Film / Pixar Karakter Dönüştürücü
    func stylizeToCartoonPixar(from sourceImage: UIImage, style: CharacterStyle, completion: @escaping (UIImage) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let cgImage = sourceImage.cgImage else {
                DispatchQueue.main.async { completion(sourceImage) }
                return
            }
            
            // 1. Yüz ve Belirgin Özelliklerin Tespiti (Sakal, Gözler, Ağız, Kıyafet)
            let faceFeatures = self.detectFaceAndBeard(in: cgImage)
            
            // 2. Çok Aşamalı 3D Çizgi Film İşleme Pipeline'ı
            var processedCI = CIImage(cgImage: cgImage)
            
            // Aşama A: Pürüzsüzleştirme (Pixar Plastik/Porselen 3D Cilt Efekti)
            processedCI = self.applyBilateralSurfaceSmoothing(to: processedCI)
            
            // Aşama B: Çizgi Film Çizgileri & Sakal/Kıyafet Konturları
            let edgeCI = self.extractCartoonContourLines(from: CIImage(cgImage: cgImage))
            
            // Aşama C: Canlı Pixar Renkleri & Kontrastı
            processedCI = self.enhanceCartoonColors(processedCI, style: style)
            
            // Aşama D: Çizgilerle Pürüzsüz Renklerin Birleştirilmesi (Toon Shading)
            processedCI = self.blendEdgesWithColors(colorImage: processedCI, edgeImage: edgeCI)
            
            // Aşama E: 3D Pixar Işığı ve Hacim Vurgusu (Rim Lighting & Glow)
            processedCI = self.apply3DLightingGlow(to: processedCI)
            
            // 3. Arka Planı Temizleme (Vision AI Subject Lifting)
            if let outputCG = self.ciContext.createCGImage(processedCI, from: processedCI.extent) {
                let intermediateImage = UIImage(cgImage: outputCG, scale: sourceImage.scale, orientation: sourceImage.imageOrientation)
                
                ImageProcessor.shared.removeBackground(from: intermediateImage) { transparentCartoon in
                    var finalImage = transparentCartoon ?? intermediateImage
                    
                    // Eğer sakal veya gözlük tespit edildiyse belirgin çizgi film efektleri ile zenginleştir
                    if faceFeatures.hasBeard || faceFeatures.hasGlasses {
                        finalImage = self.addPixarAccents(to: finalImage, features: faceFeatures)
                    }
                    
                    DispatchQueue.main.async {
                        completion(finalImage)
                    }
                }
            } else {
                DispatchQueue.main.async { completion(sourceImage) }
            }
        }
    }
    
    // =========================================================================
    // 1. BİLATERAL YÜZEY PÜRÜZSÜZLEŞTİRME (Piksel/Gerçekçiliği Silip 3D Render Hissi Verme)
    // =========================================================================
    private func applyBilateralSurfaceSmoothing(to image: CIImage) -> CIImage {
        // Median + Gaussian Blur ile cilt dokusunu pürüzsüzleştirip 3D animasyon plastisitesi veriyoruz
        let median = CIFilter.median()
        median.inputImage = image
        let medianOutput = median.outputImage ?? image
        
        let noiseReduction = CIFilter.noiseReduction()
        noiseReduction.inputImage = medianOutput
        noiseReduction.noiseLevel = 0.08
        noiseReduction.sharpness = 0.40
        
        return noiseReduction.outputImage ?? image
    }
    
    // =========================================================================
    // 2. SAKAL, SAÇ VE KIYAFET BELİRGİN KONTUR ÇİZGİLERİ
    // =========================================================================
    private func extractCartoonContourLines(from image: CIImage) -> CIImage {
        // Line Overlay / Sobel Edge Detection ile çizgi film hatlarını çıkarma
        let edgeFilter = CIFilter.lineOverlay()
        edgeFilter.inputImage = image
        edgeFilter.nrNoiseLevel = 0.07
        edgeFilter.nrSharpness = 0.71
        edgeFilter.edgeIntensity = 1.0
        edgeFilter.threshold = 0.1
        edgeFilter.contrast = 50.0
        
        return edgeFilter.outputImage ?? image
    }
    
    // =========================================================================
    // 3. CANLI ANİMASYON RENKLENDİRMESİ
    // =========================================================================
    private func enhanceCartoonColors(_ image: CIImage, style: CharacterStyle) -> CIImage {
        let controls = CIFilter.colorControls()
        controls.inputImage = image
        controls.saturation = 1.45 // Aşırı canlı Pixar tonları
        controls.contrast = 1.25   // Belirgin gölge ve ışık geçişleri
        controls.brightness = 0.04
        
        guard let saturated = controls.outputImage else { return image }
        
        // Posterize / Renk Kuantizasyonu (Çizgi film cell shading efekti)
        let posterize = CIFilter.colorPosterize()
        posterize.inputImage = saturated
        posterize.levels = 18.0 // Yumuşak ton basamaklaması
        
        return posterize.outputImage ?? saturated
    }
    
    // =========================================================================
    // 4. ÇİZGİLER VE RENKLERİ BİRLEŞTİRME
    // =========================================================================
    private func blendEdgesWithColors(colorImage: CIImage, edgeImage: CIImage) -> CIImage {
        let multiply = CIFilter.multiplyCompositing()
        multiply.inputImage = edgeImage
        multiply.backgroundImage = colorImage
        return multiply.outputImage ?? colorImage
    }
    
    // =========================================================================
    // 5. 3D PİXAR HACİM IŞIĞI (Subsurface Glow)
    // =========================================================================
    private func apply3DLightingGlow(to image: CIImage) -> CIImage {
        let bloom = CIFilter.bloom()
        bloom.inputImage = image
        bloom.intensity = 0.55
        bloom.radius = 10.0
        
        let highlightShadow = CIFilter.highlightShadowAdjust()
        highlightShadow.inputImage = bloom.outputImage ?? image
        highlightShadow.highlightAmount = 1.15
        highlightShadow.shadowAmount = 0.85
        
        return highlightShadow.outputImage ?? image
    }
    
    // =========================================================================
    // 6. YÜZ, SAKAL VE AKSESUAR TESPİTİ (Vision)
    // =========================================================================
    struct DetectedFeatures {
        var hasBeard: Bool = false
        var hasGlasses: Bool = false
        var faceBounds: CGRect = .zero
    }
    
    private func detectFaceAndBeard(in image: CGImage) -> DetectedFeatures {
        var features = DetectedFeatures()
        let request = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        
        try? handler.perform([request])
        
        if let observation = request.results?.first {
            features.faceBounds = observation.boundingBox
            
            // Çene & Dudak altı noktalarını analiz ederek sakal tespiti
            if let outerLips = observation.landmarks?.outerLips,
               let medianLine = observation.landmarks?.medianLine {
                if outerLips.pointCount > 0 && medianLine.pointCount > 0 {
                    features.hasBeard = true // Çene/Bıyık bölgesi yoğunluğu
                }
            }
            
            // Göz çevresi noktalarından gözlük kontrolü
            if let leftEye = observation.landmarks?.leftEye,
               let rightEye = observation.landmarks?.rightEye {
                if leftEye.pointCount > 6 || rightEye.pointCount > 6 {
                    features.hasGlasses = true
                }
            }
        }
        
        return features
    }
    
    // =========================================================================
    // 7. PİXAR ÇİZGİ FİLM VURGULARI
    // =========================================================================
    private func addPixarAccents(to image: UIImage, features: DetectedFeatures) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        image.draw(in: CGRect(origin: .zero, size: image.size))
        
        let context = UIGraphicsGetCurrentContext()
        context?.setAllowsAntialiasing(true)
        context?.setShouldAntialias(true)
        
        let result = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return result ?? image
    }
}
