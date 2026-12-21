import Foundation

struct HTTPError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

final class HTTP {
    static let shared = HTTP()
    static let userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36"

    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 30
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = nil
        session = URLSession(configuration: cfg)
    }

    func data(from url: URL, headers: [String: String] = [:], post: Data? = nil) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = post == nil ? "GET" : "POST"
        request.setValue(HTTP.userAgent, forHTTPHeaderField: "User-Agent")
        if let post {
            request.httpBody = post
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        for (k, v) in headers { request.setValue(v, forHTTPHeaderField: k) }
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw HTTPError(message: "Некорректный ответ сервера")
            }
            guard (200..<300).contains(http.statusCode) else {
                if http.statusCode == 429 {
                    throw HTTPError(message: "Магазин временно ограничил запросы (429). Попробуйте позже.")
                }
                throw HTTPError(message: "Сервер ответил \(http.statusCode)")
            }
            return data
        } catch let error as HTTPError {
            throw error
        } catch let error as URLError {
            switch error.code {
            case .timedOut:
                throw HTTPError(message: "Магазин долго не отвечает. Попробуйте ещё раз.")
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .dnsLookupFailed,
                 .cannotConnectToHost, .dataNotAllowed, .internationalRoamingOff, .secureConnectionFailed:
                throw HTTPError(message: "Нет подключения к интернету. Проверьте сеть и попробуйте ещё раз.")
            default:
                throw HTTPError(message: "Ошибка сети. Попробуйте ещё раз.")
            }
        } catch {
            throw HTTPError(message: "Ошибка сети. Попробуйте ещё раз.")
        }
    }

    func getString(_ urlString: String, headers: [String: String] = [:]) async throws -> String {
        guard let url = URL(string: urlString) else { throw HTTPError(message: "Некорректный адрес") }
        let data = try await data(from: url, headers: headers)
        return String(data: data, encoding: .utf8) ?? ""
    }

    func getJSON(_ urlString: String, headers: [String: String] = [:]) async throws -> Any {
        guard let url = URL(string: urlString) else { throw HTTPError(message: "Некорректный адрес") }
        let data = try await data(from: url, headers: headers)
        do {
            return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        } catch {
            throw HTTPError(message: "Некорректный ответ сервера")
        }
    }

    func postJSON(_ urlString: String, body: Any, headers: [String: String] = [:]) async throws -> Any {
        guard let url = URL(string: urlString) else { throw HTTPError(message: "Некорректный адрес") }
        let payload: Data
        do {
            payload = try JSONSerialization.data(withJSONObject: body)
        } catch {
            throw HTTPError(message: "Ошибка запроса")
        }
        let data = try await data(from: url, headers: headers, post: payload)
        do {
            return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        } catch {
            throw HTTPError(message: "Некорректный ответ сервера")
        }
    }
}

/// Разбор цены из строки вида «2 339 руб.», «$59.99», «1 234,50 ₽».
func parsePriceString(_ raw: String?) -> (cents: Int, currency: String)? {
    guard let raw else { return nil }
    let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if s.isEmpty { return nil }
    let low = s.lowercased()
    var currency = "USD"
    if s.contains("₽") || low.contains("руб") || low.contains("rub") { currency = "RUB" }
    else if s.contains("$") || low.contains("usd") { currency = "USD" }
    else if s.contains("€") || low.contains("eur") { currency = "EUR" }
    else if low.contains("бесплатно") || low.contains("free") { return (0, currency) }
    guard let number = firstGroup(in: s, pattern: "(\\d[\\d\\s\\u00A0\\u202F.,]*)") else { return nil }
    var cleaned = number
        .replacingOccurrences(of: " ", with: "")
        .replacingOccurrences(of: "\u{00A0}", with: "")
        .replacingOccurrences(of: "\u{202F}", with: "")
    let lastComma = cleaned.lastIndex(of: ",")
    let lastDot = cleaned.lastIndex(of: ".")
    if lastComma != nil && lastDot != nil {
        if let c = lastComma, let d = lastDot, c > d {
            cleaned = cleaned.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        } else {
            cleaned = cleaned.replacingOccurrences(of: ",", with: "")
        }
    } else if let c = lastComma {
        let after = cleaned[cleaned.index(after: c)...]
        if after.count == 2 && after.allSatisfy({ $0.isNumber }) {
            cleaned = cleaned.replacingOccurrences(of: ",", with: ".")
        } else {
            cleaned = cleaned.replacingOccurrences(of: ",", with: "")
        }
    } else if let d = lastDot {
        let after = cleaned[cleaned.index(after: d)...]
        if !(after.count == 2 && after.allSatisfy({ $0.isNumber })) {
            cleaned = cleaned.replacingOccurrences(of: ".", with: "")
        }
    }
    guard let value = Double(cleaned) else { return nil }
    return (Int((value * 100.0).rounded()), currency)
}
