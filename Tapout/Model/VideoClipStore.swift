import AVFoundation
import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// The one Video Check clip, kept in Tapout's own storage (never the photo library, never online). A new clip
/// replaces the old file. Clips over 2 minutes are cut to their first 2 minutes.
struct VideoClipStore {
    enum ClipError: Error, Equatable {
        case tooLarge, tooShort, unreadable, couldNotCut
    }

    /// Where the clip lives; tests pass a temporary folder.
    let folder: URL

    static var live: VideoClipStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return VideoClipStore(folder: base.appendingPathComponent("VideoCheck", isDirectory: true))
    }

    func url(for file: String) -> URL { folder.appendingPathComponent(file) }

    /// Copies the picked movie in, cuts it if needed, removes the old clip, and returns its file name and length.
    func importClip(from source: URL, replacing old: String?) async throws -> (file: String, length: TimeInterval) {
        let size = (try? source.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size <= VideoCheckSettings.largestClipBytes else { throw ClipError.tooLarge }
        let asset = AVURLAsset(url: source)
        guard let duration = try? await asset.load(.duration), duration.isNumeric else { throw ClipError.unreadable }
        let length = duration.seconds
        guard !VideoCheckRules.isTooShort(length) else { throw ClipError.tooShort }
        try prepareFolder()
        let file = "clip-\(UUID().uuidString).mp4"
        let destination = url(for: file)
        if VideoCheckRules.needsTrim(length) {
            try await cut(asset, to: destination)
        } else {
            try FileManager.default.copyItem(at: source, to: destination)
        }
        try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                               ofItemAtPath: destination.path)
        if let old { remove(old) }
        return (file, min(length, VideoCheckSettings.longestClip))
    }

    func remove(_ file: String) {
        try? FileManager.default.removeItem(at: url(for: file))
    }

    private func prepareFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = folder
        try? folder.setResourceValues(values)
    }

    private func cut(_ asset: AVURLAsset, to destination: URL) async throws {
        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            throw ClipError.couldNotCut
        }
        export.outputURL = destination
        export.outputFileType = .mp4
        export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: VideoCheckSettings.longestClip,
                                                                       preferredTimescale: 600))
        await export.export()
        guard export.status == .completed else { throw ClipError.couldNotCut }
    }
}

/// A movie from the photo picker, received as a temporary file.
struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent(
                "picked-\(UUID().uuidString).\(received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}
