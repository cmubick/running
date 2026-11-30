//
//  RootView.swift
//  TimeToBanana
//
//  Three tabs (WEAR, PACE, JOURNAL) under a pixel tab bar, and the ME button at
//  the top of every screen.
//

import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "gallery") {
            ArtGallery()
        } else {
            tabs
        }
        #else
        tabs
        #endif
    }

    private var tabs: some View {
        @Bindable var model = model
        return VStack(spacing: 0) {
            Group {
                switch model.tab {
                case .wear: WearScreen()
                case .pace: PaceScreen()
                case .journal: JournalScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            PixelTabBar(selection: $model.tab)
        }
        .background(Palette.night.color.ignoresSafeArea())
        .sheet(isPresented: $model.showingMe) {
            MeScreen()
        }
    }
}

/// The screen's title in big pixel letters, with the ME button on the right.
struct ScreenHeader: View {
    let title: String
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack {
            PixelText(title, scale: 3, color: Palette.banana)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                model.feedback()
                model.showingMe = true
            } label: {
                PixelText("ME", scale: 2)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Me: your runner and settings")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

struct PixelTabBar: View {
    @Binding var selection: AppTab
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    guard selection != tab else { return }
                    Haptics.tick()
                    Sounds.shared.play(.tab)
                    selection = tab
                } label: {
                    VStack(spacing: 4) {
                        PixelImage(canvas: TabIcons.icon(for: tab, selected: selection == tab), scale: 3)
                        PixelText(tab.title, scale: 2, color: selection == tab ? Palette.banana : Palette.lightGrey,
                                  growsWithTextSize: false)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title.capitalized)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .background(Palette.panel.color.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Palette.black.color).frame(height: 3) }
    }
}
