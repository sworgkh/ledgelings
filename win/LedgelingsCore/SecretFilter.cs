using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace Ledgelings.Core;

/// <summary>
/// Whether a copied text could be a secret (SPEC §7.11.2), the Mac's <c>SecretFilter.swift</c>, pattern for pattern: a
/// password, a key, a code, a card number. The snippet suggestions run it over every copy before anything else looks at one:
/// what it names is never counted, never shown to a model, not even one on this computer. It would rather leave out an
/// ordinary text than let a secret through.
/// </summary>
public static class SecretFilter
{
    /// <summary>Why a copy was left out. Said by name, never with the text.</summary>
    public enum Reason { Marked, Protected, PrivateKey, Jwt, ApiKey, Labelled, Link, Card, OneTimeCode, RecoveryPhrase, Hash, Password }

    /// <summary>Why <paramref name="text"/> must not be looked at any further, or null for ordinary text.</summary>
    public static Reason? ReasonFor(string text, IEnumerable<string>? types = null, Clipboard.SnippetBook? snippets = null)
    {
        if (types?.Any(t => Clipboard.ConcealedTypes.Contains(t) || Clipboard.WindowsConcealedFormats.Contains(t)) == true) return Reason.Marked;
        var clean = Plain(text);
        if (snippets?.SecretMatching(text) is not null || snippets?.SecretMatching(clean) is not null) return Reason.Protected;
        if (clean.Length == 0) return null;

        // Wherever they stand in the text.
        if (PrivateKeys.IsMatch(clean)) return Reason.PrivateKey;
        if (Jwts.IsMatch(clean)) return Reason.Jwt;
        if (KeyPrefixes.IsMatch(clean)) return Reason.ApiKey;
        // Links are read by their own rules, then taken out: an id in a path is no password.
        if (Links.Matches(clean).Any(m => LinkHoldsSecret(m.Value))) return Reason.Link;
        var unlinked = Links.Replace(clean, " ");
        if (Labels.IsMatch(unlinked) || Flags.IsMatch(unlinked) || Bearer.IsMatch(unlinked)) return Reason.Labelled;
        if (PasswordHashes.IsMatch(unlinked) || LongHex.IsMatch(clean)) return Reason.Hash;

        var rest = Emails.Replace(unlinked, " ");
        if (string.IsNullOrWhiteSpace(rest)) return null;
        if (HoldsCard(rest)) return Reason.Card;
        if (WholeCode.IsMatch(clean) || SaidCode.IsMatch(rest)) return Reason.OneTimeCode;
        if (IsRecoveryPhrase(clean)) return Reason.RecoveryPhrase;

        var words = Split(rest).Select(Unwrap).Where(w => w.Length > 0).ToList();
        foreach (var word in words)
        {
            if (Uuid.IsMatch(word) || IsDigest(word)) return Reason.Hash;
            if (IsRandom(word)) return Reason.Password;
        }
        // One word on its own, or one beside a name or an address: a password's own shape.
        if (words.Count == 1 && IsPasswordShaped(words[0])) return Reason.Password;
        return words.Count <= 3 && words.Any(IsStrongPassword) ? Reason.Password : null;
    }

    // MARK: Patterns, the Mac's

    private static Regex Make(string pattern, bool exact = false) =>
        new(pattern, RegexOptions.CultureInvariant | (exact ? RegexOptions.None : RegexOptions.IgnoreCase));

    private static readonly Regex PrivateKeys = Make("""-----BEGIN [A-Z0-9 ]*(PRIVATE KEY|PGP MESSAGE)|PuTTY-User-Key-File|AGE-SECRET-KEY-|openssh-key-v1|otpauth(-migration)?://""");
    private static readonly Regex Jwts = Make("""eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{4,}""", exact: true);
    private static readonly Regex KeyPrefixes = Make("""(?<![A-Za-z0-9])((sk|pk|rk)[-_][A-Za-z0-9_-]{12,}|gh[pousr]_[A-Za-z0-9]{10,}|github_pat_[A-Za-z0-9_]{10,}|glpat-[A-Za-z0-9_-]{10,}|xox[abeoprs]-[A-Za-z0-9-]{8,}|xapp-[A-Za-z0-9-]{8,}|(AKIA|ASIA|AROA|AIDA)[A-Z0-9]{12,}|AIza[A-Za-z0-9_-]{20,}|ya29\.[A-Za-z0-9_-]{10,}|GOCSPX-[A-Za-z0-9_-]{10,}|npm_[A-Za-z0-9]{10,}|pypi-[A-Za-z0-9_-]{10,}|hf_[A-Za-z0-9]{10,}|gsk_[A-Za-z0-9]{10,}|xai-[A-Za-z0-9]{10,}|r8_[A-Za-z0-9]{10,}|SG\.[A-Za-z0-9_-]{10,}|do[opr]_v1_[a-f0-9]{10,}|shp(at|ca|pa|ss)_[A-Za-z0-9]{10,}|whsec_[A-Za-z0-9]{10,}|lin_api_[A-Za-z0-9]{10,}|fig[do]_[A-Za-z0-9_-]{10,}|sq0[a-z]{3}-[A-Za-z0-9_-]{10,}|key-[a-f0-9]{20,}|AC[a-f0-9]{32}|dapi[a-f0-9]{20,}|hv[bs]\.[A-Za-z0-9_-]{10,})""", exact: true);
    private static readonly Regex Labels = Make("""((password|passwd|passphrase|passcode|secret|token|api[-_ ]?key|access[-_ ]?key|private[-_ ]?key|client[-_ ]?secret|credentials?|contraseña|passwort|kennwort|mot de passe|пароль|пароля|секрет|токен|סיסמה|סיסמא|סיסמת)[\w-]*|(?<![a-z])(pass|pwd|pw|auth|pin|cvv|cvc)(?![a-z])[\w-]*|(?<![a-z])pin code)["'’]?\s*([:=–—]|\s-\s|\s(is|are|это|היא|הוא)\s)\s*["'“]?\S{3,}""");
    private static readonly Regex Flags = Make("""(?<!\S)(--?(password|passwd|pass|token|secret|api-?key|access-?key|auth)[ =]\S|-u\s+\S+:\S+|sshpass\s+-p|mysql\b.*\s-p\S)""");
    private static readonly Regex Bearer = Make("""authorization["']?\s*[:=]|(?<![a-z])bearer\s+(?=\S*\d)\S{8,}""");
    private static readonly Regex PasswordHashes = Make("""\$(2[abxy]?|argon2(id|i|d)?|scrypt|pbkdf2[-\w]*|[156y])\$\S{8,}|(?<![a-z0-9])(md5|sha-?(1|224|256|384|512))[-:=]\s*[A-Za-z0-9+/]{20,}""");
    private static readonly Regex LongHex = Make("""(?<![A-Za-z0-9])(0x)?(?=[a-f]*\d)[a-f0-9]{32,}(?![A-Za-z0-9])""");
    private static readonly Regex Uuid = Make("""^\{?[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}\}?$""");
    private static readonly Regex Links = Make("""[a-z][a-z0-9+.-]*://[^\s<>"'`]+""");
    private static readonly Regex Emails = Make("""(?<!\S)["'<(]?(mailto:)?[\p{L}0-9._%+-]+@[\p{L}0-9-]+(\.[\p{L}0-9-]+)*\.\p{L}{2,}[>"'),;.]?(?!\S)""");
    private static readonly Regex WholeCode = Make("""^([a-z]{1,2}-)?\d([ -]?\d){3,7}$""");
    private static readonly Regex SaidCode = Make("""(?<!\p{L})(code|otp|pin|passcode|verification|2fa|код|пин|קוד)(?!\p{L})\D{0,24}\d([ -]?\d){3,7}(?!\d)|(?<!\d)\d{4,8}\s+(is your|— ваш|- ваш)""");
    private static readonly Regex Digits = Make("""(?<![\d+])\d(?:[ -]?\d){12,18}(?!\d)""");
    private static readonly Regex Licence = Make("""^([A-Z0-9]{4,8}-){2,}[A-Z0-9]{4,8}$""", exact: true);
    private static readonly Regex Places = Make("""^(~|\.{1,2})?/[^\s!#$%^&*?|]*$|^[a-z]:\\\S*$|^[a-z][a-z0-9_.-]*(/[a-z0-9_.-]+)+/?$|^([a-z0-9-]+\.)+[a-z]{2,}(:\d+)?(/\S*)?$""", exact: true);

    internal static string[] Split(string text) => text.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries);

    /// <summary>Trimmed, with the marks nobody sees taken out: a zero-width space inside a key would hide it.</summary>
    internal static string Plain(string text)
    {
        var sb = new StringBuilder(text.Length);
        foreach (var rune in text.EnumerateRunes()) if (Rune.GetUnicodeCategory(rune) != UnicodeCategory.Format) sb.Append(rune);
        return sb.ToString().Trim();
    }

    /// <summary>The word without the quotes, brackets and full stops around it.</summary>
    internal static string Unwrap(string word) => word.Trim("\"'`“”‘’«»()[]{}<>,;:.".ToCharArray());

    // MARK: Links

    /// <summary>Names of link parameters whose value is a key.</summary>
    private static readonly HashSet<string> secretParameters = new()
    {
        "token", "access_token", "refresh_token", "id_token", "auth", "authtoken", "key", "apikey", "api_key", "secret", "client_secret", "sig", "signature", "x-amz-signature", "x-amz-credential", "x-goog-signature", "password", "passwd", "pass", "pwd", "code", "otp", "ticket", "session", "sessionid", "sid", "jwt", "credential", "credentials", "invite", "magic",
    };
    private static readonly string[] letsIn = { "reset", "verify", "confirm", "magic", "invite", "activate", "login", "signin", "auth", "join" };

    private static bool LinkHoldsSecret(string link)
    {
        var start = link.IndexOf("://", StringComparison.Ordinal);
        if (start < 0) return false;
        var afterScheme = link[(start + 3)..];
        var hostEnd = afterScheme.IndexOfAny(new[] { '/', '?', '#' });
        if (hostEnd < 0) hostEnd = afterScheme.Length;
        string authority = afterScheme[..hostEnd].ToLowerInvariant(), tail = afterScheme[hostEnd..];
        // https://user:password@host
        if (authority.LastIndexOf('@') is var at and >= 0 && authority[..at].Contains(':')) return true;
        // An address that is itself the key: whoever has it can post.
        if (authority.EndsWith("hooks.slack.com", StringComparison.Ordinal) || tail.Contains("/webhook", StringComparison.OrdinalIgnoreCase)) return true;
        var pathEnd = tail.IndexOfAny(new[] { '?', '#' });
        if (pathEnd < 0) pathEnd = tail.Length;
        foreach (var pair in tail[pathEnd..].Split(new[] { '?', '#', '&', ';' }, StringSplitOptions.RemoveEmptyEntries))
        {
            var parts = pair.Split('=', 2);
            if (parts.Length == 2 && secretParameters.Contains(parts[0].ToLowerInvariant()) && parts[1].Length >= 4) return true;
            if (parts[^1].Length >= 20 && (IsDigest(parts[^1]) || IsRandom(parts[^1]))) return true;
        }
        // …/reset-password/Qk3…: a link that lets in whoever opens it.
        var path = tail[..pathEnd].Split('/', StringSplitOptions.RemoveEmptyEntries);
        var door = Array.FindIndex(path, p => letsIn.Any(l => p.Contains(l, StringComparison.OrdinalIgnoreCase)));
        return door >= 0 && path.Skip(door + 1).Any(p => p.Length >= 8 && p.Any(char.IsNumber) && p.Any(char.IsLetter));
    }

    // MARK: Numbers

    /// <summary>13 to 19 digits, spaced as on a card, that pass the check every card number does.</summary>
    private static bool HoldsCard(string text) => Digits.Matches(text).Any(m =>
    {
        var n = m.Value.Where(char.IsDigit).Select(c => (int)char.GetNumericValue(c)).ToArray();
        // An expiry date typed after the number runs into it: its first 14, 15, 16 or 19 digits are tried too.
        return n[0] is >= 2 and <= 6 && new[] { 14, 15, 16, 19, n.Length }.Any(l => l <= n.Length && Luhn(n[..l]));
    });

    internal static bool Luhn(IReadOnlyList<int> digits)
    {
        var sum = 0;
        for (var i = 0; i < digits.Count; i++)
        {
            var d = digits[digits.Count - 1 - i];
            if (i % 2 == 1) d *= 2;
            sum += d > 9 ? d - 9 : d;
        }
        return sum > 0 && sum % 10 == 0;
    }

    /// <summary>12, 15, 18, 21 or 24 short lowercase words and nothing else: a wallet's recovery phrase.</summary>
    private static bool IsRecoveryPhrase(string text)
    {
        var words = Split(text);
        return words.Length is 12 or 15 or 18 or 21 or 24 && words.All(w => w.Length is >= 3 and <= 8 && w.All(c => c is >= 'a' and <= 'z'));
    }

    // MARK: Words

    private readonly record struct Shape(int Lower, int Upper, int Digit, int Hard, int Turns)
    {
        public int Letters => Lower + Upper;

        /// <summary><c>Turns</c>: how often it goes from a letter to a digit or back.</summary>
        public static Shape Of(string word)
        {
            int lower = 0, upper = 0, digit = 0, hard = 0, turns = 0;
            bool? last = null;
            foreach (var c in word)
            {
                var number = char.IsNumber(c);
                if (number) digit++;
                else if (char.IsLetter(c)) { if (char.IsUpper(c)) upper++; else lower++; }
                else { if ("!#$%^&*~?+=|".Contains(c)) hard++; continue; }
                if (last is { } was && was != number) turns++;
                last = number;
            }
            return new(lower, upper, digit, hard, turns);
        }
    }

    /// <summary>Base64 of a digest's or a key's length: long, all three kinds of character, well mixed.</summary>
    private static bool IsDigest(string word)
    {
        if (word.Length < 20 || Places.IsMatch(word) || !word.All(c => char.IsAsciiLetterOrDigit(c) || "+/_-=".Contains(c))) return false;
        var m = Shape.Of(word);
        return m.Lower > 0 && m.Upper > 0 && m.Digit > 0 && m.Turns >= 4;
    }

    /// <summary>Letters and digits shuffled together inside one piece of the word, the groups of a licence key, or a run of
    /// letters whose case jumps about.</summary>
    private static bool IsRandom(string word)
    {
        if (Licence.IsMatch(word) && word.Any(char.IsNumber) && word.Any(char.IsLetter)) return true;
        return word.Split("-_.:/@=,;()[]{}'\"".ToCharArray(), StringSplitOptions.RemoveEmptyEntries).Any(piece =>
        {
            var m = Shape.Of(piece);
            if (piece.Length >= 8 && m.Letters > 0 && m.Digit > 0 && m.Turns >= 3) return true;
            // getUserByIdOrFail is words; xKqPzWvTbNmA is not: its capitals come too close together.
            return piece.Length >= 12 && m.Upper >= 4 && m.Lower >= 4 && piece.Length / (double)m.Upper < 2.3;
        });
    }

    /// <summary>A path, a file or a site's name without <c>https://</c>: a place, not a password.</summary>
    internal static bool IsPlace(string word) => Places.IsMatch(word);
    internal static bool IsEmail(string word) => Emails.IsMatch(word);

    /// <summary>The whole copy is this one word, and it is made as passwords are: letters with digits, or with one of
    /// <c>!#$%^&amp;*~?+=|</c> inside.</summary>
    private static bool IsPasswordShaped(string word)
    {
        if (word.Length < 4 || IsPlace(word)) return false;
        // @name, #channel, "Thanks!": the mark belongs to the writing, not to the word.
        var m = Shape.Of(word.TrimStart('@', '#').Trim('!', '?', '…'));
        return m.Letters > 0 && (m.Digit > 0 || m.Hard > 0);
    }

    /// <summary>Beside a name or an address: only what could hardly be anything else.</summary>
    private static bool IsStrongPassword(string word)
    {
        if (word.Length < 8 || IsPlace(word)) return false;
        var m = Shape.Of(word);
        return m.Letters > 0 && m.Digit > 0 && (m.Hard > 0 || (m.Upper > 0 && m.Lower > 0 && !word.Contains('-')));
    }
}
