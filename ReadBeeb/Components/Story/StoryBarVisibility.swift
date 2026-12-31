//
//  StoryBarVisibility.swift
//  ReadBeeb
//

import Foundation
import Observation

/// Tracks travel in one direction rather than reacting to each small change in offset.
@Observable
final class StoryBarVisibility {
    private(set) var isHidden = false
    @ObservationIgnored
    private var anchor: CGFloat = 0

    func scroll(to offset: CGFloat, limit: CGFloat) {
        let position = min(max(0, offset), limit)

        // Leave enough room for both bars. A short story must not hide its controls on a bounce.
        if position <= 8 || limit <= 0 {
            self.show()
        } else if self.isHidden {
            self.anchor = min(limit, max(self.anchor, position))
            if self.anchor - position >= 24 {
                self.show(at: position)
            }
        } else {
            self.anchor = min(self.anchor, position)
            if limit > 120 && position - self.anchor >= 48 {
                self.isHidden = true
                self.anchor = position
            }
        }
    }

    func swipe(horizontal: CGFloat, vertical: CGFloat, pastStart: Bool) {
        guard abs(vertical) > abs(horizontal) else {
            return
        }

        if vertical >= 24 {
            self.show()
        } else if vertical <= -48 && pastStart {
            self.isHidden = true
        }
    }

    func show(at position: CGFloat = 0) {
        self.anchor = position
        self.isHidden = false
    }
}
