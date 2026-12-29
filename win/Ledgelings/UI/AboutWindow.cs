using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using Ledgelings.Core;

namespace Ledgelings.UI;

/// <summary>About Ledgelings, from the tray, the Mac's <c>About.swift</c>: the version, whose work is inside and under
/// which licences. With TinyASR in it the app is under the GPL, which asks that whoever has it is told so, with the way
/// to the source; a build without it (publish.ps1 with no Rust) is under the MIT licence, and says that instead.</summary>
public sealed class AboutWindow : Window
{
    public const string Source = "https://github.com/sworgkh/ledgelings";
    private static AboutWindow? open;

    /// <summary>The licences' texts beside the exe; null in a build without them.</summary>
    private static string? Licences => Path.Combine(AppContext.BaseDirectory, "licences") is var folder && Directory.Exists(folder) ? folder : null;

    public static void Open()
    {
        if (open is null)
        {
            open = new AboutWindow();
            open.Closed += (_, _) => open = null;
            open.Show();
        }
        open.Activate();
    }

    public AboutWindow()
    {
        Title = L10n.Tr("About Ledgelings");
        Width = 460;
        SizeToContent = SizeToContent.Height;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        var links = new TextBlock { TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 12, 0, 0) };
        void Link(string words, string to)
        {
            if (links.Inlines.Count > 0) links.Inlines.Add("  ·  ");
            var link = new Hyperlink(new Run(words));
            link.Click += (_, _) => Process.Start(new ProcessStartInfo(to) { UseShellExecute = true });
            links.Inlines.Add(link);
        }
        Link(L10n.Tr("Source code"), Source);
        if (Licences is { } folder) Link(L10n.Tr("Licences"), folder);
        if (TinyAsr.IsHere) Link("TinyASR", "https://github.com/dkaraush/tinyasr");
        Link("pixelfx (MIT)", "https://github.com/patch-gg/pixelfx");
        Content = new StackPanel
        {
            Margin = new Thickness(24),
            Children =
            {
                new TextBlock { Text = "Ledgelings " + typeof(AboutWindow).Assembly.GetName().Version?.ToString(3), FontSize = 16, FontWeight = FontWeights.SemiBold, Margin = new Thickness(0, 0, 0, 12) },
                new TextBlock { Text = Words(TinyAsr.IsHere), TextWrapping = TextWrapping.Wrap },
                links,
            },
        };
    }

    /// <summary>What the GPL asks to be said, when TinyASR is inside; else the MIT licence's word.</summary>
    public static string Words(bool withTinyAsr) => !withTinyAsr
        ? L10n.Tr("Ledgelings is under the MIT licence, with no warranty: you may use, study, share and change it.")
        : L10n.Tr("Ledgelings' own source code is under the MIT licence. This app has TinyASR by Telegram inside, so the app as a whole is given to you under the GNU General Public License, version 3 or later, with no warranty: you may use, study, share and change it.");
}
