import Foundation
import SwiftUI

// MARK: - What a session used

/// A session's token use so far. The four parts never overlap, so they add up to `total`:
/// `input` is what the model read fresh, without what came from or went into its cache.
struct TokenUsage: Equatable {
    struct Point: Equatable {
        var time: Date
        var total: Int
    }

    var input = 0
    var output = 0
    /// Nil when the harness does not record it.
    var cacheRead: Int?
    var cacheWrite: Int?
    /// The running total over the session's lifetime, oldest first, at most `maxPoints`.
    var points: [Point] = []

    static let maxPoints = 240

    var total: Int { input + output + (cacheRead ?? 0) + (cacheWrite ?? 0) }

    /// Adds the current total to the time series; past the cap every other point goes, but never the first or the newest.
    mutating func mark(_ time: Date) {
        guard points.last?.total != total else { return }
        points.append(Point(time: max(time, points.last?.time ?? time), total: total))
        if points.count > Self.maxPoints {
            let last = points.count - 1
            points = points.enumerated().filter { $0.offset % 2 == 0 || $0.offset == last }.map(\.element)
        }
    }
}

// MARK: - Counting

/// Which records a transcript keeps its usage in.
enum TokenFormat {
    /// `message.usage` on assistant lines, one API message often split over several lines that repeat it.
    case claude
    /// `token_count` events holding the session's running total.
    case codex
}

/// Adds up the usage records of whole transcripts. Each file is read once; after that only the lines written since,
/// so scanning the same data again adds nothing. Used from the scanner's queue only.
final class TokenCounter {
    private var ledgers: [String: TokenLedger] = [:]

    /// Fills in `tokens` for the sessions that have a transcript with usage records, and forgets files no session uses any more.
    func attach(to sessions: [AgentSession], from sources: [String: (URL, TokenFormat)]) -> [AgentSession] {
        var kept: [String: TokenLedger] = [:]
        let out = sessions.map { s in
            guard let (url, format) = sources[s.id] else { return s }
            var ledger = ledgers[url.path] ?? TokenLedger(format: format)
            ledger.update(from: url)
            kept[url.path] = ledger
            var s = s
            s.tokens = ledger.usage
            return s
        }
        ledgers = kept
        return out
    }
}

/// The running count of one transcript.
struct TokenLedger {
    private struct Counts: Equatable {
        var input = 0, output = 0
        var cacheRead: Int?, cacheWrite: Int?
        var isEmpty: Bool { input == 0 && output == 0 && (cacheRead ?? 0) == 0 && (cacheWrite ?? 0) == 0 }
    }

    let format: TokenFormat
    /// Nil until the transcript records any usage: unknown is not zero.
    private(set) var usage: TokenUsage?

    private var inode: UInt64 = 0
    private var size: UInt64 = 0
    /// Everything before this byte is counted; it always sits right after a newline.
    private var offset: UInt64 = 0
    /// Claude: the last usage seen for each message id.
    private var messages: [String: Counts] = [:]
    private var started: Date?

    init(format: TokenFormat) { self.format = format }

    /// Counts the complete lines written since the last call; a last line without its newline waits for the next one.
    mutating func update(from url: URL) {
        var st = stat()
        guard stat(url.path, &st) == 0 else { return }
        let nowInode = UInt64(st.st_ino), nowSize = UInt64(max(0, st.st_size))
        if nowInode == inode && nowSize == size { return }
        guard let file = try? FileHandle(forReadingFrom: url) else { return }
        defer { try? file.close() }
        if nowInode != inode || nowSize < offset { self = TokenLedger(format: format) }   // another file, or rewritten shorter
        inode = nowInode
        size = nowSize
        guard (try? file.seek(toOffset: offset)) != nil else { return }

        var buffer = Data()
        var reading = true
        while reading {
            autoreleasepool {
                guard let chunk = try? file.read(upToCount: 4 << 20), !chunk.isEmpty else { reading = false; return }
                buffer.append(chunk)
                let used = countLines(in: buffer)
                offset += UInt64(used)
                buffer = Data(buffer.dropFirst(used))
            }
        }
    }

    /// Counts every complete line and returns how many bytes those take.
    private mutating func countLines(in data: Data) -> Int {
        // Quotes inside JSON strings are escaped, so these only match real keys and values; most lines are skipped unparsed.
        let needle = Array((format == .claude ? "\"usage\"" : "\"token_count\"").utf8)
        let stamp = Array("\"timestamp\"".utf8)
        return data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Int in
            guard let base = raw.baseAddress else { return 0 }
            var start = 0
            while start < raw.count, let newline = memchr(base + start, 10, raw.count - start) {
                let line = base + start
                let length = UnsafeRawPointer(newline) - line
                let counts = memmem(line, length, needle, needle.count) != nil
                if counts || (started == nil && memmem(line, length, stamp, stamp.count) != nil) {
                    autoreleasepool {
                        let bytes = Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: line), count: length, deallocator: .none)
                        if let object = (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any] {
                            if started == nil { started = Self.date(object["timestamp"]) }
                            if counts { count(object, at: offset + UInt64(start)) }
                        }
                    }
                }
                start += length + 1
            }
            return start
        }
    }

    private mutating func count(_ line: [String: Any], at position: UInt64) {
        switch format {
        case .claude:
            guard line["type"] as? String == "assistant", let message = line["message"] as? [String: Any],
                  let u = message["usage"] as? [String: Any] else { return }
            // `cache_creation`, `iterations` and `output_tokens_details` break these four down; adding them would count twice.
            let new = Counts(input: Self.int(u["input_tokens"]) ?? 0, output: Self.int(u["output_tokens"]) ?? 0,
                             cacheRead: Self.int(u["cache_read_input_tokens"]), cacheWrite: Self.int(u["cache_creation_input_tokens"]))
            let id = message["id"] as? String ?? line["requestId"] as? String ?? line["uuid"] as? String ?? "byte \(position)"
            let old = messages[id]
            if old == new || (old == nil && new.isEmpty) { return }   // made-up replies (an error notice) carry only zeros
            messages[id] = new
            var total = usage ?? opening()
            total.input += new.input - (old?.input ?? 0)
            total.output += new.output - (old?.output ?? 0)
            total.cacheRead = Self.moved(total.cacheRead, from: old?.cacheRead, to: new.cacheRead)
            total.cacheWrite = Self.moved(total.cacheWrite, from: old?.cacheWrite, to: new.cacheWrite)
            record(total, line)
        case .codex:
            guard let payload = line["payload"] as? [String: Any], payload["type"] as? String == "token_count",
                  let info = payload["info"] as? [String: Any], let u = info["total_token_usage"] as? [String: Any] else { return }
            // Each event holds the session's total so far, so the latest replaces the one before. The cached tokens are part
            // of `input_tokens` and the reasoning tokens part of `output_tokens` (`total_tokens` is input + output).
            let allInput = Self.int(u["input_tokens"]) ?? 0
            var total = usage ?? opening()
            total.output = Self.int(u["output_tokens"]) ?? 0
            total.cacheRead = Self.int(u["cached_input_tokens"]).map { min($0, allInput) }
            total.cacheWrite = Self.int(u["cache_write_input_tokens"]).map { min($0, allInput - (total.cacheRead ?? 0)) }
            total.input = allInput - (total.cacheRead ?? 0) - (total.cacheWrite ?? 0)
            if allInput + total.output == 0 { return }   // nothing used yet
            record(total, line)
        }
    }

    /// Nothing used yet, with the chart starting at zero when the session began.
    private func opening() -> TokenUsage {
        TokenUsage(points: started.map { [.init(time: $0, total: 0)] } ?? [])
    }

    private mutating func record(_ total: TokenUsage, _ line: [String: Any]) {
        var total = total
        if total.points.last?.total != total.total, let time = Self.date(line["timestamp"]) { total.mark(time) }
        usage = total
    }

    /// `sum` after one message's part changed from `old` to `new`; nil only while no message recorded this part.
    private static func moved(_ sum: Int?, from old: Int?, to new: Int?) -> Int? {
        if sum == nil && new == nil { return nil }
        return (sum ?? 0) - (old ?? 0) + (new ?? 0)
    }

    private static func int(_ value: Any?) -> Int? { (value as? NSNumber).map { max(0, $0.intValue) } }

    private static func date(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        return (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))) ?? (try? Date(text, strategy: .iso8601))
    }
}

// MARK: - In words

/// What the panel shows and VoiceOver reads for a session's tokens.
struct TokenReadout: Equatable {
    struct Item: Equatable {
        var label: String
        /// "1.2M", for the eye.
        var short: String
        /// The exact number, for VoiceOver.
        var exact: String
        var spokenLabel: String
    }

    static let noData = "No token data"

    /// "No token data" when the harness records no usage; never a zero.
    var total: Item
    /// Input, output and, where the harness records them, cache read and cache write.
    var parts: [Item] = []
    /// What the chart shows, in a sentence; nil without a chart.
    var chart: String?

    init(_ usage: TokenUsage?) {
        guard let usage else {
            total = Item(label: "Tokens", short: Self.noData, exact: Self.noData, spokenLabel: "Tokens")
            return
        }
        func item(_ label: String, _ n: Int, _ spoken: String) -> Item {
            Item(label: label, short: Self.short(n), exact: n.formatted(), spokenLabel: spoken)
        }
        total = item("Tokens", usage.total, "Total tokens")
        parts = [item("Input", usage.input, "Input tokens"), item("Output", usage.output, "Output tokens")]
        if let n = usage.cacheRead { parts.append(item("Cache read", n, "Cache read tokens")) }
        if let n = usage.cacheWrite { parts.append(item("Cache write", n, "Cache write tokens")) }
        if let first = usage.points.first, let last = usage.points.last, usage.points.count > 1 {
            chart = "From \(first.total.formatted()) at \(Self.time(first.time, near: last.time)) to \(last.total.formatted()) tokens at \(Self.time(last.time, near: first.time))"
        }
    }

    /// 950, 34.5K, 1.2M, 3B: one decimal at most, moving up a unit rather than showing 1000K.
    static func short(_ n: Int) -> String {
        guard n >= 1000 else { return "\(n)" }
        let units = ["K", "M", "B", "T"]
        var value = Double(n) / 1000, unit = 0
        while value >= 999.95 && unit < units.count - 1 { value /= 1000; unit += 1 }
        let text = String(format: "%.1f", value)
        return (text.hasSuffix(".0") ? String(text.dropLast(2)) : text) + units[unit]
    }

    /// The clock time, with the date when the other end of the chart is on another day.
    static func time(_ d: Date, near other: Date) -> String {
        d.formatted(date: Calendar.current.isDate(d, inSameDayAs: other) ? .omitted : .abbreviated, time: .shortened)
    }
}

// MARK: - In the panel

/// The running total as a line from the session's start to its latest use, scaled to fill the rectangle.
struct TokenCurve: Shape {
    var points: [TokenUsage.Point]
    /// Closed along the bottom, for the fill under the line.
    var filled = false

    static func place(_ points: [TokenUsage.Point], in r: CGRect) -> [CGPoint] {
        guard let first = points.first, let last = points.last else { return [] }
        let span = last.time.timeIntervalSince(first.time)
        let top = Double(max(1, points.map(\.total).max() ?? 1))
        return points.map { p in
            CGPoint(x: span > 0 ? r.minX + r.width * p.time.timeIntervalSince(first.time) / span : r.maxX,
                    y: r.maxY - r.height * Double(p.total) / top)
        }
    }

    func path(in r: CGRect) -> Path {
        var path = Path()
        let at = Self.place(points, in: r)
        guard let first = at.first, let last = at.last else { return path }
        path.addLines(at)
        if filled {
            path.addLine(to: CGPoint(x: last.x, y: r.maxY))
            path.addLine(to: CGPoint(x: first.x, y: r.maxY))
            path.closeSubpath()
        }
        return path
    }
}

/// A session's tokens in Explore's panel: the total, a chart of the running total and the split.
struct TokenSection: View {
    let usage: TokenUsage?
    let tint: Color

    var body: some View {
        let words = TokenReadout(usage)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(words.total.label).font(.system(size: 11)).foregroundStyle(.white.opacity(0.5)).frame(width: 82, alignment: .leading)
                Text(words.total.short).font(.system(size: 12.5, weight: usage == nil ? .regular : .semibold))
                    .foregroundStyle(.white.opacity(usage == nil ? 0.6 : 0.9))
                Spacer(minLength: 0)
            }
            .spoken(words.total)
            if let usage, let chart = words.chart { self.chart(usage.points, chart) }
            if !words.parts.isEmpty {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(words.parts, id: \.label) { part in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(part.short).font(.system(size: 12.5, weight: .medium)).foregroundStyle(.white.opacity(0.9))
                            Text(part.label).font(.system(size: 10.5)).foregroundStyle(.white.opacity(0.5))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .spoken(part)
                    }
                }
            }
        }
    }

    private func chart(_ points: [TokenUsage.Point], _ summary: String) -> some View {
        VStack(spacing: 3) {
            ZStack {
                TokenCurve(points: points, filled: true)
                    .fill(LinearGradient(colors: [tint.opacity(0.35), tint.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                TokenCurve(points: points).stroke(tint, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
            .frame(height: 44)
            .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.15)).frame(height: 1) }
            if let first = points.first, let last = points.last {
                HStack {
                    Text(TokenReadout.time(first.time, near: last.time))
                    Spacer()
                    Text(TokenReadout.time(last.time, near: first.time))
                }
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.45))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chart of token use over the session")
        .accessibilityValue(summary)
    }
}

private extension View {
    /// Reads as one element with the exact number instead of the rounded one.
    func spoken(_ item: TokenReadout.Item) -> some View {
        accessibilityElement(children: .ignore).accessibilityLabel(item.spokenLabel).accessibilityValue(item.exact)
    }
}

// MARK: - Sample data

extension TokenUsage {
    /// Made-up use for the sample agents: `turns` replies of uneven size over the `minutes` before `now`.
    static func sample(input: Int, output: Int, cacheRead: Int, cacheWrite: Int, minutes: Double, turns: Int, now: Date) -> TokenUsage {
        var usage = TokenUsage(cacheRead: 0, cacheWrite: 0)
        let start = now.addingTimeInterval(-minutes * 60)
        usage.points = [Point(time: start, total: 0)]
        // Replies grow with the conversation; pauses between them vary.
        let weights = (0..<turns).map { 0.4 + Double($0) / Double(turns) + 0.35 * sin(Double($0) * 2.4) }
        let gaps = (0..<turns).map { 1.2 + sin(Double($0) * 1.7) + ($0 % 9 == 6 ? 4 : 0) }
        let allWeight = weights.reduce(0, +), allGaps = gaps.reduce(0, +)
        var weight = 0.0, gap = 0.0
        for i in 0..<turns {
            weight += weights[i]; gap += gaps[i]
            let part = i == turns - 1 ? 1 : weight / allWeight
            func share(_ n: Int) -> Int { Int((Double(n) * part).rounded()) }
            usage.input = share(input); usage.output = share(output)
            usage.cacheRead = share(cacheRead); usage.cacheWrite = share(cacheWrite)
            usage.mark(start.addingTimeInterval(minutes * 60 * gap / allGaps))
        }
        return usage
    }
}
