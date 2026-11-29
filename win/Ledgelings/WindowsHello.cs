using System.Windows;
using System.Windows.Interop;
using Ledgelings.Core;
using Windows.Security.Credentials.UI;

namespace Ledgelings;

/// <summary>The one Windows Hello dialog (face, finger or PIN, Windows' own choice, all in one dialog) before
/// protected snippets unlock (SPEC §7.11). Parented to our window so it comes up in front of it.</summary>
public static class WindowsHello
{
    public static async Task<OwnerUnlock.Result> Ask(string reason)
    {
        try
        {
            var availability = await UserConsentVerifier.CheckAvailabilityAsync();
            if (availability != UserConsentVerifierAvailability.Available) return new(OwnerUnlock.Answer.Unavailable, Why(availability));
            var owner = Application.Current?.Windows.OfType<Window>().FirstOrDefault(w => w.IsActive) ?? Application.Current?.MainWindow;
            var hwnd = owner is null ? IntPtr.Zero : new WindowInteropHelper(owner).Handle;
            var result = hwnd != IntPtr.Zero
                ? await UserConsentVerifierInterop.RequestVerificationForWindowAsync(hwnd, reason)
                : await UserConsentVerifier.RequestVerificationAsync(reason);
            return result switch
            {
                UserConsentVerificationResult.Verified => OwnerUnlock.Result.Yes,
                UserConsentVerificationResult.DeviceNotPresent or UserConsentVerificationResult.NotConfiguredForUser
                    or UserConsentVerificationResult.DisabledByPolicy or UserConsentVerificationResult.DeviceBusy
                    => new(OwnerUnlock.Answer.Unavailable, Why(UserConsentVerifierAvailability.NotConfiguredForUser)),
                _ => OwnerUnlock.Result.No,
            };
        }
        catch (Exception e)
        {
            return new(OwnerUnlock.Answer.Unavailable, L10n.Tr("Windows Hello could not be asked: %@", e.Message));
        }
    }

    /// <summary>Why it cannot be asked, in plain words.</summary>
    public static string Why(UserConsentVerifierAvailability availability) => availability switch
    {
        UserConsentVerifierAvailability.DisabledByPolicy => L10n.Tr("Windows Hello is turned off by your organisation, so protected snippets cannot be pasted."),
        _ => L10n.Tr("Windows Hello is not set up. Add a PIN in Settings › Accounts › Sign-in options to paste protected snippets."),
    };
}
