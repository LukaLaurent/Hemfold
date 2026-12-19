using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;

namespace Hemfold
{
    internal sealed class Settings
    {
        public HotkeySpec Hotkey = HotkeySpec.Parse("Ctrl+Alt+L");
        public bool Enabled = true;
        public bool StartWithWindows;
        public bool ShowMessage = true;
        public bool WindowMode;
        public bool NoTop = true;
        public string Language = "en";
        public string Theme = "system";

        private static string FilePath { get { return Path.Combine(Program.DataDir, "settings.ini"); } }

        public static Settings Load()
        {
            Settings s = new Settings();
            if (CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "fr") s.Language = "fr";
            try
            {
                if (File.Exists(FilePath))
                {
                    foreach (string line in File.ReadAllLines(FilePath, Encoding.UTF8))
                    {
                        int i = line.IndexOf('=');
                        if (i <= 0) continue;
                        string key = line.Substring(0, i).Trim().ToLowerInvariant();
                        string v = line.Substring(i + 1).Trim();
                        switch (key)
                        {
                            case "hotkey": s.Hotkey = HotkeySpec.Parse(v); break;
                            case "enabled": s.Enabled = Bool(v, s.Enabled); break;
                            case "startup": s.StartWithWindows = Bool(v, s.StartWithWindows); break;
                            case "message": s.ShowMessage = Bool(v, s.ShowMessage); break;
                            case "lock": s.WindowMode = v == "window"; break;
                            case "notop": s.NoTop = Bool(v, s.NoTop); break;
                            case "language": s.Language = v == "fr" ? "fr" : "en"; break;
                            case "theme": s.Theme = v == "light" || v == "dark" ? v : "system"; break;
                        }
                    }
                }
            }
            catch (Exception ex) { Log.Error("Could not read settings: " + ex.Message); }
            return s;
        }

        public void Save()
        {
            try
            {
                Directory.CreateDirectory(Program.DataDir);
                List<string> lines = new List<string>();
                lines.Add("hotkey=" + Hotkey.Serialize());
                lines.Add("enabled=" + (Enabled ? "true" : "false"));
                lines.Add("startup=" + (StartWithWindows ? "true" : "false"));
                lines.Add("message=" + (ShowMessage ? "true" : "false"));
                lines.Add("lock=" + (WindowMode ? "window" : "screen"));
                lines.Add("notop=" + (NoTop ? "true" : "false"));
                lines.Add("language=" + Language);
                lines.Add("theme=" + Theme);
                File.WriteAllLines(FilePath, lines.ToArray(), new UTF8Encoding(false));
            }
            catch (Exception ex) { Log.Error("Could not save settings: " + ex.Message); }
        }

        private static bool Bool(string v, bool fallback)
        {
            if (v == "1" || v.Equals("true", StringComparison.OrdinalIgnoreCase)) return true;
            if (v == "0" || v.Equals("false", StringComparison.OrdinalIgnoreCase)) return false;
            return fallback;
        }
    }

    internal static class Log
    {
        private static readonly object gate = new object();

        public static void Info(string message) { Write("INFO", message); }
        public static void Warn(string message) { Write("WARN", message); }
        public static void Error(string message) { Write("ERROR", message); }

        private static void Write(string level, string message)
        {
            try
            {
                lock (gate)
                {
                    Directory.CreateDirectory(Program.LogsDir);
                    string path = Path.Combine(Program.LogsDir, "Hemfold.log");
                    FileInfo fi = new FileInfo(path);
                    if (fi.Exists && fi.Length > 1024 * 1024)
                    {
                        File.Copy(path, Path.Combine(Program.LogsDir, "Hemfold.old.log"), true);
                        File.Delete(path);
                    }
                    File.AppendAllText(path, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff") + " " + level + " " + message + Environment.NewLine, Encoding.UTF8);
                }
            }
            catch { }
        }
    }
}
