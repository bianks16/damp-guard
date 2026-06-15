import UIKit

/// Stores photos as JPEGs in a dedicated Documents subfolder, keyed by a string id.
final class PhotoStore {
    static let shared = PhotoStore()

    private let folderName = "DampPhotos"
    private var cache = NSCache<NSString, UIImage>()

    private var folderURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(folderName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: base.path) {
            try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        }
        return base
    }

    private func url(for id: String) -> URL {
        folderURL.appendingPathComponent("\(id).jpg")
    }

    /// Save an image and return its generated id, or nil on failure.
    @discardableResult
    func save(_ image: UIImage) -> String? {
        let id = UUID().uuidString
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        do {
            try data.write(to: url(for: id), options: [.atomic])
            cache.setObject(image, forKey: id as NSString)
            return id
        } catch {
            return nil
        }
    }

    func load(_ id: String?) -> UIImage? {
        guard let id = id else { return nil }
        if let cached = cache.object(forKey: id as NSString) { return cached }
        guard let img = UIImage(contentsOfFile: url(for: id).path) else { return nil }
        cache.setObject(img, forKey: id as NSString)
        return img
    }

    func delete(_ id: String?) {
        guard let id = id else { return }
        cache.removeObject(forKey: id as NSString)
        try? FileManager.default.removeItem(at: url(for: id))
    }
}
