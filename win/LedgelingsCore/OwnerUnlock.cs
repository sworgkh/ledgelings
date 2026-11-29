namespace Ledgelings.Core;

/// <summary>
/// Protected snippets unlock after one check and stay unlocked for <c>clipUnlockFor</c> seconds (30 days unless
/// changed; 0 asks every time), even across restarts: the moment of the last check is kept (<c>clipUnlockedAt</c>),
/// never the words. Lock Now locks them again; with <c>clipLockOnSleep</c> so does Windows locking or sleeping.
/// Two pastes waiting at once share one dialog. The Mac's <c>OwnerUnlock</c>, the same rules (SPEC §7.11).
/// </summary>
public sealed class OwnerUnlock
{
    public enum Answer { Yes, No, Unavailable }

    /// <summary>What the check said, and for <see cref="Answer.Unavailable"/> why, in words for the user.</summary>
    public readonly record struct Result(Answer Answer, string Why = "")
    {
        public static readonly Result Yes = new(Answer.Yes);
        public static readonly Result No = new(Answer.No);
    }

    private readonly Func<double> period;
    private readonly Func<bool> lockOnSleep;
    private readonly Func<double?> load;
    private readonly Action<double?> save;
    /// <summary>The clock and the dialog, replaced in tests.</summary>
    public Func<DateTimeOffset> Now { get; set; } = () => DateTimeOffset.Now;
    public Func<string, Task<Result>> Asker { get; set; } = _ => Task.FromResult(Result.No);
    private Task<Result>? pending;

    /// <summary>Locked or unlocked, for the settings line.</summary>
    public event Action? Changed;

    /// <param name="period">Seconds one check lasts; 0 asks every time.</param>
    /// <param name="load">The saved moment of the last check, in Unix seconds; null when locked.</param>
    public OwnerUnlock(Func<double> period, Func<bool> lockOnSleep, Func<double?> load, Action<double?> save)
    {
        this.period = period;
        this.lockOnSleep = lockOnSleep;
        this.load = load;
        this.save = save;
    }

    /// <summary>When it locks again by itself; null when locked already. A clock set back counts as locked.</summary>
    public DateTimeOffset? UnlockedUntil
    {
        get
        {
            if (load() is not { } at || period() <= 0) return null;
            var start = DateTimeOffset.FromUnixTimeMilliseconds((long)(at * 1000));
            var until = start.AddSeconds(period());
            var now = Now();
            return now >= start && now < until ? until : null;
        }
    }

    public bool IsUnlocked => UnlockedUntil is not null;

    /// <summary>Yes at once while unlocked; otherwise the one dialog, and a yes unlocks.</summary>
    public async Task<Result> Check(string reason)
    {
        if (IsUnlocked) return Result.Yes;
        if (pending is not null) return await pending;
        pending = Asker(reason);
        try
        {
            var answer = await pending;
            if (answer.Answer == Answer.Yes) Remember(Now());
            return answer;
        }
        finally { pending = null; }
    }

    public void LockNow() => Remember(null);

    /// <summary>Windows locked or is going to sleep.</summary>
    public void LockedOrSlept()
    {
        if (lockOnSleep()) LockNow();
    }

    private void Remember(DateTimeOffset? at)
    {
        save(at is { } t ? t.ToUnixTimeMilliseconds() / 1000.0 : null);
        Changed?.Invoke();
    }
}
