//
//  RequestBuilder.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import Foundation

class RequestBuilder {
    private var apiKey: String {
        // TODO: Replace with your actual OpenAI API key
        print("⚠️ OpenAI API key placeholder - add your actual key here before deployment ⚠️")
        return "YOUR_ACTUAL_OPENAI_KEY_HERE" // Replace this with your real API key
    }

    func buildRequest(prompt: String, url: URL?) -> URLRequest? {
        guard let apiUrl = url else { return nil }
        var request = URLRequest(url: apiUrl)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let systemMessage = ["role": "system", "content": "You are a helpful assistant that returns JSON only when requested."]
        let userMessage = ["role": "user", "content": prompt]

        let parameters: [String: Any] = [
            "model": "gpt-4-turbo",
            "messages": [systemMessage, userMessage],
            "temperature": 0.2,
            "max_tokens": 1500
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: parameters) else { return nil }
        request.httpBody = jsonData
        return request
    }
}
