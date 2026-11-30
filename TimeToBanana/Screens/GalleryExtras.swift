//
//  GalleryExtras.swift
//  TimeToBanana
//
//  More of the debug art gallery: clothing icons, skies and small icons.
//

#if DEBUG
import SwiftUI

struct GalleryExtras: View {
    private let look = RunnerLook.presets[1]
    private let items: [OutfitLineItem] =
        HeadItem.allCases.dropFirst().map { .head($0) } + TopItem.allCases.map { .top($0) }
        + JacketItem.allCases.dropFirst().map { .jacket($0) } + HandsItem.allCases.dropFirst().map { .hands($0) }
        + BottomsItem.allCases.map { .bottoms($0) } + [.neck(.gaiter), .socks(.regular), .socks(.wool)]
        + ExtraItem.allCases.map { .extra($0) }

    private let skies: [SkyLook] = [
        SkyLook(), SkyLook(cover: .partly), SkyLook(cover: .cloudy, falling: .rain, windy: true),
        SkyLook(cover: .cloudy, falling: .snow), SkyLook(cover: .fog), SkyLook(night: true),
        SkyLook(cover: .partly, night: true, windy: true), SkyLook(cover: .cloudy, falling: .rain, night: true),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PixelText("SIDE VIEW", scale: 2, color: Palette.banana)
            HStack(spacing: 4) {
                ForEach(0..<RunnerSideArt.frames, id: \.self) { frame in
                    PixelImage(canvas: RunnerSideArt.canvas(look: RunnerLook.presets[frame % 6],
                                                            outfit: Outfit(head: [.cap, .beanie, .visor, .none, .headband, .cap][frame],
                                                                           top: .longSleeve, jacket: frame > 2 ? .light : .none,
                                                                           bottoms: frame % 2 == 0 ? .shorts : .tights),
                                                            frame: frame), scale: 3)
                }
            }
            HStack(spacing: 4) {
                ForEach(0..<RunnerSideArt.frames, id: \.self) { frame in
                    PixelImage(canvas: RunnerSideArt.canvas(look: RunnerLook.presets[1], outfit: Outfit(), frame: frame), scale: 3)
                }
            }
            PixelText("CLOTHES", scale: 2, color: Palette.banana)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(40)), count: 8), spacing: 8) {
                ForEach(items, id: \.self) { item in
                    PixelImage(canvas: ClothingIcons.icon(for: item, look: look), scale: 3)
                }
            }
            PixelText("SKIES", scale: 2, color: Palette.banana)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(170)), count: 2), spacing: 8) {
                ForEach(Array(skies.enumerated()), id: \.offset) { _, sky in
                    PixelImage(canvas: SkyArt.canvas(sky, width: 80, height: 48, frame: 3), scale: 2)
                }
            }
            PixelText("ICONS", scale: 2, color: Palette.banana)
            HStack(spacing: 8) {
                ForEach(Array([MiscArt.temperature, MiscArt.feelsLike, MiscArt.wind, MiscArt.rainDrop, MiscArt.dark,
                               MiscArt.sunny, MiscArt.pin, MiscArt.clock].enumerated()), id: \.offset) { _, rows in
                    PixelImage(canvas: MiscArt.icon(rows), scale: 3)
                }
            }
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<5, id: \.self) { PixelImage(canvas: MiscArt.face($0), scale: 3) }
                PixelImage(canvas: MiscArt.trophyCanvas(), scale: 3)
                PixelImage(canvas: MiscArt.thermometer(level: 0.6), scale: 3)
                PixelImage(canvas: LogoArt.plainBanana(), scale: 2)
            }
        }
    }
}
#endif
