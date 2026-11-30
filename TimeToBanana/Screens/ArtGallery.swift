//
//  ArtGallery.swift
//  TimeToBanana
//
//  Debug only: every picture in the app on one scrolling page, for checking
//  art. Launch with `-gallery YES`; add `-gallerySkip N` to start N sections in.
//

#if DEBUG
import SwiftUI

struct ArtGallery: View {
    private let outfits: [Outfit] = [
        Outfit(head: .visor, top: .singlet, jacket: .none, hands: .none, bottoms: .shorts, extras: [.sunglasses]),
        Outfit(head: .cap, top: .shortSleeve, jacket: .none, hands: .none, bottoms: .shorts),
        Outfit(head: .headband, top: .longSleeve, jacket: .none, hands: .lightGloves, bottoms: .tights),
        Outfit(head: .beanie, top: .longSleeve, jacket: .light, hands: .lightGloves, bottoms: .pants),
        Outfit(head: .beanie, top: .longSleeveBase, jacket: .insulated, hands: .mittens, bottoms: .tightsWindPants,
               neck: .gaiter, socks: .wool),
        Outfit(head: .cap, top: .shortSleeve, jacket: .rain, hands: .none, bottoms: .capris),
        Outfit(head: .none, top: .longSleeve, jacket: .vest, hands: .none, bottoms: .tights, extras: [.reflective]),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                let skip = UserDefaults.standard.integer(forKey: "gallerySkip")
                if skip < 1 { runners }
                if skip < 2 { dogs }
                GalleryExtras()
            }
            .padding(16)
        }
        .background(Palette.night.color.ignoresSafeArea())
    }

    @ViewBuilder private var runners: some View {
                PixelText("RUNNERS", scale: 2, color: Palette.banana)
                ForEach(Array(RunnerLook.presets.enumerated()), id: \.offset) { index, look in
                    ScrollView(.horizontal) {
                        HStack(alignment: .bottom, spacing: 8) {
                            ForEach(Array(outfits.enumerated()), id: \.offset) { item, outfit in
                                PixelImage(canvas: RunnerArt.canvas(look: look, outfit: outfit,
                                                                    pose: [.stand, .jogLeft, .jogRight][item % 3],
                                                                    frame: item, mood: item == 0 ? .hot : .fine,
                                                                    bib: item == 1), scale: 3)
                            }
                        }
                    }
                }
    }

    @ViewBuilder private var dogs: some View {
                PixelText("DOGS", scale: 2, color: Palette.banana)
                ForEach(DogBreed.allCases, id: \.self) { dog in
                    HStack(spacing: 8) {
                        PixelImage(canvas: DogArt.canvas(dog, bandana: .red), scale: 3)
                        PixelImage(canvas: DogArt.canvas(dog, bandana: .blue, gear: .coat, frame: 1), scale: 3)
                        PixelImage(canvas: DogArt.canvas(dog, bandana: .green, gear: .raincoat), scale: 3)
                        PixelText(dog.name, scale: 1)
                    }
                }
    }
}
#endif
