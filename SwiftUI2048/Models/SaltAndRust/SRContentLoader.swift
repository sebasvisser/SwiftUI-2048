//
//  SRContentLoader.swift
//  SwiftUI2048
//
//  Salt and Rust — loads the content bundle. Content is data, never Swift, so
//  a line of dialogue can change without a recompile.
//

import Foundation

enum SRContentLoader {

    enum LoadError: Error, CustomStringConvertible {
        case missingFile
        case decodingFailed(String)

        var description: String {
            switch self {
            case .missingFile:
                return "content.json is missing from the app bundle."
            case .decodingFailed(let detail):
                return "content.json could not be read: \(detail)"
            }
        }
    }

    static func load(from bundle: Bundle = .main,
                     resource: String = "salt_and_rust_content") throws -> SRContent {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw LoadError.missingFile
        }
        return try load(contentsOf: url)
    }

    static func load(contentsOf url: URL) throws -> SRContent {
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(SRContent.self, from: data)
        } catch let error as DecodingError {
            throw LoadError.decodingFailed(String(describing: error))
        } catch {
            throw LoadError.decodingFailed(error.localizedDescription)
        }
    }
}
