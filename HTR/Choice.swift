//
//  Choice.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//


struct Choice: Codable {
    let index: Int
    let message: Message
    let finish_reason: String?
}

struct Message: Codable {
    let role: String
    let content: String
}
