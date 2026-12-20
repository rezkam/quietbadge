import CoreFoundation
import Foundation

let indicator = "com.apple.accessibility.AXVisualSupportAgent"

enum VisibilityError: Error {
    case unknownFormat, unavailable, writeFailed
}

func decode(_ data: Data) throws -> [Any] {
    guard let entries = try PropertyListSerialization.propertyList(from: data, format: nil) as? [Any],
          entries.count.isMultiple(of: 2) else { throw VisibilityError.unknownFormat }
    return entries
}

func encode(_ entries: [Any]) throws -> Data {
    try PropertyListSerialization.data(fromPropertyList: entries, format: .binary, options: 0)
}

func updated(_ data: Data, allowed: Bool) throws -> Data {
    var entries = try decode(data)
    let matches = stride(from: 0, to: entries.count, by: 2).filter { index in
        let key = entries[index] as? [String: Any]
        return (key?["bundle"] as? [String: String])?["_0"] == indicator
    }
    guard matches.count <= 1 else { throw VisibilityError.unknownFormat }
    guard let index = matches.first else {
        let key = ["bundle": ["_0": indicator]]
        entries.append(key)
        entries.append(["isAllowed": allowed, "location": key, "menuItemLocations": [key]])
        return try encode(entries)
    }
    guard var value = entries[index + 1] as? [String: Any],
          let existing = value["isAllowed"], CFGetTypeID(existing as CFTypeRef) == CFBooleanGetTypeID() else {
        throw VisibilityError.unknownFormat
    }
    value["isAllowed"] = allowed
    entries[index + 1] = value
    return try encode(entries)
}
