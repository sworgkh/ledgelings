using System.IO.Compression;
using System.Security.Cryptography;
using System.Text.Json;

namespace Ledgelings.Core;

/// <summary>Dictation written down on the computer itself (SPEC §7.13), the Mac's <c>Dictation+OnDevice.swift</c>:
/// Telegram's TinyASR, a second engine beside the OpenRouter model. Which engine, which languages, which files make
/// a pack, where they come from and what they must hash to, and the reply read.</summary>
public static partial class Dictation
{
    /// <summary>Who writes the recording down: the OpenRouter model, or TinyASR on this computer.</summary>
    public enum Engine { Cloud, TinyAsr }

    public static string Raw(this Engine engine) => engine.ToString().ToLowerInvariant();
    public static Engine? EngineFrom(string? raw) => Enum.GetValues<Engine>().Cast<Engine?>().FirstOrDefault(e => e!.Value.Raw() == raw);
    public static string Title(this Engine engine) => engine == Engine.Cloud ? L10n.Tr("Cloud model") : L10n.Tr("On device (TinyASR)");
    /// <summary>Where a dictated clip came from, in the clipboard history.</summary>
    public static string Source(this Engine engine) => engine == Engine.Cloud ? L10n.Tr("Dictation (cloud)") : L10n.Tr("Dictation (on device)");

    /// <summary>The languages TinyASR is offered in here: one a recording, never guessed.</summary>
    public enum DeviceLanguage { English, Russian, Hebrew }

    public static string Raw(this DeviceLanguage language) => language.ToString().ToLowerInvariant();
    public static DeviceLanguage? DeviceLanguageFrom(string? raw) =>
        Enum.GetValues<DeviceLanguage>().Cast<DeviceLanguage?>().FirstOrDefault(l => l!.Value.Raw() == raw);
    public static string Code(this DeviceLanguage language) => language switch { DeviceLanguage.English => "en", DeviceLanguage.Russian => "ru", _ => "he" };
    public static string Title(this DeviceLanguage language) => L10n.Tr(language.ToString());
    public static Pack PackOf(this DeviceLanguage language) => language == DeviceLanguage.Hebrew ? Pack.Hebrew : Pack.EnglishRussian;

    /// <summary>One file as it is published, gzipped, and as it lies on disk, unpacked. <paramref name="Name"/>: on disk; published with .gz after it.</summary>
    public sealed record PackFile(string Name, int Bytes, string Sha256, int UnpackedBytes)
    {
        /// <summary>Telegram's page on Hugging Face, at the revision these hashes were read from.</summary>
        public string Url => $"https://huggingface.co/TelegramMessenger/TinyASR/resolve/{PackRevision}/models/{Name}.gz";

        /// <summary>The published bytes, only if they are the published ones, unpacked.</summary>
        public byte[] Unpack(byte[] packed)
        {
            if (Convert.ToHexStringLower(SHA256.HashData(packed)) != Sha256) throw NotPublished();
            using var from = new GZipStream(new MemoryStream(packed), CompressionMode.Decompress);
            using var whole = new MemoryStream(UnpackedBytes);
            from.CopyTo(whole);
            return whole.Length == UnpackedBytes ? whole.ToArray() : throw NotPublished();
        }

        private InvalidDataException NotPublished() => new(L10n.Tr("%@ is not the file that was published, so it was not kept.", Name));
    }

    private const string PackRevision = "fd84d0d9d53869464859e521b7e783ddae89f056";

    /// <summary>Tells speech from silence; every language needs it.</summary>
    public static readonly PackFile VoiceDetector = new("silero_vad.onnx", 1_936_861, "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13", 2_204_103);

    /// <summary>A language pack: what is fetched, kept and removed as one.</summary>
    public enum Pack { EnglishRussian, Hebrew }

    private static readonly PackFile EnglishRussianModel = new("en-ru-uk.tzf", 33_400_935, "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53", 38_257_705);
    private static readonly PackFile HebrewModel = new("he.tzf", 37_799_563, "dcda824d137c690816796803af6dfccaab82beb3a1d9387e446803b12aa2d365", 42_249_722);

    public static string Title(this Pack pack) => pack == Pack.Hebrew ? L10n.Tr("Hebrew") : L10n.Tr("English and Russian");
    public static PackFile ModelFile(this Pack pack) => pack == Pack.Hebrew ? HebrewModel : EnglishRussianModel;
    public static PackFile[] Files(this Pack pack) => [pack.ModelFile(), VoiceDetector];

    /// <summary>"35 MB", in millions of bytes.</summary>
    public static string Megabytes(long bytes) => L10n.Tr("%@ MB", Math.Max((int)Math.Round(bytes / 1_000_000.0, MidpointRounding.AwayFromZero), 1).ToString());

    /// <summary>Extra seconds it keeps listening after the stop, on device: the last word is still on its way when the key goes down.</summary>
    public const double DeviceTail = 0.25;

    /// <summary>The words of one piece of TinyASR's answer: a JSON list of <c>{"text", "start", "end"}</c>.</summary>
    public static List<string> DeviceWords(string json)
    {
        try
        {
            using var parsed = JsonDocument.Parse(json);
            return parsed.RootElement.EnumerateArray().Select(w => w.GetProperty("text").GetString() ?? "").Where(w => w.Length > 0).ToList();
        }
        catch (Exception e) when (e is JsonException or InvalidOperationException or KeyNotFoundException) { return new(); }
    }

    /// <summary>The bubble while TinyASR writes: nobody is asked.</summary>
    public static string DeviceThinkingBubble => L10n.Tr("Hmm… writing it down myself");
    /// <summary>The bubble when the pack is not here yet; <paramref name="bytes"/> still to come.</summary>
    public static string FetchingBubble(long bytes) => L10n.Tr("I'm fetching the language first, %@. I'll tell you when I can listen.", Megabytes(bytes));
    public static string PackReadyBubble => L10n.Tr("The language is here. Press again and speak.");
}
