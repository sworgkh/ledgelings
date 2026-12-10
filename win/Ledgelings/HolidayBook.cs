using Ledgelings.Core;

namespace Ledgelings;

/// <summary>Where the hanukkiah and the tree stand and whether they are out (<c>holidays.json</c> beside the spend file,
/// the Mac's <c>HolidayBook</c>), loaded once and saved on every change, so a prop the owner put away stays away after a
/// relaunch.</summary>
public sealed class HolidayBook
{
    public Holidays.Store Store { get; }
    public Holidays.Book Book { get; private set; }
    public event Action? Changed;

    public HolidayBook(string? directory = null)
    {
        Store = new Holidays.Store(directory ?? AppFolders.Root);
        Book = Store.Load();
    }

    public string File => Store.File;

    /// <summary>Edits a copy; saved and announced only when something changed.</summary>
    public void Change(Action<Holidays.Book> edit)
    {
        var copy = Book.Copy();
        edit(copy);
        if (copy.Same(Book)) return;
        Book = copy;
        try { Store.Save(Book); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { Console.Error.WriteLine("Ledgelings holidays: " + e.Message); }
        Changed?.Invoke();
    }
}
