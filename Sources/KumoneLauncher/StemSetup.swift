#if os(macOS)
import Foundation
import KumoneCore

// macOS 12 compatibility build: the MLX/StemKit separator is not linked.
// KumoneCore already treats a missing stem provider as the supported default
// and falls back to its EQ-based AutoMix rendering path.
enum StemSetup {
    static func install() {}
}
#endif
