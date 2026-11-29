namespace Ledgelings.Core;

/// <summary>
/// When a pasted secret leaves the clipboard again (SPEC §7.11). A protected snippet stays on the clipboard for a second,
/// then what was there before comes back. A second secret pasted inside that second takes the put-back over: what comes
/// back is the clipboard from before the first, never the first secret, and only the last put-back runs. Anything else
/// pasted meanwhile drops the waiting put-back, since it already replaced the secret. The Mac keeps the same rule in
/// <c>ClipPickerController.paste</c>.
/// </summary>
/// <typeparam name="T">What a saved clipboard is: the app's own item, or anything in a test.</typeparam>
public sealed class SecretPutBack<T>
{
    private (T? Before, int Turn)? waiting;
    private int turn;

    /// <summary>A put-back still waiting.</summary>
    public bool IsWaiting => waiting is not null;

    /// <summary>A paste begins: for a secret, what to put back (the clipboard saved now by <paramref name="saveNow"/>,
    /// or the one saved before an earlier secret still waiting) and the turn its put-back runs on. Not a secret: the
    /// waiting put-back is dropped.</summary>
    public (T? Before, int Turn) Begin(bool secret, Func<T?> saveNow)
    {
        turn++;
        if (!secret) { waiting = null; return (default, turn); }
        var before = waiting is { } w ? w.Before : saveNow();
        waiting = (before, turn);
        return (before, turn);
    }

    /// <summary>The second is up: true when this put-back is still the latest, and it then runs; false when a later
    /// paste took it over or dropped it.</summary>
    public bool Due(int ofTurn)
    {
        if (waiting is not { } w || w.Turn != ofTurn) return false;
        waiting = null;
        return true;
    }
}
