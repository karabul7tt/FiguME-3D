import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

class ImageProcessor {
    static let shared = ImageProcessor()
    
    private let context = CIContext()
    
    // 1. Arka Planı Temizleme (Apple Vision AI Subject Lifting)
    func removeBackground(from image: UIImage, completion: @escaping (UIImage?) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(image)
            return
        }
        
        // iOS 17+ Yerel Vision Foreground Mask
        if #available(iOS 17.0, *) {
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                    guard let result = request.results?.first else {
                        DispatchQueue.main.async { completion(image) }
                        return
                    }
                    
                    let maskPixelBuffer = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
                    let maskCI = CIImage(cvPixelBuffer: maskPixelBuffer)
                    let originalCI = CIImage(cgImage: cgImage)
                    
                    // Maskeyi uygula
                    let filter = CIFilter.blendWithMask()
                    filter.inputImage = originalCI
                    filter.backgroundImage = CIImage.empty()
                    filter.maskImage = maskCI
                    
                    if let outputCI = filter.outputImage,
                       let finalCG = self.context.createCGImage(outputCI, from: outputCI.extent) {
                        let finalImage = UIImage(cgImage: finalCG)
                        DispatchQueue.main.async { completion(finalImage) }
                        return
                    }
                } catch {
                    print("Vision mask error: \(error)")
                }
                
                DispatchQueue.main.async { completion(self.applyFallbackMask(to: image)) }
            }
        } else {
            // iOS 16 Fallback
            DispatchQueue.global(qos: .userInitiated).async {
                let processed = self.applyFallbackMask(to: image)
                DispatchQueue.main.async { completion(processed) }
            }
        }
    }
    
    // 2. 3D Pixar Tarzı Efekt & Renk Şekillendirme
    func applyPixar3DStyling(to image: UIImage) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }
        
        // A) Canlı Pixar Renk Doygunluğu (Vibrance & Saturation)
        let colorControls = CIFilter.colorControls()
        colorControls.inputImage = ciImage
        colorControls.saturation = 1.35 // Canlı animasyon renkleri
        colorControls.contrast = 1.12
        colorControls.brightness = 0.05
        
        guard let step1 = colorControls.outputImage else { return image }
        
        // B) 3D Parlaklık & Pürüzsüzlük (Subsurface Scattering Efekti)
        let bloom = CIFilter.bloom()
        bloom.inputImage = step1
        bloom.intensity = 0.45
        bloom.radius = 8.0
        
        guard let step2 = bloom.outputImage else { return image }
        
        // C) Keskinlik (3D Render Detayı)
        let sharpen = CIFilter.sharpenLuminance()
        sharpen.inputImage = step2
        sharpen.sharpness = 0.8
        
        guard let finalCI = sharpen.outputImage,
              let finalCG = context.createCGImage(finalCI, from: finalCI.extent) else {
            return image
        }
        
        return UIImage(cgImage: finalCG)
    }
    
    // Fallback Mask (Dış kenar temizleme)
    private func applyFallbackMask(to image: UIImage) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        let rect = CGRect(origin: .zero, size: image.size)
        
        // Yuvarlatılmış şık avatar kesimi
        let path = UIBezierPath(roundedRect: rect, cornerRadius: image.size.width * 0.15)
        path.addClip()
        image.draw(in: rect)
        
        let result = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return result ?? image
    }
}
