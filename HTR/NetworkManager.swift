//
//  NetworkManager.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import Foundation

enum NetworkError: Error {
    case httpError(statusCode: Int, body: String)
}

class NetworkManager {
    func sendRequest(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse {
            if !(200...299).contains(http.statusCode) {
                let body = String(data: data, encoding: .utf8) ?? "(no body)"
                throw NetworkError.httpError(statusCode: http.statusCode, body: body)
            }
        }
        return data
    }
}
