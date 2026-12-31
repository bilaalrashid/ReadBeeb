//
//  StoryView.swift
//  ReadBeeb
//
//  Created by Bilaal Rashid on 15/10/2023.
//

import SwiftUI
import Kingfisher
import Network
import LazyPager
import BbcNews

/// A view that displays the whole contents of a story page.
struct StoryView: View {
    /// The data representing the story page.
    let data: FDData

    /// A destination that the story can link to e.g. a discovery page or another story.
    @State private var destination: FDLinkDestination?

    /// An image being shown to the user in a detail view.
    @State private var detailImageToShow: FDImage?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    @State private var bars = StoryBarVisibility()
    @State private var pastStart = false

    private struct ScrollPosition: Equatable {
        let offset: CGFloat
        let limit: CGFloat
    }

    private var rows: some View {
        ForEach(Array(self.data.items.enumerated()), id: \.offset) { index, item in
            Group {
                switch item {
                case .media(let item):
                    MediaView(media: item)
                        .modify {
                            if index == 0 {
                                $0.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                            } else {
                                $0
                            }
                        }
                case .imageContainer(let item):
                    ImageContainer(imageContainer: item)
                        .modify {
                            if index == 0 {
                                $0.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                            } else {
                                $0
                            }
                        }
                        .onTapGesture {
                            self.detailImageToShow = item.image
                        }
                case .image(let item):
                    ImageView(image: item)
                        .modify {
                            if index == 0 {
                                $0.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                            } else {
                                $0
                            }
                        }
                        .onTapGesture {
                            self.detailImageToShow = item
                        }
                case .headline(let item):
                    Headline(headline: item, destination: self.$destination)
                case .byline(let item):
                    Byline(byline: item)
                case .textContainer(let item):
                    TextContainer(container: item, destination: self.$destination)
                case .sectionHeader(let item):
                    SectionHeader(header: item)
                case .carousel(let item):
                    TextCarousel(carousel: item, destination: self.$destination)
                case .contentList(let item):
                    ContentList(list: item, destination: self.$destination)
                case .storyPromo(let storyPromo):
                    if let destination = storyPromo.link.destinations.first {
                        PlainNavigationLink(destination: DestinationDetailScreen(destination: destination)) {
                            StoryPromoRow(story: storyPromo, destination: self.$destination)
                        }
                    }
                case .copyright(let item):
                    Copyright(item: item)
                #if DEBUG
                case .unknown:
                    Text("UNKNOWN value of FDItem decoded")
                        .frame(maxWidth: .infinity)
                        .background(.red)
                #endif
                default:
                    EmptyView()
                }
            }
            .modify { row in
                if #available(iOS 18, *) {
                    row
                } else if index == 0 {
                    row.onGeometryChange(for: Bool.self) { geometry in
                        geometry.frame(in: .scrollView(axis: .vertical)).minY < -48
                    } action: { pastStart in
                        self.pastStart = pastStart
                        if !pastStart {
                            self.bars.show()
                        }
                    }
                } else {
                    row
                }
            }
        }
        .listRowSeparator(.hidden)
    }

    var body: some View {
        List {
            self.rows
        }
        .listStyle(.plain)
        .modify { list in
            if #available(iOS 18, *) {
                list.onScrollGeometryChange(for: ScrollPosition.self) { geometry in
                    let insets = geometry.contentInsets
                    return ScrollPosition(
                        offset: geometry.contentOffset.y + insets.top,
                        limit: geometry.contentSize.height + insets.top + insets.bottom - geometry.containerSize.height
                    )
                } action: { _, position in
                    self.bars.scroll(to: position.offset, limit: position.limit)
                }
            } else {
                // iOS 17 has no ScrollGeometry. Observe the swipe without replacing the list's own gestures.
                list.simultaneousGesture(
                    DragGesture(minimumDistance: 24).onEnded { drag in
                        self.bars.swipe(
                            horizontal: drag.translation.width,
                            vertical: drag.translation.height,
                            pastStart: self.pastStart
                        )
                    }
                )
            }
        }
        .toolbar(self.bars.isHidden && !self.voiceOver && !self.switchControl ? .hidden : .visible, for: .navigationBar, .tabBar)
        .animation(self.reduceMotion ? nil : .easeInOut(duration: 0.2), value: self.bars.isHidden)
        .onDisappear {
            self.bars.show()
        }
        .navigationDestination(item: self.$destination) { destination in
            DestinationDetailScreen(destination: destination)
        }
        .onAppear {
            self.prefetchImages()
        }
        .fullScreenCover(item: self.$detailImageToShow) { image in
            let images = self.mainImages(from: self.data)
            ImageDetailScreen(images: images, index: images.firstIndex(of: image) ?? 0)
        }
    }

    /// Prefetch all images contained in the story and store the results in the cache.
    private func prefetchImages() {
        let urls = self.imageUrls(from: self.data)
        let prefetcher = ImagePrefetcher(urls: urls)
        prefetcher.start()
    }

    /// Returns the URLs of all images to display in a story, including media cover posters.
    ///
    /// Smaller image URLs are returned if the device is running low data mode.
    ///
    /// - Parameter data: The contents of the story.
    /// - Returns: The image URLs in the story.
    private func imageUrls(from data: FDData) -> [URL] {
        let monitor = NWPathMonitor()

        let images: [FDImage] = data.items
            .map {
                switch $0 {
                case .media(let media):
                    return media.image
                case .imageContainer(let container):
                    return container.image
                case .image(let image):
                    return image
                default:
                    return nil
                }
            }
            .compactMap { $0 }

        // Return smaller images when in low data mode
        return images
            .map { monitor.currentPath.isConstrained ? $0.largestImageUrl(upTo: 400) : $0.largestImageUrl }
            .compactMap { $0 }
    }

    /// Returns all images to display in a story, excluding media cover posters.
    ///
    /// - Parameter data: The contents of the story.
    /// - Returns: The images in the story.
    private func mainImages(from data: FDData) -> [FDImage] {
        return data.items
            .map {
                switch $0 {
                case .imageContainer(let container):
                    return container.image
                case .image(let image):
                    return image
                default:
                    return nil
                }
            }
            .compactMap { $0 }
    }
}
