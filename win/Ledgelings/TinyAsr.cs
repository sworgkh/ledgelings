using System.Runtime.InteropServices;
using Ledgelings.Core;

namespace Ledgelings;

/// <summary>TinyASR in this process (SPEC §7.13), the Mac's <c>TinyASR.swift</c>: Telegram's speech recogniser, GPL v3
/// or later, built from <c>vendor/tinyasr</c> as <c>tinyasr.dll</c> by <c>win/build-tinyasr.ps1</c> and put beside the
/// exe by <c>publish.ps1</c>. A plain <c>dotnet build</c> works without it and says so. The models are loaded for one
/// recording and freed after it.</summary>
public static class TinyAsr
{
    private const string Library = "tinyasr";
    private const int WhyLength = 512;

    [DllImport(Library)] private static extern IntPtr tinyasr_load_file([MarshalAs(UnmanagedType.LPUTF8Str)] string asr, [MarshalAs(UnmanagedType.LPUTF8Str)] string vad, byte[] err, nuint errLength);
    [DllImport(Library)] private static extern void tinyasr_set_threads(IntPtr models, uint threads);
    [DllImport(Library)] private static extern void tinyasr_free(IntPtr models);
    [DllImport(Library)] private static extern IntPtr tinyasr_file_new(IntPtr models, [MarshalAs(UnmanagedType.LPUTF8Str)] string language, uint beam, byte[] err, nuint errLength);
    [DllImport(Library)] private static extern void tinyasr_file_push(IntPtr file, float[] pcm, nuint count);
    [DllImport(Library)] private static extern void tinyasr_file_finish(IntPtr file);
    [DllImport(Library)] private static extern IntPtr tinyasr_file_next(IntPtr file);
    [DllImport(Library)] private static extern void tinyasr_file_free(IntPtr file);

    /// <summary>False when this build has none inside.</summary>
    public static bool IsHere => here.Value;
    private static readonly Lazy<bool> here = new(() => NativeLibrary.TryLoad(Library, typeof(TinyAsr).Assembly, null, out _));

    /// <summary>The words in a finished recording, 16 kHz mono. Blocks while it works: call it off the UI thread.</summary>
    public static string Transcribe(short[] samples, Dictation.DeviceLanguage language, string model, string voiceDetector)
    {
        var why = new byte[WhyLength];
        InvalidOperationException Problem() => new(System.Text.Encoding.UTF8.GetString(why, 0, Math.Max(Array.IndexOf(why, (byte)0), 0)));
        var models = tinyasr_load_file(model, voiceDetector, why, WhyLength);
        if (models == IntPtr.Zero) throw Problem();
        try
        {
            tinyasr_set_threads(models, (uint)Math.Clamp(Environment.ProcessorCount / 2, 1, 4));
            var file = tinyasr_file_new(models, language.Code(), 0, why, WhyLength);
            if (file == IntPtr.Zero) throw Problem();
            try
            {
                var sound = Array.ConvertAll(samples, s => s / 32_768f);
                tinyasr_file_push(file, sound, (nuint)sound.Length);
                tinyasr_file_finish(file);
                var words = new List<string>();
                for (var piece = tinyasr_file_next(file); piece != IntPtr.Zero; piece = tinyasr_file_next(file))
                    words.AddRange(Dictation.DeviceWords(Marshal.PtrToStringUTF8(piece) ?? ""));
                return string.Join(" ", words);
            }
            finally { tinyasr_file_free(file); }
        }
        finally { tinyasr_free(models); }
    }
}
