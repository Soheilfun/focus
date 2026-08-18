using System;

namespace FocusLock
{
	public enum Phase { Work, ShortBreak, LongBreak, Done }

	public class Session
	{
		public Settings Config;
		public Phase Current = Phase.Work;
		public int Cycle = 1;
		public bool Paused;
		public int TotalSeconds;
		public double RemainingSeconds;

		DateTime stamp;

		public event Action PhaseStarted;
		public event Action Finished;

		public Session(Settings config)
		{
			Config = config;
			stamp = DateTime.UtcNow;
		}

		public void Begin()
		{
			Cycle = 1;
			Enter(Phase.Work);
		}

		public bool IsBreak
		{
			get { return Current == Phase.ShortBreak || Current == Phase.LongBreak; }
		}

		// حالا در زمان استراحت هم می‌شود تایمر را متوقف کرد
		public bool CanPause
		{
			get { return Current != Phase.Done; }
		}

		public string PhaseTitle
		{
			get
			{
				if (Current == Phase.Work) return "زمان کار";
				if (Current == Phase.ShortBreak) return "استراحت کوتاه";
				if (Current == Phase.LongBreak) return "استراحت بلند";
				return "تمام شد";
			}
		}

		public double Progress
		{
			get
			{
				if (TotalSeconds <= 0) return 0;
				double done = (TotalSeconds - RemainingSeconds) / TotalSeconds;
				if (done < 0) return 0;
				if (done > 1) return 1;
				return done;
			}
		}

		public int RemainingWhole
		{
			get
			{
				double value = Math.Ceiling(RemainingSeconds);
				if (value < 0) return 0;
				return (int)value;
			}
		}

		public int DoneCycles
		{
			get
			{
				int done = Cycle - 1;
				if (IsBreak || Current == Phase.Done) done = Cycle;
				if (done < 0) return 0;
				if (done > Config.Cycles) return Config.Cycles;
				return done;
			}
		}

		void Enter(Phase phase)
		{
			Current = phase;
			Paused = false;
			int minutes = Config.Work;
			if (phase == Phase.ShortBreak) minutes = Config.ShortBreak;
			else if (phase == Phase.LongBreak) minutes = Config.LongBreak;
			TotalSeconds = minutes * 60;
			RemainingSeconds = TotalSeconds;
			stamp = DateTime.UtcNow;
			if (PhaseStarted != null) PhaseStarted();
		}

		public void Tick()
		{
			DateTime now = DateTime.UtcNow;
			double elapsed = (now - stamp).TotalSeconds;
			stamp = now;
			if (Current == Phase.Done || Paused) return;
			if (elapsed < 0) elapsed = 0;
			RemainingSeconds -= elapsed;
			if (RemainingSeconds <= 0) Advance();
		}

		public void Advance()
		{
			if (Current == Phase.Done) return;
			if (Current == Phase.Work)
			{
				if (Cycle >= Config.Cycles)
				{
					Current = Phase.Done;
					RemainingSeconds = 0;
					if (Finished != null) Finished();
					return;
				}
				bool useLong = Config.LongBreakEvery > 0 && (Cycle % Config.LongBreakEvery) == 0;
				if (useLong) Enter(Phase.LongBreak);
				else Enter(Phase.ShortBreak);
				return;
			}
			Cycle = Cycle + 1;
			Enter(Phase.Work);
		}

		public void SkipBreak()
		{
			if (IsBreak) Advance();
		}

		public void TogglePause()
		{
			if (!CanPause) return;
			Paused = !Paused;
			stamp = DateTime.UtcNow;
		}
	}
}
