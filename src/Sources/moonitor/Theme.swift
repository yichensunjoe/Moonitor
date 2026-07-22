import SwiftUI

struct Theme: Identifiable, Hashable {
    let id: String
    let name: String
    let accent: Color
    let secondary: Color
}

/// codexU-parity palettes: 默认 / 青花瓷 / 故宫红 / 千里江山 / 敦煌飞天 / 兰亭晨曦.
enum Themes {
    static let all: [Theme] = [
        Theme(id: "default",   name: "默认",     accent: .blue, secondary: .purple),
        Theme(id: "qinghuaci", name: "青花瓷",   accent: Color(red: 0.13, green: 0.35, blue: 0.55), secondary: Color(red: 0.40, green: 0.65, blue: 0.80)),
        Theme(id: "gugong",    name: "故宫红",   accent: Color(red: 0.62, green: 0.12, blue: 0.12), secondary: Color(red: 0.85, green: 0.70, blue: 0.30)),
        Theme(id: "qianli",    name: "千里江山", accent: Color(red: 0.10, green: 0.45, blue: 0.40), secondary: Color(red: 0.30, green: 0.60, blue: 0.55)),
        Theme(id: "dunhuang",  name: "敦煌飞天", accent: Color(red: 0.75, green: 0.45, blue: 0.15), secondary: Color(red: 0.60, green: 0.20, blue: 0.25)),
        Theme(id: "lanting",   name: "兰亭晨曦", accent: Color(red: 0.20, green: 0.30, blue: 0.25), secondary: Color(red: 0.60, green: 0.55, blue: 0.40))
    ]

    static func resolve(_ id: String) -> Theme {
        all.first { $0.id == id } ?? all[0]
    }
}
