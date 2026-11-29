namespace Ledgelings.Core.Tests;

/// <summary>A pasted secret leaves the clipboard again, even when a second one follows within the second (SPEC §7.11).</summary>
public class SecretPutBackTests
{
    /// <summary>A clipboard in a test: what is on it, and whether that is a secret.</summary>
    private sealed class Board
    {
        public string Text = "the owner's own copy";
        public bool Secret;
    }

    [Fact]
    public void TwoSecretsPastedWithinASecondLeaveTheOriginalClipboardAndNoSecret()
    {
        var board = new Board();
        var putBack = new SecretPutBack<string>();
        var pending = new List<(int Turn, string? Before)>();
        void Paste(string text, bool secret)
        {
            var (before, turn) = putBack.Begin(secret, () => board.Text);
            board.Text = text; board.Secret = secret;
            if (secret) pending.Add((turn, before));
        }
        void SecondUp((int Turn, string? Before) p)
        {
            if (!putBack.Due(p.Turn)) return;
            board.Text = p.Before ?? ""; board.Secret = false;
        }
        Paste("secret-A", secret: true);
        Paste("secret-B", secret: true);        // within A's second
        SecondUp(pending[0]);                   // A's put-back: handed over, does nothing
        Assert.True(board.Text == "secret-B" && board.Secret);
        SecondUp(pending[1]);
        Assert.Equal("the owner's own copy", board.Text);   // the clipboard from before the first secret
        Assert.False(board.Secret);                         // and no secret left on it
        Assert.False(putBack.IsWaiting);
    }

    [Fact]
    public void ASecretAloneIsPutBackAndAnythingElsePastedDropsTheWait()
    {
        var putBack = new SecretPutBack<string>();
        var (before, turn) = putBack.Begin(true, () => "X");
        Assert.True(before == "X" && putBack.IsWaiting);
        Assert.True(putBack.Due(turn));
        Assert.False(putBack.Due(turn));                     // once
        var (_, t2) = putBack.Begin(true, () => "Y");
        putBack.Begin(false, () => "never asked");         // an ordinary paste replaced the secret
        Assert.False(putBack.Due(t2));
        var (b3, _) = putBack.Begin(true, () => "Z");
        Assert.Equal("Z", b3);                               // a fresh secret saves the clipboard anew
    }
}
