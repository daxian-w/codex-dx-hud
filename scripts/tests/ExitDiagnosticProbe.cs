using System;
using System.IO;
using System.Reflection;
using CodexRateMonitorNative;

internal static class ExitDiagnosticProbe
{
    [STAThread]
    private static void Main(string[] args)
    {
        typeof(DiagnosticLog).GetField("store", BindingFlags.NonPublic | BindingFlags.Static)
            .SetValue(null, new DiagnosticLogStore(args[0], 1024 * 1024, 1024 * 1024));
        DiagnosticLog.Configure(true, 7);
        DiagnosticLog.RegisterLifecycle();
        try { ThrowSensitive(); }
        catch (Exception error) { DiagnosticLog.WriteException("test-exception", error, "test=true"); }
        DiagnosticLog.SetExitReason("test-normal");
        Environment.ExitCode = 7;
    }
    private static void ThrowSensitive()
    {
        throw new InvalidOperationException("SECRET_SENTINEL_MUST_NOT_APPEAR");
    }
}
