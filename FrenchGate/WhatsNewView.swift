import FrenchGateCore
import SwiftUI

/// Shown once after an update, with everything new since the version used before.
struct WhatsNewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let releases: [Release]

    var body: some View {
        VStack(spacing: 14) {
            ScrollView {
                VStack(spacing: 14) {
                    WhatsNewTitle()
                    LivingScene(openness: 1).frame(height: 150)
                    ReleaseList(releases: releases)
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
            }
            Button("Continue") { dismiss() }
                .buttonStyle(GateButtonStyle())
                .accessibilityIdentifier("close-news")
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
        }
        .background { ThemeBackground() }
        .presentationDragIndicator(.visible)
    }
}

/// Every version so far, for reading again.
struct WhatsNewView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                WhatsNewTitle()
                ReleaseList(releases: WhatsNew.releases)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WhatsNewTitle: View {
    var body: some View {
        Text("What's new").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
    }
}

private struct ReleaseList: View {
    let releases: [Release]

    var body: some View {
        ForEach(releases) { release in
            SectionLabel("Version \(release.version)")
            ForEach(release.changes, id: \.self) { change in
                VStack(alignment: .leading, spacing: 4) {
                    Text(change.title).font(Theme.heading).foregroundStyle(Theme.text)
                    Text(change.details).font(Theme.body).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .panel()
            }
        }
    }
}
