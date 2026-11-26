import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeRestoreStagingDisk {
    private static let proofFilename = ".restore-reservation.json"
    private static let ownedFilenames = Set(
        [proofFilename, NativeLocalBookStore.importedSourcesFilename]
            + NativeLocalBookStore.restored.flatMap { store in
                NativeLocalBookStore.files(of: URL(fileURLWithPath: store.rawValue)).map(\.lastPathComponent)
            })
    static func prepare(directory: URL, binding: Data) throws {
        if FileManager.default.fileExists(atPath: directory.path) {
            try requireDirectory(directory)
            let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            if !files.isEmpty {
                try requireOwned(directory: directory, binding: binding)
                try FileManager.default.removeItem(at: directory)
            }
        }
        if !FileManager.default.fileExists(atPath: directory.path) {
            try NativeBookDirectory.create(directory, withParents: false)
        }
        let proof = directory.appending(path: proofFilename)
        try binding.write(to: proof, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: proof.path)
    }
    static func remove(directory: URL, binding: Data) throws {
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try requireDirectory(directory)
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        if !files.isEmpty { try requireOwned(directory: directory, binding: binding) }
        try FileManager.default.removeItem(at: directory)
    }
    private static func requireDirectory(_ directory: URL) throws {
        let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink == false,
            directory.standardizedFileURL == directory.resolvingSymlinksInPath()
        else { throw DomainValidationError.conflict }
    }
    private static func requireOwned(directory: URL, binding: Data) throws {
        let files = try FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard files.allSatisfy({ ownedFilenames.contains($0.lastPathComponent) }) else {
            throw DomainValidationError.conflict
        }
        for file in files {
            if file.lastPathComponent == NativeLocalBookStore.attachments.rawValue {
                try requireDirectory(file)
                continue
            }
            let values = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            guard values.isRegularFile == true, values.isSymbolicLink == false else {
                throw DomainValidationError.conflict
            }
        }
        let proof = directory.appending(path: proofFilename)
        let size = try proof.resourceValues(forKeys: [.fileSizeKey]).fileSize
        guard let size, size <= 64 * 1024, try Data(contentsOf: proof) == binding else {
            throw DomainValidationError.conflict
        }
    }
}
