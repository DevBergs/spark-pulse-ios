import Foundation
import SwiftUI

// MARK: — LinkMeta

struct LinkMeta: Equatable {
    let urlString: String
    let title:     String?
    let imageURL:  String?
    let domain:    String

    var displayURL: URL? { URL(string: urlString) }
}

// MARK: — LinkPreviewService
// Fetches og:title and og:image from a page's HTML. Results are cached in-memory.

actor LinkPreviewService {

    static let shared = LinkPreviewService()
    private var cache: [String: LinkMeta] = [:]

    func fetch(_ urlString: String) async -> LinkMeta? {
        let cleaned = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: cleaned), url.scheme?.hasPrefix("http") == true else { return nil }

        let domain = url.host ?? urlString

        if let cached = cache[cleaned] { return cached }

        var request = URLRequest(url: url, timeoutInterval: 6)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html", forHTTPHeaderField: "Accept")

        // Limit download to first 64 KB — enough for <head> OG tags
        let (asyncBytes, response) = (try? await URLSession.shared.bytes(for: request)) ?? (nil, nil)
        _ = response
        guard let asyncBytes else {
            let meta = LinkMeta(urlString: cleaned, title: nil, imageURL: nil, domain: domain)
            cache[cleaned] = meta
            return meta
        }
        var rawData = Data()
        let limit = 65_536
        do {
            for try await byte in asyncBytes {
                rawData.append(byte)
                if rawData.count >= limit { break }
            }
        } catch {
            // partial data is fine — continue with what we have
        }
        guard !rawData.isEmpty,
              let html = String(data: rawData, encoding: .utf8) ?? String(data: rawData, encoding: .isoLatin1)
        else {
            let meta = LinkMeta(urlString: cleaned, title: nil, imageURL: nil, domain: domain)
            cache[cleaned] = meta
            return meta
        }

        let title    = ogValue(html, property: "og:title")
                    ?? titleTag(html)
        let imageURL = ogValue(html, property: "og:image")
                    ?? ogValue(html, property: "twitter:image")

        // Resolve relative image URL
        let resolvedImage: String? = imageURL.flatMap { img in
            if img.hasPrefix("http") { return img }
            if img.hasPrefix("//")  { return "https:" + img }
            if img.hasPrefix("/")   {
                let base = "\(url.scheme ?? "https")://\(url.host ?? "")"
                return base + img
            }
            return nil
        }

        let meta = LinkMeta(urlString: cleaned, title: title, imageURL: resolvedImage, domain: domain)
        cache[cleaned] = meta
        return meta
    }

    // MARK: — HTML parsers

    private func ogValue(_ html: String, property: String) -> String? {
        // <meta property="og:image" content="..."> OR <meta content="..." property="og:image">
        let patterns = [
            "property=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"'][^>]*content=[\"']([^\"']+)[\"']",
            "content=[\"']([^\"']+)[\"'][^>]*property=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"']",
            "name=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"'][^>]*content=[\"']([^\"']+)[\"']",
            "content=[\"']([^\"']+)[\"'][^>]*name=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"']",
        ]
        for pattern in patterns {
            if let val = firstCapture(html, pattern: pattern) { return htmlDecode(val) }
        }
        return nil
    }

    private func titleTag(_ html: String) -> String? {
        guard let r = firstCapture(html, pattern: "<title[^>]*>([^<]+)</title>") else { return nil }
        return htmlDecode(r)
    }

    private func firstCapture(_ html: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
        let range = NSRange(html.startIndex..., in: html)
        guard let match = regex.firstMatch(in: html, range: range),
              match.numberOfRanges > 1 else { return nil }
        let captureRange = match.range(at: 1)
        guard let swiftRange = Range(captureRange, in: html) else { return nil }
        return String(html[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func htmlDecode(_ s: String) -> String {
        s.replacingOccurrences(of: "&amp;",  with: "&")
         .replacingOccurrences(of: "&lt;",   with: "<")
         .replacingOccurrences(of: "&gt;",   with: ">")
         .replacingOccurrences(of: "&quot;", with: "\"")
         .replacingOccurrences(of: "&#39;",  with: "'")
         .replacingOccurrences(of: "&nbsp;", with: " ")
    }
}

// MARK: — LinkPreviewCard

struct LinkPreviewCard: View {
    let urlString: String
    var onDelete: (() -> Void)? = nil

    @State private var meta:      LinkMeta? = nil
    @State private var imageData: Data?     = nil
    @State private var loading            = true

    var body: some View {
        Button {
            if let url = URL(string: urlString) {
                UIApplication.shared.open(url)
            }
        } label: {
            HStack(spacing: 12) {
                // Cover image or placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.dsPrimary.opacity(0.08))
                        .frame(width: 64, height: 64)

                    if let data = imageData, let uiImg = UIImage(data: data) {
                        Image(uiImage: uiImg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    } else if loading {
                        ProgressView()
                            .scaleEffect(0.7)
                            .tint(Color.dsPrimary)
                    } else {
                        Image(systemName: "link")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.dsPrimary.opacity(0.4))
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    if let title = meta?.title, !title.isEmpty {
                        Text(title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.dsOnBackground)
                            .lineLimit(2)
                    }
                    Text(meta?.domain ?? urlString)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsPrimary.opacity(0.6))
                        .lineLimit(1)
                }

                Spacer()

                if let onDelete {
                    Button {
                        onDelete()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                    }
                    .buttonStyle(.plain)
                } else {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                }
            }
            .padding(12)
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .task {
            loading = true
            meta = await LinkPreviewService.shared.fetch(urlString)
            loading = false
            if let imgStr = meta?.imageURL, let imgURL = URL(string: imgStr) {
                // Limit image to 2 MB
                if let (data, _) = try? await URLSession.shared.data(from: imgURL),
                   data.count <= 2_097_152 {
                    imageData = data
                }
            }
        }
    }
}
