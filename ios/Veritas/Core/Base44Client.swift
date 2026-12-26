import Foundation

enum Base44Error: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String)
    case decodingError(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid endpoint URL."
        case .unauthorized: return "Please sign in to access this feature."
        case .serverError(_, let msg): return msg
        case .decodingError(let msg): return "Data format error: \(msg)"
        case .networkError(let msg): return msg
        }
    }
}

/// Native Swift client for the live Base44 backend (https://luxveritas.app/api/apps/<appId>).
/// Dynamically derives all endpoints from Brand.plist so endpoints stay 100% synced with Base44.
final class Base44Client: @unchecked Sendable {
    static let shared = Base44Client()

    private let session: URLSession

    private func makeDecoder() -> JSONDecoder {
        JSONDecoder()
    }

    var baseOrigin: String {
        BrandConfig.shared.appUrl.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    var appId: String {
        BrandConfig.shared.pushAppId
    }

    var apiBase: String {
        "\(baseOrigin)/api/apps/\(appId)"
    }

    var accessToken: String? {
        KeychainStore.read(forKey: "base44_access_token")
    }

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 90
        cfg.httpCookieAcceptPolicy = .always
        cfg.httpShouldSetCookies = true
        self.session = URLSession(configuration: cfg)
    }

    // MARK: - Low-level HTTP Request

    private func buildRequest(
        path: String,
        method: String = "GET",
        queryItems: [URLQueryItem]? = nil,
        body: [String: Any]? = nil,
        fullURL: String? = nil
    ) throws -> URLRequest {
        let raw = fullURL ?? "\(apiBase)\(path)"
        guard var components = URLComponents(string: raw) else { throw Base44Error.invalidURL }
        if let queryItems, !queryItems.isEmpty {
            var existing = components.queryItems ?? []
            existing.append(contentsOf: queryItems)
            components.queryItems = existing
        }
        guard let url = components.url else { throw Base44Error.invalidURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue(appId, forHTTPHeaderField: "X-App-Id")
        req.setValue(baseOrigin, forHTTPHeaderField: "Origin")
        req.setValue("\(baseOrigin)/", forHTTPHeaderField: "Referer")
        if let token = accessToken, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return req
    }

    private func executeData(_ request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw Base44Error.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw Base44Error.networkError("Invalid server response.")
        }

        if http.statusCode == 401 {
            throw Base44Error.unauthorized
        }

        guard (200...299).contains(http.statusCode) else {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let msg = (json["detail"] as? String)
                    ?? (json["error"] as? String)
                    ?? (json["message"] as? String)
                    ?? "Request failed (\(http.statusCode))"
                throw Base44Error.serverError(http.statusCode, msg)
            }
            let text = String(data: data, encoding: .utf8) ?? "Request failed (\(http.statusCode))"
            throw Base44Error.serverError(http.statusCode, String(text.prefix(180)))
        }
        return data
    }

    // MARK: - Auth Endpoints

    func loginWithEmail(email: String, password: String) async throws -> LoginResponse {
        let req = try buildRequest(path: "/auth/login", method: "POST", body: [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ])
        let data = try await executeData(req)
        return try makeDecoder().decode(LoginResponse.self, from: data)
    }

    func registerWithEmail(email: String, password: String, fullName: String?) async throws -> LoginResponse {
        var payload: [String: Any] = [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ]
        if let fullName, !fullName.trimmingCharacters(in: .whitespaces).isEmpty {
            payload["full_name"] = fullName.trimmingCharacters(in: .whitespaces)
        }
        let req = try buildRequest(path: "/auth/register", method: "POST", body: payload)
        let data = try await executeData(req)
        return try makeDecoder().decode(LoginResponse.self, from: data)
    }

    func verifyOTP(email: String, otpCode: String) async throws -> LoginResponse {
        let req = try buildRequest(path: "/auth/verify-otp", method: "POST", body: [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "otp_code": otpCode.trimmingCharacters(in: .whitespacesAndNewlines)
        ])
        let data = try await executeData(req)
        return try makeDecoder().decode(LoginResponse.self, from: data)
    }

    func requestPasswordReset(email: String) async throws {
        let req = try buildRequest(path: "/auth/reset-password-request", method: "POST", body: [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines)
        ])
        _ = try await executeData(req)
    }

    func fetchMe() async throws -> VeritasUser {
        let req = try buildRequest(path: "/entities/User/me", method: "GET")
        let data = try await executeData(req)
        return try makeDecoder().decode(VeritasUser.self, from: data)
    }

    func updateMe(_ payload: [String: Any]) async throws -> VeritasUser {
        let req = try buildRequest(path: "/entities/User/me", method: "PUT", body: payload)
        let data = try await executeData(req)
        return try makeDecoder().decode(VeritasUser.self, from: data)
    }

    // MARK: - Generic Entity CRUD (all 42 Base44 Entities)

    private struct LossyElement<T: Decodable>: Decodable {
        let value: T?
        init(from decoder: Decoder) throws {
            self.value = try? T(from: decoder)
        }
    }

    private struct PaginatedEntityResponse<T: Decodable>: Decodable {
        let items: [LossyElement<T>]?
    }

    func listEntities<T: Decodable>(
        _ entityName: String,
        sort: String? = "-created_date",
        limit: Int = 100,
        filter: [String: Any]? = nil
    ) async throws -> [T] {
        var query: [URLQueryItem] = [URLQueryItem(name: "limit", value: "\(limit)")]
        if let sort, !sort.isEmpty {
            query.append(URLQueryItem(name: "sort", value: sort))
        }
        if let filter, let filterData = try? JSONSerialization.data(withJSONObject: filter),
           let filterStr = String(data: filterData, encoding: .utf8) {
            query.append(URLQueryItem(name: "q", value: filterStr))
        }
        let req = try buildRequest(path: "/entities/\(entityName)", method: "GET", queryItems: query)
        let data = try await executeData(req)
        let dec = makeDecoder()

        if let array = try? dec.decode([T].self, from: data) {
            return array
        }
        if let lossyArray = try? dec.decode([LossyElement<T>].self, from: data) {
            return lossyArray.compactMap(\.value)
        }
        if let wrapped = try? dec.decode(PaginatedEntityResponse<T>.self, from: data), let items = wrapped.items {
            return items.compactMap(\.value)
        }
        throw Base44Error.decodingError("Unable to decode \(entityName) list")
    }

    func createEntity<T: Decodable>(_ entityName: String, data payload: [String: Any]) async throws -> T {
        let req = try buildRequest(path: "/entities/\(entityName)", method: "POST", body: payload)
        let data = try await executeData(req)
        return try makeDecoder().decode(T.self, from: data)
    }

    func updateEntity<T: Decodable>(_ entityName: String, id: String, data payload: [String: Any]) async throws -> T {
        let req = try buildRequest(path: "/entities/\(entityName)/\(id)", method: "PUT", body: payload)
        let data = try await executeData(req)
        return try makeDecoder().decode(T.self, from: data)
    }

    func deleteEntity(_ entityName: String, id: String) async throws {
        let req = try buildRequest(path: "/entities/\(entityName)/\(id)", method: "DELETE")
        _ = try await executeData(req)
    }

    // MARK: - Backend Functions (all 48 Base44 Functions)

    func invokeFunction<T: Decodable>(_ name: String, payload: [String: Any] = [:]) async throws -> T {
        let req = try buildRequest(path: "/functions/\(name)", method: "POST", body: payload)
        let data = try await executeData(req)
        do {
            return try makeDecoder().decode(T.self, from: data)
        } catch {
            throw Base44Error.decodingError(error.localizedDescription)
        }
    }

    func invokeFunctionRaw(_ name: String, payload: [String: Any] = [:]) async throws -> [String: Any] {
        let req = try buildRequest(path: "/functions/\(name)", method: "POST", body: payload)
        let data = try await executeData(req)
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    // MARK: - Core Integrations (InvokeLLM)

    func invokeLLM(prompt: String, model: String? = nil) async throws -> String {
        func extractText(from data: Data) -> String {
            if let str = try? makeDecoder().decode(String.self, from: data), !str.isEmpty {
                return str
            }
            if let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                for key in ["text", "output", "result", "content", "response", "message", "answer", "data"] {
                    if let s = dict[key] as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        return s
                    }
                    if let nested = dict[key] as? [String: Any] {
                        for innerKey in ["text", "output", "content", "response", "message"] {
                            if let s = nested[innerKey] as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                return s
                            }
                        }
                    }
                }
            }
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: CharacterSet(charactersIn: "\" \n\r\t")) ?? ""
        }

        var payload: [String: Any] = ["prompt": prompt]
        if let model, !model.isEmpty { payload["model"] = model }
        do {
            let req = try buildRequest(path: "/integration-endpoints/Core/InvokeLLM", method: "POST", body: payload)
            let data = try await executeData(req)
            let text = extractText(from: data)
            if !text.isEmpty { return text }
        } catch {
            // If an explicit model ID was passed and rejected, retry once with Base44's default model
            if model != nil {
                let fallbackReq = try buildRequest(path: "/integration-endpoints/Core/InvokeLLM", method: "POST", body: ["prompt": prompt])
                let data = try await executeData(fallbackReq)
                let text = extractText(from: data)
                if !text.isEmpty { return text }
            }
            throw error
        }
        throw Base44Error.decodingError("Empty LLM response")
    }

    // MARK: - Base44 Agents REST API

    func createAgentConversation(agentName: String, title: String) async throws -> AgentConversationResponse {
        let req = try buildRequest(path: "/agents/conversations", method: "POST", body: [
            "agent_name": agentName,
            "metadata": ["name": title]
        ])
        let data = try await executeData(req)
        return try makeDecoder().decode(AgentConversationResponse.self, from: data)
    }

    func sendAgentMessage(conversationId: String, content: String) async throws {
        let req = try buildRequest(path: "/agents/conversations/v2/\(conversationId)/messages", method: "POST", body: [
            "role": "user",
            "content": content
        ])
        _ = try await executeData(req)
    }

    func getAgentConversation(conversationId: String) async throws -> AgentConversationResponse {
        let req = try buildRequest(path: "/agents/conversations/\(conversationId)", method: "GET")
        let data = try await executeData(req)
        return try makeDecoder().decode(AgentConversationResponse.self, from: data)
    }

    // MARK: - Direct Bolls.life Bible API (158+ verified Bible translations with clean text stripping)

    func fetchBollsChapter(bookNum: Int, chapter: Int, translation: String) async throws -> [BibleVerse] {
        let bollsCode = await TranslationStore.shared.bollsCode(for: translation)
        let encodedCode = bollsCode.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? bollsCode
        // Use /get-text/ (clean scripture only — never returns editorial RTF comment blocks)
        let urlStr = "https://bolls.life/get-text/\(encodedCode)/\(bookNum)/\(chapter)/"
        guard let url = URL(string: urlStr) else { throw Base44Error.invalidURL }
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw Base44Error.serverError(http.statusCode, "Translation \(translation) is unavailable for this chapter.")
        }
        let raw = try makeDecoder().decode([BollsVerse].self, from: data)

        // Detect copyright/takedown protest notices (e.g. Biblica, Inc. NIV/NVI) so caller falls back cleanly
        if let first = raw.first?.text.lowercased(),
           (first.contains("biblica, inc.") || first.contains("prohibió usar la traducción") || first.contains("prohibited me from using")) {
            throw Base44Error.serverError(451, "Translation \(translation) requires fallback source.")
        }

        var seen = Set<Int>()
        var result: [BibleVerse] = []
        result.reserveCapacity(raw.count)
        for item in raw {
            guard item.verse > 0, !seen.contains(item.verse) else { continue }
            let cleaned = Self.cleanBollsText(item.text)
            guard !cleaned.isEmpty else { continue }
            seen.insert(item.verse)
            result.append(BibleVerse(verse: item.verse, text: cleaned, translation: translation))
        }
        return result.sorted { $0.verse < $1.verse }
    }

    static func cleanBollsText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "<S>[\\s\\S]*?</S>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "<sup[^>]*>[\\s\\S]*?</sup>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "\\[\\[[^\\]]*\\]\\]", with: "", options: .regularExpression)
            .replacingOccurrences(of: "rtf1\\\\[^\\s]+", with: "", options: .regularExpression)
            .replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "[¶§†‡]", with: "", options: .regularExpression)
            .replacingOccurrences(of: "[ \\t]{2,}", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        // If a section heading came before a newline, keep only the actual verse after it
        if let nlRange = text.range(of: "\n") {
            let prefixLen = text.distance(from: text.startIndex, to: nlRange.lowerBound)
            let after = String(text[nlRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if prefixLen > 0 && prefixLen < 120 && after.count > 10 {
                text = after
            }
        }

        // Strip stray single lowercase footnote/acrostic prefix letters (e.g. BTX3 'j ¡YHVH...', 'z Esto...', 'f Bueno...')
        // Never touches real uppercase words ("I ", "A ", "Y ", "O ") or multi-letter words.
        text = text.replacingOccurrences(
            of: "^[a-z]\\s+(?=[A-ZÁÉÍÓÚÜÑ¡¿«\"“‘\\(\\[])",
            with: "",
            options: .regularExpression
        )

        // Also strip leading footnote numbers glued at start like "1 " before a verse
        text = text.replacingOccurrences(
            of: "^\\d+\\s+(?=[A-ZÁÉÍÓÚÜÑ¡¿«\"“‘])",
            with: "",
            options: .regularExpression
        )

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
