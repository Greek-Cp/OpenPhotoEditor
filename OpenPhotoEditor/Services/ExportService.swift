import AppKit
import UniformTypeIdentifiers

final class ExportService {

    enum Format: String, CaseIterable, Identifiable {
        case png, jpg
        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .png: return "PNG"
            case .jpg: return "JPEG"
            }
        }

        var contentType: UTType {
            switch self {
            case .png: return .png
            case .jpg: return .jpeg
            }
        }

        var fileExtension: String { rawValue }
    }

    enum ExportError: Error {
        case missingRepresentation
        case encodingFailed
        case writeFailed(underlying: Error)
    }

    /// Write `image` to `url` using the requested format.
    func export(
        image: NSImage,
        to url: URL,
        format: Format,
        jpegQuality: Double = 0.92
    ) throws {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else {
            throw ExportError.missingRepresentation
        }

        let properties: [NSBitmapImageRep.PropertyKey: Any]
        let fileType: NSBitmapImageRep.FileType
        switch format {
        case .png:
            fileType = .png
            properties = [:]
        case .jpg:
            fileType = .jpeg
            properties = [.compressionFactor: NSNumber(value: jpegQuality)]
        }

        guard let data = bitmap.representation(using: fileType, properties: properties) else {
            throw ExportError.encodingFailed
        }

        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw ExportError.writeFailed(underlying: error)
        }
    }

    /// Present a save panel and, on success, write the image.
    @MainActor
    func runExportPanel(
        image: NSImage,
        suggestedName: String = "Untitled",
        initialFormat: Format = .png,
        initialDirectory: URL? = nil,
        onFinish: ((Result<URL, Error>) -> Void)? = nil
    ) {
        let panel = NSSavePanel()
        panel.title = "Export Image"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowedContentTypes = [initialFormat.contentType]
        panel.nameFieldStringValue = "\(suggestedName).\(initialFormat.fileExtension)"
        if let dir = initialDirectory {
            panel.directoryURL = dir
        }

        panel.begin { response in
            guard response == .OK, let url = panel.url else {
                onFinish?(.failure(CocoaError(.userCancelled)))
                return
            }
            let format: Format = {
                let ext = url.pathExtension.lowercased()
                return Format(rawValue: ext) ?? initialFormat
            }()
            do {
                try self.export(image: image, to: url, format: format)
                onFinish?(.success(url))
            } catch {
                onFinish?(.failure(error))
            }
        }
    }
}
