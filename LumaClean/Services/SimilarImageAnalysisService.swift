import Foundation
import ImageIO
import Vision

enum SimilarImageAnalysisService {
    private struct Candidate {
        let url: URL
        let feature: VNFeaturePrintObservation
    }

    static func similarImageGroups(
        in urls: [URL],
        limit: Int = 240,
        distanceThreshold: Float = 6
    ) async -> [[URL]] {
        await Task.detached(priority: .utility) {
            let supportedExtensions = Set(["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "webp"])
            let imageURLs = urls
                .filter { supportedExtensions.contains($0.pathExtension.lowercased()) }
                .prefix(limit)
            var candidates: [Candidate] = []

            for url in imageURLs {
                if Task.isCancelled { return [] }
                guard let image = thumbnail(at: url) else { continue }
                let request = VNGenerateImageFeaturePrintRequest()
                let handler = VNImageRequestHandler(cgImage: image)
                guard (try? handler.perform([request])) != nil,
                      let feature = request.results?.first as? VNFeaturePrintObservation else {
                    continue
                }
                candidates.append(Candidate(url: url, feature: feature))
            }

            var assigned = Set<Int>()
            var groups: [[URL]] = []
            for leftIndex in candidates.indices where !assigned.contains(leftIndex) {
                if Task.isCancelled { return [] }
                var cluster = [leftIndex]
                for rightIndex in candidates.indices
                    where rightIndex > leftIndex && !assigned.contains(rightIndex) {
                    var distance = Float.greatestFiniteMagnitude
                    guard (try? candidates[leftIndex].feature.computeDistance(
                        &distance,
                        to: candidates[rightIndex].feature
                    )) != nil else { continue }
                    if distance <= distanceThreshold {
                        cluster.append(rightIndex)
                    }
                }
                guard cluster.count > 1 else { continue }
                cluster.forEach { assigned.insert($0) }
                groups.append(cluster.map { candidates[$0].url })
            }
            return groups
        }.value
    }

    private static func thumbnail(at url: URL) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCache: false,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        guard let source = CGImageSourceCreateWithURL(
            url as CFURL,
            nil
        ) else {
            return nil
        }
        return CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        )
    }
}
