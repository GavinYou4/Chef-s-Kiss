//
//  AIService.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import Foundation

struct OpenAIErrorResponse: Codable {
    struct ErrorDetail: Codable {
        let message: String?
        // other fields ignored
    }
    let error: ErrorDetail?
}

class AIService {
    private let networkManager = NetworkManager()
    private let requestBuilder = RequestBuilder()
    private let errorMessage = "Error: Unable to process the request."
    private let url = URL(string: "https://api.openai.com/v1/chat/completions")

    func getAIResponse(prompt: String) async -> String {
        guard let request = requestBuilder.buildRequest(prompt: prompt, url: url) else {
            print("[Error] Failed to build request.")
            return errorMessage
        }

        do {
            let data = try await networkManager.sendRequest(request)
            return decodeResponse(data)
        } catch let netErr as NetworkError {
            switch netErr {
            case .httpError(let status, let body):
                print("[NetworkError] HTTP \(status): \(body)")
                // try to decode error from body
                if let bodyData = body.data(using: .utf8), let openaiErr = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: bodyData), let msg = openaiErr.error?.message {
                    return "Error: HTTP \(status) - \(msg)"
                }
                return "Error: HTTP \(status) - \(body)"
            }
        } catch {
            print("[Error] Network request failed: \(error.localizedDescription)")
            return errorMessage
        }
    }

    // Fetch the raw AI response, attempt to decode a WeekPlan from it, and optionally save the decoded WeekPlan into the provided PlanStore.
    // Returns the raw string response.
    func getAIWeekPlan(prompt: String, saveTo planStore: PlanStore? = nil) async -> String {
        let raw = await getAIResponse(prompt: prompt)

        // Try to extract JSON substring and decode WeekPlan
        do {
            let json = try extractJSON(from: raw)
            let week = try WeekPlan.from(jsonString: json)
            // save to store on main actor if provided
            if let store = planStore {
                await MainActor.run {
                    store.save(plan: week)
                    print("[AIService] Decoded WeekPlan and saved to PlanStore (\(week.plan.count) days)")
                }
            }
        } catch {
            // Not fatal — we still return raw
            print("[AIService] Could not decode WeekPlan from AI response: \(error)")
        }

        return raw
    }

    // Small brace-balanced JSON extractor reused by the service
    private func extractJSON(from text: String) throws -> String {
        // Fast path: if the raw text is valid WeekPlan JSON, return it
        if let data = text.data(using: .utf8), (try? JSONDecoder().decode(WeekPlan.self, from: data)) != nil {
            return text
        }

        var startIndices: [String.Index] = []
        var idx = text.startIndex
        while idx < text.endIndex {
            if text[idx] == "{" { startIndices.append(idx) }
            idx = text.index(after: idx)
        }

        for start in startIndices {
            var depth = 0
            var j = start
            while j < text.endIndex {
                let ch = text[j]
                if ch == "{" { depth += 1 }
                else if ch == "}" {
                    depth -= 1
                    if depth == 0 {
                        let candidate = String(text[start...j])
                        if let data = candidate.data(using: .utf8), (try? JSONDecoder().decode(WeekPlan.self, from: data)) != nil {
                            return candidate
                        }
                    }
                }
                j = text.index(after: j)
            }
        }

        // fallback: first .. last braces
        guard let first = text.firstIndex(of: "{") else { throw NSError(domain: "JSONError", code: 1, userInfo: [NSLocalizedDescriptionKey: "No JSON object found"]) }
        guard let last = text.lastIndex(of: "}") else { throw NSError(domain: "JSONError", code: 2, userInfo: [NSLocalizedDescriptionKey: "No JSON object end found"]) }
        return String(text[first...last])
    }

    private func decodeResponse(_ data: Data) -> String {
        // Try standard response
        do {
            let aiResponse = try JSONDecoder().decode(AIResponse.self, from: data)
            if let content = aiResponse.choices.first?.message.content {
                return content
            }
        } catch {
            // try to decode an error body as JSON
            if let openaiErr = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data), let msg = openaiErr.error?.message {
                print("[Error] OpenAI returned error: \(msg)")
                return "Error: \(msg)"
            }
            if let body = String(data: data, encoding: .utf8) {
                print("[Error] Decoding AIResponse failed: \(error.localizedDescription). Raw body: \(body)")
                return body
            }
            return errorMessage
        }

        return errorMessage
    }
}
