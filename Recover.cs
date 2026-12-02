using System;
using System.IO;
using System.Diagnostics;
using System.Collections.Generic;

class Recover {
    static int Main(string[] args) {
        if (args.Length > 3 || (args.Length == 1 && args[0] == "--help")) {
            Console.WriteLine("Recover.exe [input.rsv [reference.mp4 [output.mp4]]]");
            return args.Length > 3 ? 2 : 0;
        }
        try {
            var script = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Recover.ps1");
            var words = new List<string> { "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", Quote(script) };
            foreach (var arg in args) words.Add(Quote(Path.GetFullPath(arg)));
            var shell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
            var start = new ProcessStartInfo(shell, string.Join(" ", words));
            start.UseShellExecute = false;
            using (var process = Process.Start(start)) {
                process.WaitForExit();
                if (args.Length == 0 && !Console.IsInputRedirected) {
                    Console.WriteLine("Press Enter to close.");
                    Console.ReadLine();
                }
                return process.ExitCode;
            }
        } catch (Exception ex) {
            Console.Error.WriteLine(ex.Message);
            return 1;
        }
    }

    static string Quote(string path) {
        if (path.IndexOf('"') >= 0 || path.EndsWith("\\")) throw new ArgumentException("Expected a file path.");
        return "\"" + path + "\"";
    }
}
