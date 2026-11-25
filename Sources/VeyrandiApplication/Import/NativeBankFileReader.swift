public import Foundation

public enum NativeBankFileReader {
    public static let maximumBytes = 32 * 1_024 * 1_024

    public static func read(
        _ data: Data, fileName: String, encoding: NativeTextEncoding? = nil
    ) throws -> NativeBankFileTable {
        guard data.count <= maximumBytes else { throw NativeBankFileError.unreadable }
        let url = URL(fileURLWithPath: fileName)
        let name = url.deletingPathExtension().lastPathComponent
        guard let format = NativeBankFileFormat(fileExtension: url.pathExtension) else {
            throw NativeBankFileError.unsupportedFormat
        }
        guard !data.isEmpty else { throw NativeBankFileError.empty }
        switch format {
        case .delimited: return try NativeDelimitedReader.read(data, name: name, encoding: encoding)
        case .xlsx: return try NativeXLSXReader.read(data)
        case .xls: return try NativeXLSReader.read(data)
        case .ofx: return try NativeOFXReader.read(data, name: name, encoding: encoding)
        case .qif: return try NativeQIFReader.read(data, name: name, encoding: encoding)
        }
    }
}
