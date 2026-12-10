using Ledgelings.Core;

namespace Ledgelings;

/// <summary>Every fatigue check (SPEC §7.21), the Mac's <c>FatigueBook.swift</c>: <c>fatigue.json</c> in the app's
/// folder, the Mac's format, saved on every change. Nothing leaves the computer.</summary>
public sealed class FatigueBook
{
    private readonly string directory;
    public Fatigue.Book Book { get; }
    public event Action? Changed;

    public FatigueBook(string? directory = null)
    {
        this.directory = directory ?? AppFolders.Root;
        Book = Fatigue.Load(this.directory);
    }

    public IReadOnlyList<Fatigue.Session> Sessions => Book.Sessions;

    public void Change(Action<Fatigue.Book> edit)
    {
        edit(Book);
        try { Fatigue.Save(Book, directory); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { Console.Error.WriteLine("Ledgelings: fatigue checks not saved: " + e.Message); }
        Changed?.Invoke();
    }

    public void Add(Fatigue.Session session) => Change(b => b.Add(session));

    /// <summary>Sessions from a CSV or JSON file, merged by id: the number added.</summary>
    public int Import(string file)
    {
        var text = File.ReadAllText(file);
        var sessions = Path.GetExtension(file).Equals(".csv", StringComparison.OrdinalIgnoreCase) ? Fatigue.FromCsv(text) : Fatigue.Decode(text).Sessions;
        var added = 0;
        Change(b => added = b.Merge(sessions));
        return added;
    }

    public void Export(string file) =>
        File.WriteAllText(file, Path.GetExtension(file).Equals(".csv", StringComparison.OrdinalIgnoreCase) ? Fatigue.Csv(Book.Sessions) : Fatigue.Encode(Book),
                          new System.Text.UTF8Encoding(false));
}
