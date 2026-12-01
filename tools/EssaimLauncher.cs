using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

internal static class EssaimLauncher
{
    private static string Quote(string argument)
    {
        return "\"" + Regex.Replace(argument, "(\\\\*)(\"|$)", match =>
            match.Groups[1].Value + match.Value.Replace("\"", "\\\"")) + "\"";
    }

    private static int Main(string[] arguments)
    {
        string root = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(root, "tools", "launch_essaim.ps1");
        string powershell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
        try
        {
            if (!File.Exists(script))
                throw new FileNotFoundException("Keep BEFORE  ZERO.exe in the BEFORE  ZERO project folder.", script);

            var start = new ProcessStartInfo(powershell,
                "-NoProfile -ExecutionPolicy Bypass -File " + Quote(script) + " " +
                string.Join(" ", arguments.Select(Quote).ToArray()));
            start.WorkingDirectory = root;
            start.UseShellExecute = false;
            using (var launcher = Process.Start(start))
            {
                launcher.WaitForExit();
                if (launcher.ExitCode == 0)
                    return 0;
            }
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error.Message);
        }

        if (!Console.IsInputRedirected)
        {
            Console.WriteLine("Press Enter to close.");
            Console.ReadLine();
        }
        return 1;
    }
}
