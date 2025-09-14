//
//  BlinkToSwitchApp.swift
//  BlinkToSwitch
//
//  Created by Mekala Vamsi Krishna on 9/2/25.
//

import SwiftUI

@main
struct BlinkToSwitchApp: App {
    @StateObject private var detector = BlinkDetector()

    var body: some Scene {
        WindowGroup {
            Text("👀 Blink twice to switch apps (Cmd+Tab)")
                .padding()
        }
    }
}
