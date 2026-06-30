//
//  ContentView.swift
//  ProcessDisplayName Demo App
//
//  Created by Robbert Brandsma on 30/06/2026.
//

import AppKit
import ProcessDisplayName
import SwiftUI

struct ContentView: View {
    @State private var displayName = "ProcessDisplayName Demo App"
    @State private var displayNameStatus = "Set a display name, then check Activity Monitor."

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Process Display Name")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Choose the name this process asks macOS to show.")
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                TextField("Display name", text: $displayName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(applyDisplayName)

                Text(displayNameStatus)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                Button(action: applyDisplayName) {
                    Label("Set Display Name", systemImage: "tag")
                }
                .disabled(trimmedDisplayName.isEmpty)

                Button(action: openActivityMonitor) {
                    Label("Open Activity Monitor", systemImage: "chart.line.uptrend.xyaxis")
                }
            }

        }
        .frame(width: 420, alignment: .leading)
        .padding(24)
        .fixedSize(horizontal: true, vertical: true)
    }

    private var trimmedDisplayName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func applyDisplayName() {
        let requestedDisplayName = trimmedDisplayName
        guard !requestedDisplayName.isEmpty else {
            displayNameStatus = "Enter a display name before applying it."
            return
        }

        let didSetDisplayName = ProcessDisplayName.set(requestedDisplayName)
        displayNameStatus = didSetDisplayName
            ? "Requested display name: \(requestedDisplayName)"
            : "macOS did not accept the display-name request."
    }

    private func openActivityMonitor() {
        let activityMonitorURL = URL(
            fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"
        )
        _ = NSWorkspace.shared.open(activityMonitorURL)
    }
}

#Preview {
    ContentView()
}
