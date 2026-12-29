import Foundation
import Testing
@testable import LedgelingsCore

/// What the snippet suggestions never look at, and what they may. Every secret here is made up.
struct SecretFilterTests {
    static func s(_ parts: String...) -> String { parts.joined() }   // Split, so no scanner takes a made-up key for a real one.

    static let secrets: [(String, SecretFilter.Reason)] = [
        // Passwords and tokens, alone.
        ("hunter2", .password), ("Tr0ub4dor&3", .password), ("pa$$word!", .password), ("Summer-2024", .password), ("kx7q9vw2m4np", .password),
        ("pixel-perfect-42", .password), ("Пароль2024", .password), ("  Xk9#mQ2$vL  ", .password), ("\"S3cret!pass\"", .password),
        ("xKqPzWvTbNmA", .password), ("Xk9m\u{200B}Q2vL7p", .password), ("ABCD1-EFGH2-IJKL3-MNOP4", .password), ("P@ssw0rd!", .password),
        ("monkey#blue", .password),
        // Beside other words.
        ("admin Passw0rd!", .password), ("dana.levi@example.com\nHunter2pass", .password), ("wifi: kx7q9vw2m4np", .password),
        ("a1b2c3d4e5 f6g7h8i9j0\nk1l2m3n4o5 p6q7r8s9t0", .password),
        // Said to be one.
        ("password: correct horse", .labelled), ("DB_PASSWORD=swordfish", .labelled), ("export API_KEY=\"abc\"", .labelled), ("пароль: корова", .labelled),
        ("סיסמה: שלום123", .labelled), ("the password is swordfish", .labelled), ("mysqldump --password swordfish shop", .labelled),
        ("curl -u dana:swordfish https://example.com", .labelled), ("Authorization: Basic ZGFuYTpzd29yZGZpc2g=", .labelled),
        ("{\"clientSecret\": \"swordfish\"}", .labelled), ("PIN: 4829", .labelled),
        // API keys, wherever they stand.
        (s("sk-", "proj-abcdefghijkl1234567890"), .apiKey), (s("ghp", "_abcdefghijklmnopqrstuvwxyz0123456789"), .apiKey),
        (s("git clone with ghp", "_abcdefghijklmnopqrst please"), .apiKey), (s("xoxb", "-123456789012-abcdefghijkl"), .apiKey),
        (s("AKIA", "ABCDEFGHIJKLMNOP"), .apiKey), (s("AIza", "SyA-abcdefghijklmnopqrstuvwxyz12345"), .apiKey), (s("sk_", "live_abcdefghijklmnop1234"), .apiKey),
        (s("glpat", "-abcdefghij1234567890"), .apiKey), (s("sk-", "or-v1-0123456789abcdef0123456789abcdef"), .apiKey),
        // Signed tokens and keys.
        (s("eyJ", "hbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.dBjftJeZ4CVPmB92K27u"), .jwt),
        ("-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXk\n-----END OPENSSH PRIVATE KEY-----", .privateKey),
        ("-----BEGIN PRIVATE KEY-----", .privateKey), ("otpauth://totp/Example:dana?secret=JBSWY3DPEHPK3PXP", .privateKey),
        // Hashes.
        ("d41d8cd98f00b204e9800998ecf8427e", .hash), ("da39a3ee5e6b4b0d3255bfef95601890afd80709", .hash),
        ("git show da39a3ee5e6b4b0d3255bfef95601890afd80709", .hash), ("D41D8CD98F00B204E9800998ECF8427E", .hash),
        ("47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=", .hash), ("sha256:9f86d081884c7d659a2feaa0c55ad015a3bf4f1b", .hash),
        ("$2b$12$KIXQJ9q9q9q9q9q9q9q9qu", .hash), ("550e8400-e29b-41d4-a716-446655440000", .hash),
        // Card numbers (test numbers every payment service prints).
        ("4111 1111 1111 1111", .card), ("5555-5555-5555-4444", .card), ("378282246310005", .card), ("card 4111 1111 1111 1111 12/27 Dana Levi", .card),
        // One-time codes.
        ("4829", .oneTimeCode), ("482913", .oneTimeCode), ("482 913", .oneTimeCode), ("48291357", .oneTimeCode), ("G-482913", .oneTimeCode),
        ("Your code is 482913. Do not share it.", .oneTimeCode), ("Ваш код: 4829", .oneTimeCode), ("482913 is your Example login", .oneTimeCode),
        // Links with a key in them.
        ("https://dana:swordfish@example.com/", .link), ("https://example.com/reset-password/Qk3vT9xLm2", .link),
        ("https://example.com/file?X-Amz-Signature=abcdef", .link), ("https://zoom.example/j/98765432101?pwd=abcd1234", .link),
        ("Join here: https://example.com/in?token=abcdef", .link), (s("https://hooks.", "slack.com/services/T000/B000/XXXX"), .link),
        ("https://example.com/open?x=aB3xK9mQ2vL7pR4tZ8wN", .link),
        ("legal winner thank year wave sausage worth useful legal winner thank yellow", .recoveryPhrase),
    ]

    static let ordinary = [
        "Thanks, I will have a look today and write back in the evening.",
        "Best regards,\nDana Levi\nPixel Works, 3rd floor",
        "12 Herzl Street, apt. 4, Tel Aviv 6350671",
        "ул. Ленина, д. 12, кв. 4, Москва",
        "היי, תודה רבה! אחזור אליך מחר בבוקר",
        "Спасибо! Посмотрю сегодня и отвечу вечером.",
        "dana.levi@example.com", "dana.levi+shop24@example.com",
        "+972 54-123-4567", "(03) 123-4567 ext. 12", "2026-12-29 14:30",
        "git fetch origin && git rebase origin/main",
        "git checkout feat/dev3-snippet-suggestions", "feat/dev3-snippet-suggestions",
        "docker run --rm -it node:22.4-alpine3.20 sh", "npm install react@18.2.0", "swift test --filter SecretFilterTests",
        "for f in *.png; do sips -Z 640 \"$f\"; done",
        "const sleep = (ms) => new Promise(r => setTimeout(r, ms));", "SELECT id, name FROM users WHERE active = 1 ORDER BY name;",
        "https://github.com/example/game/pulls", "https://docs.google.com/document/d/1AbCdEfGhIjKlMnOpQrStUvWxYz0123456789abcde/edit",
        "https://www.youtube.com/watch?v=dQw4w9WgXcQ", "Docs: https://example.com/guide?lang=en#setup",
        "~/Library/Application Support/Ledgelings", "/usr/local/bin/python3.12", "Sources/Ledgelings/ClipBook.swift", "example.com/pricing",
        "getUserByIdOrFail", "correct", "Thanks!", "@danalevi", "fix-login-race",
        "Meeting moved to 15:00, room 204. Bring the Q3 numbers (about 1200 rows).",
        "The author of the compass article passed the tokenizer chapter on.",
        "Order 66 shipped, 3 items, 149.90 ILS", "IBAN GB82 WEST 1234 5698 7654 32",
        "- [ ] tests\n- [ ] docs\n- [ ] version", "¯\\_(ツ)_/¯", "",
    ]

    @Test(arguments: secrets.indices) func aSecretIsSkipped(_ i: Int) {
        let (text, reason) = Self.secrets[i]
        #expect(SecretFilter.reason(text) == reason, "\(text)")
    }

    @Test(arguments: ordinary) func ordinaryTextIsKept(_ text: String) {
        #expect(SecretFilter.reason(text) == nil, "\(text)")
    }

    @Test func whatAnAppMarkedOrTheOwnerProtectedIsSkippedWhateverItSays() {
        for type in ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType", "ExcludeClipboardContentFromMonitorProcessing"] {
            #expect(SecretFilter.reason("an ordinary sentence", types: ["public.utf8-plain-text", type]) == .marked)
        }
        var secret = Clipboard.Snippet(title: "Gate", protected: true)
        secret.seal("open sesame please")
        let book = Clipboard.SnippetBook(folders: [.init(title: "Home", snippets: [secret])])
        #expect(SecretFilter.reason("open sesame please") == nil, "words alone say nothing")
        #expect(SecretFilter.reason("open sesame please", snippets: book) == .protected)
        #expect(SecretFilter.reason("  open sesame please\n", snippets: book) == .protected, "with a space around it too")
    }

    @Test func everyReasonHasALabelThatGivesNothingAway() {
        #expect(Set(SecretFilter.Reason.allCases.map(\.label)).count == SecretFilter.Reason.allCases.count)
        #expect(Set(Self.secrets.map(\.1)).union([.marked, .protected]) == Set(SecretFilter.Reason.allCases), "each is tried above")
    }

    /// Known holes, written down so nobody takes the filter for more than it is.
    @Test func whatItCanMiss() {
        for text in ["correct horse battery staple", "sunshine", "https://example.com/s/Qk3vT9xLm2", "the gate opens with blue falcon"] {
            #expect(SecretFilter.reason(text) == nil, "\(text): caught now? Say so in SPEC §7.11.2")
        }
    }
}
