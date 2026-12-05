import Foundation
import Testing
@testable import StockMonitor

/// The "Open in Yahoo Finance" menu item (issue #57).
@Suite("Quote page URL")
struct QuotePageURLTests {
    @Test(arguments: [
        ("AAPL", "https://finance.yahoo.com/quote/AAPL"),
        ("BZ=F", "https://finance.yahoo.com/quote/BZ%3DF"),
        ("^GSPC", "https://finance.yahoo.com/quote/%5EGSPC"),
        ("BTC-USD", "https://finance.yahoo.com/quote/BTC-USD"),
    ])
    func buildsTheQuotePageURL(symbol: String, expected: String) {
        #expect(QuoteService.quotePageURL(symbol).absoluteString == expected)
    }

    @Test(arguments: ["AAPL", "BZ=F", "^GSPC", "BTC-USD"])
    func encodesTheSymbolLikeTheChartURL(symbol: String) {
        let page = QuoteService.quotePageURL(symbol).absoluteString
        let chart = QuoteService.chartURL(symbol, range: "1d").absoluteString
        let encoded = String(page.dropFirst("https://finance.yahoo.com/quote/".count))
        #expect(chart.contains("/chart/\(encoded)?"))
    }

    @Test func keepsASlashInsideTheSymbolSegment() {
        #expect(QuoteService.quotePageURL("A/B").absoluteString == "https://finance.yahoo.com/quote/A%2FB")
    }

    /// Unusual symbols, including characters that could break out of the path
    /// (`/`, `?`, `#`, `%`, space) and non-ASCII. Each one must stay a single
    /// path segment on finance.yahoo.com, with no query or fragment.
    static let edgeCaseSymbols = [
        "AAPL", "BZ=F", "^GSPC", "BTC-USD", "BRK.B", "A/B", "A B", "X?Y", "X#Y",
        "A&B", "100%", "ÄBC", "", "ES=F", "EURUSD=X", "^N225", "0700.HK",
    ]

    @Test(arguments: edgeCaseSymbols)
    func keepsTheSymbolInOnePathSegment(symbol: String) {
        let page = QuoteService.quotePageURL(symbol)
        #expect(page.scheme == "https")
        #expect(page.host == "finance.yahoo.com")
        #expect(page.query == nil)
        #expect(page.fragment == nil)
        // Split the still-encoded path: some Foundation versions decode `%2F`
        // before splitting `pathComponents`, which would hide the check.
        let segments = (URLComponents(url: page, resolvingAgainstBaseURL: false)?.percentEncodedPath ?? "")
            .split(separator: "/", omittingEmptySubsequences: false)
        #expect(segments.count == 3)
        #expect(segments.first == "")
        #expect(segments.dropFirst().first == "quote")
        #expect(segments.last?.removingPercentEncoding == symbol)
    }

    @Test(arguments: edgeCaseSymbols)
    func chartURLUsesTheSameEncodingAsTheQuotePage(symbol: String) {
        let encoded = String(QuoteService.quotePageURL(symbol).absoluteString.dropFirst("https://finance.yahoo.com/quote/".count))
        let chart = QuoteService.chartURL(symbol, range: "5d")
        #expect(chart.absoluteString == "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=5d")
        #expect(chart.query == "interval=1d&range=5d")
    }

    @Test(arguments: [
        ("AAPL", "https://finance.yahoo.com/quote/AAPL/news/"),
        ("BZ=F", "https://finance.yahoo.com/quote/BZ%3DF/news/"),
        ("^GSPC", "https://finance.yahoo.com/quote/%5EGSPC/news/"),
        ("BTC-USD", "https://finance.yahoo.com/quote/BTC-USD/news/"),
        ("A/B", "https://finance.yahoo.com/quote/A%2FB/news/"),
    ])
    func buildsTheNewsPageURL(symbol: String, expected: String) {
        #expect(QuoteService.newsPageURL(symbol).absoluteString == expected)
    }

    @Test(arguments: edgeCaseSymbols)
    func newsURLUsesTheSameEncodingAsTheQuotePage(symbol: String) {
        let quote = QuoteService.quotePageURL(symbol).absoluteString
        let news = QuoteService.newsPageURL(symbol).absoluteString
        #expect(news == quote + "/news/")
    }
}
