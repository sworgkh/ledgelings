using R = Ledgelings.Core.SecretFilter.Reason;

namespace Ledgelings.Core.Tests;

/// <summary>What the snippet suggestions never look at, and what they may: the Mac's cases. Every secret here is made up.</summary>
public class SecretFilterTests
{
    private static string S(params string[] parts) => string.Concat(parts);     // split, so no scanner takes a made-up key for a real one

    internal static readonly (string Text, R Reason)[] Secrets =
    {
        // Passwords and tokens, alone.
        ("hunter2", R.Password), ("Tr0ub4dor&3", R.Password), ("pa$$word!", R.Password), ("Summer-2024", R.Password), ("kx7q9vw2m4np", R.Password),
        ("pixel-perfect-42", R.Password), ("Пароль2024", R.Password), ("  Xk9#mQ2$vL  ", R.Password), ("\"S3cret!pass\"", R.Password),
        ("xKqPzWvTbNmA", R.Password), ("Xk9m\u200BQ2vL7p", R.Password), ("ABCD1-EFGH2-IJKL3-MNOP4", R.Password), ("P@ssw0rd!", R.Password),
        ("monkey#blue", R.Password),
        // Beside other words.
        ("admin Passw0rd!", R.Password), ("dana.levi@example.com\nHunter2pass", R.Password), ("wifi: kx7q9vw2m4np", R.Password),
        ("a1b2c3d4e5 f6g7h8i9j0\nk1l2m3n4o5 p6q7r8s9t0", R.Password),
        // Said to be one.
        ("password: correct horse", R.Labelled), ("DB_PASSWORD=swordfish", R.Labelled), ("export API_KEY=\"abc\"", R.Labelled), ("пароль: корова", R.Labelled),
        ("סיסמה: שלום123", R.Labelled), ("the password is swordfish", R.Labelled), ("mysqldump --password swordfish shop", R.Labelled),
        ("curl -u dana:swordfish https://example.com", R.Labelled), ("Authorization: Basic ZGFuYTpzd29yZGZpc2g=", R.Labelled),
        ("{\"clientSecret\": \"swordfish\"}", R.Labelled), ("PIN: 4829", R.Labelled),
        // API keys, wherever they stand.
        (S("sk-", "proj-abcdefghijkl1234567890"), R.ApiKey), (S("ghp", "_abcdefghijklmnopqrstuvwxyz0123456789"), R.ApiKey),
        (S("git clone with ghp", "_abcdefghijklmnopqrst please"), R.ApiKey), (S("xoxb", "-123456789012-abcdefghijkl"), R.ApiKey),
        (S("AKIA", "ABCDEFGHIJKLMNOP"), R.ApiKey), (S("AIza", "SyA-abcdefghijklmnopqrstuvwxyz12345"), R.ApiKey), (S("sk_", "live_abcdefghijklmnop1234"), R.ApiKey),
        (S("glpat", "-abcdefghij1234567890"), R.ApiKey), (S("sk-", "or-v1-0123456789abcdef0123456789abcdef"), R.ApiKey),
        // Signed tokens and keys.
        (S("eyJ", "hbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.dBjftJeZ4CVPmB92K27u"), R.Jwt),
        ("-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXk\n-----END OPENSSH PRIVATE KEY-----", R.PrivateKey),
        ("-----BEGIN PRIVATE KEY-----", R.PrivateKey), ("otpauth://totp/Example:dana?secret=JBSWY3DPEHPK3PXP", R.PrivateKey),
        // Hashes.
        ("d41d8cd98f00b204e9800998ecf8427e", R.Hash), ("da39a3ee5e6b4b0d3255bfef95601890afd80709", R.Hash),
        ("git show da39a3ee5e6b4b0d3255bfef95601890afd80709", R.Hash), ("D41D8CD98F00B204E9800998ECF8427E", R.Hash),
        ("47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=", R.Hash), ("sha256:9f86d081884c7d659a2feaa0c55ad015a3bf4f1b", R.Hash),
        ("$2b$12$KIXQJ9q9q9q9q9q9q9q9qu", R.Hash), ("550e8400-e29b-41d4-a716-446655440000", R.Hash),
        // Card numbers (test numbers every payment service prints).
        ("4111 1111 1111 1111", R.Card), ("5555-5555-5555-4444", R.Card), ("378282246310005", R.Card), ("card 4111 1111 1111 1111 12/27 Dana Levi", R.Card),
        // One-time codes.
        ("4829", R.OneTimeCode), ("482913", R.OneTimeCode), ("482 913", R.OneTimeCode), ("48291357", R.OneTimeCode), ("G-482913", R.OneTimeCode),
        ("Your code is 482913. Do not share it.", R.OneTimeCode), ("Ваш код: 4829", R.OneTimeCode), ("482913 is your Example login", R.OneTimeCode),
        // Links with a key in them.
        ("https://dana:swordfish@example.com/", R.Link), ("https://example.com/reset-password/Qk3vT9xLm2", R.Link),
        ("https://example.com/file?X-Amz-Signature=abcdef", R.Link), ("https://zoom.example/j/98765432101?pwd=abcd1234", R.Link),
        ("Join here: https://example.com/in?token=abcdef", R.Link), (S("https://hooks.", "slack.com/services/T000/B000/XXXX"), R.Link),
        ("https://example.com/open?x=aB3xK9mQ2vL7pR4tZ8wN", R.Link),
        ("legal winner thank year wave sausage worth useful legal winner thank yellow", R.RecoveryPhrase),
    };

    private static readonly string[] ordinary =
    {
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
    };

    [Fact]
    public void ASecretIsSkipped()
    {
        foreach (var (text, reason) in Secrets) Assert.True(SecretFilter.ReasonFor(text) == reason, $"{text}: {SecretFilter.ReasonFor(text)}");
    }

    [Fact]
    public void OrdinaryTextIsKept()
    {
        foreach (var text in ordinary) Assert.True(SecretFilter.ReasonFor(text) is null, $"{text}: {SecretFilter.ReasonFor(text)}");
    }

    [Fact]
    public void WhatAnAppMarkedOrTheOwnerProtectedIsSkippedWhateverItSays()
    {
        Assert.Equal(R.Marked, SecretFilter.ReasonFor("an ordinary sentence", new[] { "Text", "ExcludeClipboardContentFromMonitorProcessing" }));
        var book = new Clipboard.SnippetBook();
        book.Add(Clipboard.Snippet.Make("Gate", isProtected: true).Sealed("open sesame please"));
        Assert.Null(SecretFilter.ReasonFor("open sesame please"));
        Assert.Equal(R.Protected, SecretFilter.ReasonFor("  open sesame please\r\n", snippets: book));
    }
}
