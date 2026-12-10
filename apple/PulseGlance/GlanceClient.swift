import Foundation

enum GlanceClient {
    private static let rpc = "https://rpc.pulsechain.com"
    private static let source = "DexScreener"
    private static let addrRe = try! NSRegularExpression(pattern: "^0x[a-fA-F0-9]{40}$")
    private static let dexRe = try! NSRegularExpression(
        pattern: #"(?i)https?://(?:www\.)?dexscreener\.com/([a-z0-9-]+)/(0x[a-fA-F0-9]{40})"#
    )

    static func load(watchlist: [WatchItem] = WatchItem.defaults) async -> GlancePayload {
        let items = (watchlist.isEmpty ? WatchItem.defaults : watchlist).prefix(8).map { $0 }
        async let chainTask = readChain()
        async let quotesTask = readQuotes(items: items)
        let chain = try? await chainTask
        let quotes = (try? await quotesTask) ?? [:]
        let strips: [GlanceStrip] = items.map { item in
            let q = quotes[item.key]
            return GlanceStrip(
                label: (q?.symbol?.isEmpty == false ? q!.symbol! : item.label),
                primary: formatUsd(q?.priceUsd),
                secondary: formatChange(q),
                change24h: q?.change24h,
                pairUrl: q?.pairUrl ?? item.pairUrl,
                chainId: item.chainId,
                address: item.address
            )
        }
        let iso = ISO8601DateFormatter().string(from: Date())
        return GlancePayload(
            updatedAt: iso,
            source: source,
            strips: strips,
            chainName: "PulseChain",
            chainStatus: chain?.status ?? "unknown",
            blockAgeSec: chain?.ageSec
        )
    }

    static func resolve(_ raw: String) async throws -> WatchItem {
        let input = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw GlanceError.message("Paste a DexScreener link, contract, or ticker") }

        let range = NSRange(input.startIndex..., in: input)
        if let m = dexRe.firstMatch(in: input, range: range),
           let chainR = Range(m.range(at: 1), in: input),
           let addrR = Range(m.range(at: 2), in: input) {
            return try await resolvePairOrToken(
                chainId: String(input[chainR]).lowercased(),
                address: String(input[addrR])
            )
        }
        return try await resolveSearch(input)
    }

    // MARK: - private

    private struct TokenQuote {
        var symbol: String?
        var priceUsd: String?
        var change24h: Double?
        var pairUrl: String?
        var chainId: String?
        var tokenAddress: String?
    }

    private struct ChainRead {
        var status: String
        var ageSec: Int?
    }

    private static func resolvePairOrToken(chainId: String, address: String) async throws -> WatchItem {
        if let pair = try? await fetchPair(chainId: chainId, pairAddress: address),
           let base = pair["baseToken"] as? [String: Any],
           let token = base["address"] as? String,
           isAddress(token) {
            let symbol = (base["symbol"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "TOKEN"
            return WatchItem(
                chainId: ((pair["chainId"] as? String)?.lowercased()).flatMap { $0.isEmpty ? nil : $0 } ?? chainId,
                address: token,
                label: symbol,
                pairUrl: pair["url"] as? String
            )
        }
        let quotes = try await readQuotes(items: [WatchItem(chainId: chainId, address: address, label: "TOKEN", pairUrl: nil)])
        guard let q = quotes["\(chainId.lowercased()):\(address.lowercased())"] else {
            throw GlanceError.message("No DexScreener pool for \(chainId) / \(address)")
        }
        return WatchItem(
            chainId: q.chainId ?? chainId,
            address: q.tokenAddress ?? address,
            label: q.symbol ?? shortAddr(address),
            pairUrl: q.pairUrl
        )
    }

    private static func resolveSearch(_ query: String) async throws -> WatchItem {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let url = URL(string: "https://api.dexscreener.com/latest/dex/search?q=\(encoded)")!
        let data = try await http(url: url)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let pairs = json["pairs"] as? [[String: Any]] ?? []
        let q = query.lowercased()
        let isAddr = isAddress(query)
        var bestExact: [String: Any]?
        var bestExactLiq = -1.0
        var bestAny: [String: Any]?
        var bestAnyLiq = -1.0
        for pair in pairs {
            guard let base = pair["baseToken"] as? [String: Any] else { continue }
            let addr = ((base["address"] as? String) ?? "").lowercased()
            let symbol = ((base["symbol"] as? String) ?? "").lowercased()
            let liq = ((pair["liquidity"] as? [String: Any])?["usd"] as? Double) ?? 0
            if isAddr && addr != q { continue }
            let exact = isAddr || symbol == q
            if exact && liq >= bestExactLiq {
                bestExactLiq = liq
                bestExact = pair
            }
            if liq >= bestAnyLiq {
                bestAnyLiq = liq
                bestAny = pair
            }
        }
        guard let pair = bestExact ?? bestAny,
              let base = pair["baseToken"] as? [String: Any],
              let token = base["address"] as? String else {
            throw GlanceError.message("No DexScreener match for “\(query)”")
        }
        let symbol = (base["symbol"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? shortAddr(token)
        let chainId = ((pair["chainId"] as? String) ?? "").lowercased()
        guard !chainId.isEmpty else { throw GlanceError.message("DexScreener match missing chain") }
        return WatchItem(chainId: chainId, address: token, label: symbol, pairUrl: pair["url"] as? String)
    }

    private static func fetchPair(chainId: String, pairAddress: String) async throws -> [String: Any]? {
        let url = URL(string: "https://api.dexscreener.com/latest/dex/pairs/\(chainId)/\(pairAddress)")!
        let data = try await http(url: url)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let pairs = json["pairs"] as? [[String: Any]] ?? []
        return pairs.first
    }

    private static func readChain() async throws -> ChainRead {
        let body = #"{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["latest",false],"id":1}"#
        let data = try await http(url: URL(string: rpc)!, method: "POST", body: body.data(using: .utf8))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        guard let result = json["result"] as? [String: Any],
              let tsHex = result["timestamp"] as? String else {
            return ChainRead(status: "unknown", ageSec: nil)
        }
        let cleaned = tsHex.hasPrefix("0x") ? String(tsHex.dropFirst(2)) : tsHex
        let ts = UInt64(cleaned, radix: 16) ?? 0
        let age = max(0, Int(Date().timeIntervalSince1970) - Int(ts))
        let status: String
        if age <= 30 { status = "up" }
        else if age <= 180 { status = "degraded" }
        else { status = "down" }
        return ChainRead(status: status, ageSec: age)
    }

    private static func readQuotes(items: [WatchItem]) async throws -> [String: TokenQuote] {
        var out: [String: TokenQuote] = [:]
        let grouped = Dictionary(grouping: items) { $0.chainId.lowercased() }
        for (chainId, group) in grouped {
            let addresses = Array(Set(group.map(\.address)))
            for chunk in addresses.chunked(into: 30) {
                let part = try await fetchTokenQuotes(chainId: chainId, tokens: chunk)
                out.merge(part) { _, new in new }
            }
        }
        return out
    }

    private static func fetchTokenQuotes(chainId: String, tokens: [String]) async throws -> [String: TokenQuote] {
        let joined = tokens.joined(separator: ",")
        let url = URL(string: "https://api.dexscreener.com/tokens/v1/\(chainId)/\(joined)")!
        let data = try await http(url: url)
        let root = try JSONSerialization.jsonObject(with: data)
        let pairs: [[String: Any]]
        if let arr = root as? [[String: Any]] {
            pairs = arr
        } else if let obj = root as? [String: Any] {
            pairs = obj["pairs"] as? [[String: Any]] ?? []
        } else {
            pairs = []
        }
        var best: [String: (Double, TokenQuote)] = [:]
        for pair in pairs {
            guard let base = pair["baseToken"] as? [String: Any],
                  let baseAddr = (base["address"] as? String)?.lowercased(),
                  !baseAddr.isEmpty,
                  let px = pair["priceUsd"] as? String,
                  !px.isEmpty else { continue }
            let liq = ((pair["liquidity"] as? [String: Any])?["usd"] as? Double) ?? 0
            let change = (pair["priceChange"] as? [String: Any])?["h24"] as? Double
            let quote = TokenQuote(
                symbol: (base["symbol"] as? String).flatMap { $0.isEmpty ? nil : $0 },
                priceUsd: px,
                change24h: change,
                pairUrl: pair["url"] as? String,
                chainId: ((pair["chainId"] as? String) ?? chainId).lowercased(),
                tokenAddress: baseAddr
            )
            let key = "\(chainId.lowercased()):\(baseAddr)"
            if let prev = best[key] {
                if liq >= prev.0 { best[key] = (liq, quote) }
            } else {
                best[key] = (liq, quote)
            }
        }
        return best.mapValues(\.1)
    }

    private static func http(url: URL, method: String = "GET", body: Data? = nil) async throws -> Data {
        var req = URLRequest(url: url, timeoutInterval: 20)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("PulseGlance/0.6-ios", forHTTPHeaderField: "User-Agent")
        if let body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else { throw GlanceError.message("HTTP \(code)") }
        return data
    }

    private static func formatUsd(_ raw: String?) -> String {
        guard let n = raw.flatMap(Double.init) else { return "—" }
        let pattern: String
        if n >= 1 { pattern = "%.2f" }
        else if n >= 0.0001 { pattern = "%.6f" }
        else { pattern = "%.8f" }
        var s = String(format: pattern, locale: Locale(identifier: "en_US_POSIX"), n)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return "$\(s)"
    }

    private static func formatChange(_ q: TokenQuote?) -> String {
        guard q?.priceUsd != nil else { return "Price unavailable" }
        guard let c = q?.change24h else { return "24h" }
        let sign = c > 0 ? "+" : ""
        return String(format: "%@%.1f%% · 24h", locale: Locale(identifier: "en_US_POSIX"), sign, c)
    }

    private static func isAddress(_ s: String) -> Bool {
        let r = NSRange(s.startIndex..., in: s)
        return addrRe.firstMatch(in: s, range: r) != nil
    }

    private static func shortAddr(_ address: String) -> String {
        guard address.count >= 10 else { return address }
        return "\(address.prefix(6))…\(address.suffix(4))"
    }
}

enum GlanceError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self {
        case .message(let m): return m
        }
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}
