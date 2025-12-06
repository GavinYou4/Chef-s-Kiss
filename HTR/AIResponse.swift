//
//  AIResponse.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//


struct AIResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [Choice]
}
