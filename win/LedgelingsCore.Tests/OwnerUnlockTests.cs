namespace Ledgelings.Core.Tests;

/// <summary>One check unlocks protected snippets for a while (SPEC §7.11), as the Mac's ProtectedUnlockTests.</summary>
public class OwnerUnlockTests
{
    private sealed class World
    {
        public double? Saved;
        public double Period = 30 * 86_400;
        public bool OnSleep;
        public int Dialogs;
        public OwnerUnlock.Result Answer = OwnerUnlock.Result.Yes;
        public DateTimeOffset Clock = DateTimeOffset.FromUnixTimeSeconds(1_800_000_000);

        public OwnerUnlock Gate()
        {
            var g = new OwnerUnlock(() => Period, () => OnSleep, () => Saved, v => Saved = v) { Now = () => Clock };
            g.Asker = _ => { Dialogs++; return Task.FromResult(Answer); };
            return g;
        }
    }

    [Fact]
    public async Task InsideThePeriodNoDialogAfterItOneAgain()
    {
        var w = new World();
        var g = w.Gate();
        Assert.False(g.IsUnlocked);
        Assert.Equal(OwnerUnlock.Answer.Yes, (await g.Check("paste")).Answer);
        w.Clock = w.Clock.AddDays(29);
        await g.Check("paste");
        Assert.Equal(1, w.Dialogs);
        w.Clock = w.Clock.AddDays(2);
        Assert.False(g.IsUnlocked);
        await g.Check("paste");
        Assert.Equal(2, w.Dialogs);
    }

    [Fact]
    public async Task EveryTimeAlwaysAsks()
    {
        var w = new World { Period = 0 };
        var g = w.Gate();
        for (int i = 0; i < 3; i++) await g.Check("paste");
        Assert.Equal(3, w.Dialogs);
    }

    [Fact]
    public async Task ANoUnlocksNothing()
    {
        var w = new World { Answer = OwnerUnlock.Result.No };
        var g = w.Gate();
        await g.Check("paste");
        Assert.False(g.IsUnlocked);
        Assert.Null(w.Saved);
    }

    [Fact]
    public async Task LockNowAndSleepLockAgain()
    {
        var w = new World();
        var g = w.Gate();
        await g.Check("paste");
        g.LockedOrSlept();
        Assert.True(g.IsUnlocked); // off by default
        w.OnSleep = true;
        g.LockedOrSlept();
        Assert.False(g.IsUnlocked);
        await g.Check("paste");
        g.LockNow();
        Assert.False(g.IsUnlocked);
        Assert.Equal(2, w.Dialogs);
    }

    [Fact]
    public async Task ItSurvivesARestartAndAShorterPeriodAppliesAtOnce()
    {
        var w = new World { Period = 7 * 86_400 };
        await w.Gate().Check("paste");
        w.Clock = w.Clock.AddDays(1);
        Assert.True(w.Gate().IsUnlocked);
        w.Period = 3600;
        Assert.False(w.Gate().IsUnlocked);
        w.Period = 7 * 86_400;
        w.Clock = w.Clock.AddDays(-2);
        Assert.False(w.Gate().IsUnlocked); // a clock set back
    }

    [Fact]
    public async Task TwoPastesWaitingShareOneDialog()
    {
        var w = new World { Period = 0 };
        var g = w.Gate();
        var open = new TaskCompletionSource<OwnerUnlock.Result>();
        g.Asker = _ => { w.Dialogs++; return open.Task; };
        var a = g.Check("paste");
        var b = g.Check("paste");
        open.SetResult(OwnerUnlock.Result.Yes);
        Assert.Equal(OwnerUnlock.Answer.Yes, (await a).Answer);
        Assert.Equal(OwnerUnlock.Answer.Yes, (await b).Answer);
        Assert.Equal(1, w.Dialogs);
    }
}
