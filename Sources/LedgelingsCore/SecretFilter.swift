import Foundation

/// Whether a copied text could be a secret: a password, a key, a code, a card number.
///
/// The snippet suggestions (`SnippetSuggest`) run it over every copy before anything else
/// looks at one: what it names is never counted, never shown to a model, not even one on
/// this computer. It would rather leave out an ordinary text than let a secret through:
/// the price of a wrong guess is one suggestion less.
///
/// What it cannot know: a password made of plain words ("correct horse battery staple"
/// typed as a sentence), a secret said in prose with none of the usual words beside it,
/// a link that is itself the key. See SPEC §7.11.2.
public enum SecretFilter {
    /// Why a copy was left out. Said by name, never with the text.
    public enum Reason: String, CaseIterable, Sendable {
        case marked, protected, privateKey, jwt, apiKey, labelled, link, card, oneTimeCode, recoveryPhrase, hash, password

        /// For `--snippet-suggest`: "looks like a token". In English, as every trace is.
        public var label: String {
            switch self {
            case .marked: "marked as secret by the app it was copied in"
            case .protected: "a protected snippet's words"
            case .privateKey: "looks like a private key"
            case .jwt: "looks like a signed token (JWT)"
            case .apiKey: "looks like an API key"
            case .labelled: "says it is a password or a key"
            case .link: "a link with a secret in it"
            case .card: "looks like a card number"
            case .oneTimeCode: "looks like a one-time code"
            case .recoveryPhrase: "looks like a recovery phrase"
            case .hash: "looks like a hash"
            case .password: "looks like a password or a token"
            }
        }
    }

    /// Why `text` must not be looked at any further, or nil for ordinary text. `types` are the
    /// clipboard types it came with, when known; `snippets` hold the protected ones' fingerprints.
    public static func reason(_ text: String, types: [String] = [], snippets: Clipboard.SnippetBook = .init()) -> Reason? {
        if types.contains(where: Clipboard.concealedTypes.contains) || types.contains(where: Clipboard.windowsConcealedFormats.contains) { return .marked }
        let clean = plain(text)
        if snippets.secret(matching: text) != nil || snippets.secret(matching: clean) != nil { return .protected }
        guard !clean.isEmpty else { return nil }

        // Wherever they stand in the text.
        if matches(privateKeys, clean) { return .privateKey }
        if matches(jwts, clean) { return .jwt }
        if matches(keyPrefixes, clean) { return .apiKey }
        // Links are read by their own rules, then taken out: an id in a path is no password.
        for link in found(links, clean) where linkHoldsSecret(link) { return .link }
        let unlinked = replace(links, clean)
        if matches(labels, unlinked) || matches(flags, unlinked) || matches(bearer, unlinked) { return .labelled }
        if matches(passwordHashes, unlinked) || matches(longHex, clean) { return .hash }

        let rest = replace(emails, unlinked)
        if rest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
        if holdsCard(rest) { return .card }
        if matches(wholeCode, clean) || matches(saidCode, rest) { return .oneTimeCode }
        if isRecoveryPhrase(clean) { return .recoveryPhrase }

        let words = rest.split(whereSeparator: \.isWhitespace).map { unwrap(String($0)) }.filter { !$0.isEmpty }
        for word in words {
            if matches(uuid, word) || isDigest(word) { return .hash }
            if isRandom(word) { return .password }
        }
        // One word on its own, or one beside a name or an address: a password's own shape.
        if words.count == 1, isPasswordShaped(words[0]) { return .password }
        if words.count <= 3, words.contains(where: isStrongPassword) { return .password }
        return nil
    }

    // MARK: Patterns

    /// Made of strings on purpose: Windows' `SecretFilter.cs` has the same ones.
    private static func regex(_ pattern: String, _ options: NSRegularExpression.Options = [.caseInsensitive]) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern, options: options)
    }

    static let privateKeys = regex(#"-----BEGIN [A-Z0-9 ]*(PRIVATE KEY|PGP MESSAGE)|PuTTY-User-Key-File|AGE-SECRET-KEY-|openssh-key-v1|otpauth(-migration)?://"#)
    static let jwts = regex(#"eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{4,}"#, [])
    /// The first letters services give their keys, and enough after them to be one.
    static let keyPrefixes = regex(#"(?<![A-Za-z0-9])((sk|pk|rk)[-_][A-Za-z0-9_-]{12,}|gh[pousr]_[A-Za-z0-9]{10,}|github_pat_[A-Za-z0-9_]{10,}|glpat-[A-Za-z0-9_-]{10,}|xox[abeoprs]-[A-Za-z0-9-]{8,}|xapp-[A-Za-z0-9-]{8,}|(AKIA|ASIA|AROA|AIDA)[A-Z0-9]{12,}|AIza[A-Za-z0-9_-]{20,}|ya29\.[A-Za-z0-9_-]{10,}|GOCSPX-[A-Za-z0-9_-]{10,}|npm_[A-Za-z0-9]{10,}|pypi-[A-Za-z0-9_-]{10,}|hf_[A-Za-z0-9]{10,}|gsk_[A-Za-z0-9]{10,}|xai-[A-Za-z0-9]{10,}|r8_[A-Za-z0-9]{10,}|SG\.[A-Za-z0-9_-]{10,}|do[opr]_v1_[a-f0-9]{10,}|shp(at|ca|pa|ss)_[A-Za-z0-9]{10,}|whsec_[A-Za-z0-9]{10,}|lin_api_[A-Za-z0-9]{10,}|fig[do]_[A-Za-z0-9_-]{10,}|sq0[a-z]{3}-[A-Za-z0-9_-]{10,}|key-[a-f0-9]{20,}|AC[a-f0-9]{32}|dapi[a-f0-9]{20,}|hv[bs]\.[A-Za-z0-9_-]{10,})"#, [])
    /// "password: …", `DB_PASS=…`, "токен — …": the word says what follows it.
    static let labels = regex(#"((password|passwd|passphrase|passcode|secret|token|api[-_ ]?key|access[-_ ]?key|private[-_ ]?key|client[-_ ]?secret|credentials?|contraseña|passwort|kennwort|mot de passe|пароль|пароля|секрет|токен|סיסמה|סיסמא|סיסמת)[\w-]*|(?<![a-z])(pass|pwd|pw|auth|pin|cvv|cvc)(?![a-z])[\w-]*|(?<![a-z])pin code)["'’]?\s*([:=–—]|\s-\s|\s(is|are|это|היא|הוא)\s)\s*["'“]?\S{3,}"#)
    /// A command given its password: `--password x`, `--token=x`, `-u name:x`, `sshpass -p x`.
    static let flags = regex(#"(?<!\S)(--?(password|passwd|pass|token|secret|api-?key|access-?key|auth)[ =]\S|-u\s+\S+:\S+|sshpass\s+-p|mysql\b.*\s-p\S)"#)
    static let bearer = regex(#"authorization["']?\s*[:=]|(?<![a-z])bearer\s+(?=\S*\d)\S{8,}"#)
    /// What a password is stored as: bcrypt, argon2, crypt(3), `sha256:…`, `sha512-…=`.
    static let passwordHashes = regex(#"\$(2[abxy]?|argon2(id|i|d)?|scrypt|pbkdf2[-\w]*|[156y])\$\S{8,}|(?<![a-z0-9])(md5|sha-?(1|224|256|384|512))[-:=]\s*[A-Za-z0-9+/]{20,}"#)
    static let longHex = regex(#"(?<![A-Za-z0-9])(0x)?(?=[a-f]*\d)[a-f0-9]{32,}(?![A-Za-z0-9])"#)
    static let uuid = regex(#"^\{?[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}\}?$"#)
    static let links = regex(#"[a-z][a-z0-9+.-]*://[^\s<>"'`]+"#)
    static let emails = regex(#"(?<!\S)["'<(]?(mailto:)?[\p{L}0-9._%+-]+@[\p{L}0-9-]+(\.[\p{L}0-9-]+)*\.\p{L}{2,}[>"'),;.]?(?!\S)"#)
    /// Nothing but 4 to 8 digits, however they are spaced: 482 913, 48-29-13, G-482913.
    static let wholeCode = regex(#"^([a-z]{1,2}-)?\d([ -]?\d){3,7}$"#)
    /// "Your code is 4829", "PIN 4829".
    static let saidCode = regex(#"(?<!\p{L})(code|otp|pin|passcode|verification|2fa|код|пин|קוד)(?!\p{L})\D{0,24}\d([ -]?\d){3,7}(?!\d)|(?<!\d)\d{4,8}\s+(is your|— ваш|- ваш)"#)
    static let digits = regex(#"(?<![\d+])\d(?:[ -]?\d){12,18}(?!\d)"#)

    static func matches(_ r: NSRegularExpression, _ s: String) -> Bool {
        r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }

    static func found(_ r: NSRegularExpression, _ s: String) -> [String] {
        r.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { Range($0.range, in: s).map { String(s[$0]) } }
    }

    private static func replace(_ r: NSRegularExpression, _ s: String) -> String {
        r.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: " ")
    }

    /// Trimmed, with the marks nobody sees taken out: a zero-width space inside a key would hide it.
    static func plain(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { $0.properties.generalCategory != .format }))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The word without the quotes, brackets and full stops around it.
    static func unwrap(_ word: String) -> String {
        word.trimmingCharacters(in: CharacterSet(charactersIn: "\"'`“”‘’«»()[]{}<>,;:."))
    }

    // MARK: Links

    /// Names of link parameters whose value is a key.
    static let secretParameters: Set<String> = [
        "token", "access_token", "refresh_token", "id_token", "auth", "authtoken", "key", "apikey", "api_key", "secret", "client_secret",
        "sig", "signature", "x-amz-signature", "x-amz-credential", "x-goog-signature", "password", "passwd", "pass", "pwd", "code", "otp", "ticket",
        "session", "sessionid", "sid", "jwt", "credential", "credentials", "invite", "magic",
    ]

    static func linkHoldsSecret(_ link: String) -> Bool {
        guard let start = link.range(of: "://") else { return false }
        let afterScheme = link[start.upperBound...]
        let hostEnd = afterScheme.firstIndex { "/?#".contains($0) } ?? afterScheme.endIndex
        let authority = afterScheme[..<hostEnd].lowercased(), tail = afterScheme[hostEnd...]
        // https://user:password@host
        if let at = authority.lastIndex(of: "@"), authority[..<at].contains(":") { return true }
        // An address that is itself the key: whoever has it can post.
        if authority.hasSuffix("hooks.slack.com") || (authority.contains("discord") && tail.contains("/webhooks/")) || tail.lowercased().contains("/webhook") { return true }
        let pathEnd = tail.firstIndex { "?#".contains($0) } ?? tail.endIndex
        let path = tail[..<pathEnd].split(separator: "/").map(String.init)
        for pair in tail[pathEnd...].split(whereSeparator: { "?#&;".contains($0) }) {
            let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
            if parts.count == 2, secretParameters.contains(parts[0].lowercased()), parts[1].count >= 4 { return true }
            let value = parts.last ?? ""
            if value.count >= 20, isDigest(value) || isRandom(value) { return true }
        }
        // …/reset-password/Qk3…: a link that lets in whoever opens it.
        let letsIn = ["reset", "verify", "confirm", "magic", "invite", "activate", "login", "signin", "auth", "join"]
        if let at = path.firstIndex(where: { part in letsIn.contains { part.lowercased().contains($0) } }) {
            return path[(at + 1)...].contains { $0.count >= 8 && $0.contains(where: \.isNumber) && $0.contains(where: \.isLetter) }
        }
        return false
    }

    // MARK: Numbers

    /// 13 to 19 digits, spaced as on a card, that pass the check every card number does.
    static func holdsCard(_ text: String) -> Bool {
        found(digits, text).contains { run in
            let n = run.compactMap(\.wholeNumberValue)
            // An expiry date typed after the number runs into it: its first 14, 15, 16 or 19 digits are tried too.
            return (2...6).contains(n[0]) && Set([14, 15, 16, 19, n.count]).contains { $0 <= n.count && luhn(Array(n.prefix($0))) }
        }
    }

    static func luhn(_ digits: [Int]) -> Bool {
        let sum = digits.reversed().enumerated().reduce(0) { sum, d in
            let doubled = d.offset % 2 == 1 ? d.element * 2 : d.element
            return sum + (doubled > 9 ? doubled - 9 : doubled)
        }
        return sum > 0 && sum % 10 == 0
    }

    /// 12, 15, 18, 21 or 24 short lowercase words and nothing else: a wallet's recovery phrase.
    /// A sentence that long has a comma, a capital, or an "a", "is" or "of" in it.
    static func isRecoveryPhrase(_ text: String) -> Bool {
        let words = text.split(whereSeparator: \.isWhitespace)
        return [12, 15, 18, 21, 24].contains(words.count) && words.allSatisfy { (3...8).contains($0.count) && $0.allSatisfy { ("a"..."z").contains($0) } }
    }

    // MARK: Words

    private struct Make {
        var lower = 0, upper = 0, digit = 0, symbol = 0, hard = 0
        /// How often it goes from a letter to a digit or back.
        var turns = 0
        var letters: Int { lower + upper }

        init(_ word: String) {
            var last: Bool?
            for c in word {
                if c.isNumber { digit += 1 } else if c.isLetter { if c.isUppercase { upper += 1 } else { lower += 1 } } else {
                    symbol += 1
                    if "!#$%^&*~?+=|".contains(c) { hard += 1 }
                    continue
                }
                if let last, last != c.isNumber { turns += 1 }
                last = c.isNumber
            }
        }
    }

    /// Base64 of a digest's or a key's length: long, all three kinds of character, well mixed.
    static func isDigest(_ word: String) -> Bool {
        guard word.count >= 20, !isPlace(word), word.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+/_-=".contains($0)) }) else { return false }
        let m = Make(word)
        return m.lower > 0 && m.upper > 0 && m.digit > 0 && m.turns >= 4
    }

    /// Letters and digits shuffled together inside one piece of the word: kx7q9vw2m4, 7d9f8b6c5d. Also the
    /// groups of a licence key, and a run of letters whose case jumps about.
    static func isRandom(_ word: String) -> Bool {
        if matches(licence, word), word.contains(where: \.isNumber), word.contains(where: \.isLetter) { return true }
        return word.split { "-_.:/@=,;()[]{}'\"".contains($0) }.contains { piece in
            let m = Make(String(piece))
            if piece.count >= 8, m.letters > 0, m.digit > 0, m.turns >= 3 { return true }
            // getUserByIdOrFail is words; xKqPzWvTbNmA is not: its capitals come too close together.
            return piece.count >= 12 && m.upper >= 4 && m.lower >= 4 && Double(piece.count) / Double(m.upper) < 2.3
        }
    }
    static let licence = regex(#"^([A-Z0-9]{4,8}-){2,}[A-Z0-9]{4,8}$"#, [])

    /// A path, a file or a site's name without `https://`: a place, not a password.
    static func isPlace(_ word: String) -> Bool { matches(places, word) }
    static let places = regex(#"^(~|\.{1,2})?/[^\s!#$%^&*?|]*$|^[a-z]:\\\S*$|^[a-z][a-z0-9_.-]*(/[a-z0-9_.-]+)+/?$|^([a-z0-9-]+\.)+[a-z]{2,}(:\d+)?(/\S*)?$"#, [])

    /// The whole copy is this one word, and it is made as passwords are: letters with digits, or
    /// with one of `!#$%^&*~?+=|` inside.
    static func isPasswordShaped(_ word: String) -> Bool {
        guard word.count >= 4, !isPlace(word) else { return false }
        // @name, #channel, "Thanks!": the mark belongs to the writing, not to the word.
        let core = word.drop { "@#".contains($0) }.trimmingCharacters(in: CharacterSet(charactersIn: "!?…"))
        let m = Make(core)
        return m.letters > 0 && (m.digit > 0 || m.hard > 0)
    }

    /// Beside a name or an address: only what could hardly be anything else.
    static func isStrongPassword(_ word: String) -> Bool {
        guard word.count >= 8, !isPlace(word) else { return false }
        let m = Make(word)
        return m.letters > 0 && m.digit > 0 && (m.hard > 0 || (m.upper > 0 && m.lower > 0 && !word.contains("-")))
    }
}
