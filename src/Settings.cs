using System;
using System.Globalization;
using System.IO;
using System.Text;

namespace FocusLock
{
	public class Settings
	{
		public int Work = 30;
		public int ShortBreak = 5;
		public int LongBreak = 20;
		public int Cycles = 4;
		public int LongBreakEvery = 4;
		public string UnlockWord = "unlock";
		public string SkipWord = "skip";

		public static string Folder()
		{
			return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "FocusLock");
		}

		public static string FilePath()
		{
			return Path.Combine(Folder(), "settings.ini");
		}

		public Settings Copy()
		{
			Settings c = new Settings();
			c.Work = Work;
			c.ShortBreak = ShortBreak;
			c.LongBreak = LongBreak;
			c.Cycles = Cycles;
			c.LongBreakEvery = LongBreakEvery;
			c.UnlockWord = UnlockWord;
			c.SkipWord = SkipWord;
			return c;
		}

		public static Settings Load()
		{
			Settings s = new Settings();
			try
			{
				string path = FilePath();
				if (File.Exists(path))
				{
					string[] lines = File.ReadAllLines(path, Encoding.UTF8);
					for (int i = 0; i < lines.Length; i++)
					{
						string line = lines[i].Trim();
						if (line.Length == 0 || line.StartsWith("#")) continue;
						int split = line.IndexOf('=');
						if (split <= 0) continue;
						string key = line.Substring(0, split).Trim().ToLowerInvariant();
						string val = line.Substring(split + 1).Trim();
						if (key == "work") s.Work = Num(val, s.Work);
						else if (key == "shortbreak") s.ShortBreak = Num(val, s.ShortBreak);
						else if (key == "longbreak") s.LongBreak = Num(val, s.LongBreak);
						else if (key == "cycles") s.Cycles = Num(val, s.Cycles);
						else if (key == "longbreakevery") s.LongBreakEvery = Num(val, s.LongBreakEvery);
						else if (key == "unlockword") s.UnlockWord = val;
						else if (key == "skipword") s.SkipWord = val;
					}
				}
			}
			catch { }
			s.Clamp();
			return s;
		}

		public void Save()
		{
			try
			{
				Directory.CreateDirectory(Folder());
				StringBuilder t = new StringBuilder();
				t.AppendLine("# Focus Lock");
				t.AppendLine("work=" + Text(Work));
				t.AppendLine("shortBreak=" + Text(ShortBreak));
				t.AppendLine("longBreak=" + Text(LongBreak));
				t.AppendLine("cycles=" + Text(Cycles));
				t.AppendLine("longBreakEvery=" + Text(LongBreakEvery));
				t.AppendLine("unlockWord=" + UnlockWord);
				t.AppendLine("skipWord=" + SkipWord);
				File.WriteAllText(FilePath(), t.ToString(), new UTF8Encoding(false));
			}
			catch { }
		}

		public void Clamp()
		{
			Work = Bound(Work, 1, 240);
			ShortBreak = Bound(ShortBreak, 1, 120);
			LongBreak = Bound(LongBreak, 1, 240);
			Cycles = Bound(Cycles, 1, 24);
			LongBreakEvery = Bound(LongBreakEvery, 0, 24);
			if (UnlockWord == null || UnlockWord.Trim().Length == 0) UnlockWord = "unlock";
			if (SkipWord == null) SkipWord = "";
			UnlockWord = UnlockWord.Trim().ToLowerInvariant();
			SkipWord = SkipWord.Trim().ToLowerInvariant();
		}

		static string Text(int value)
		{
			return value.ToString(CultureInfo.InvariantCulture);
		}

		static int Bound(int value, int min, int max)
		{
			if (value < min) return min;
			if (value > max) return max;
			return value;
		}

		static int Num(string text, int fallback)
		{
			int parsed;
			if (int.TryParse(text, NumberStyles.Integer, CultureInfo.InvariantCulture, out parsed)) return parsed;
			return fallback;
		}
	}
}
