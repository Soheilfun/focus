using System;
using System.Collections.Generic;
using System.Media;
using System.Threading;
using System.Windows.Forms;

namespace FocusLock
{
	public class AppController : ApplicationContext
	{
		Session session;
		WidgetForm widget;
		List<LockForm> locks = new List<LockForm>();
		System.Windows.Forms.Timer timer;
		KeyGuard guard = new KeyGuard();
		bool phaseDirty;
		bool taskbarHidden;
		bool closing;

		public AppController(Settings config)
		{
			session = NewSession(config);
			widget = new WidgetForm(this);
			guard.Install();
			timer = new System.Windows.Forms.Timer();
			timer.Interval = 250;
			timer.Tick += new EventHandler(OnTick);
			session.Begin();
			phaseDirty = false;
			ApplyPhase();
			timer.Start();
		}

		public Session Current
		{
			get { return session; }
		}

		public bool Locked
		{
			get { return !closing && session.IsBreak; }
		}

		Session NewSession(Settings config)
		{
			Session made = new Session(config);
			made.PhaseStarted += new Action(OnPhaseStarted);
			made.Finished += new Action(OnFinished);
			return made;
		}

		void OnPhaseStarted()
		{
			phaseDirty = true;
			try { SystemSounds.Asterisk.Play(); }
			catch { }
		}

		void OnFinished()
		{
			phaseDirty = false;
			Finish();
		}

		void OnTick(object sender, EventArgs e)
		{
			if (closing) return;
			session.Tick();
			if (closing) return;
			if (phaseDirty)
			{
				phaseDirty = false;
				ApplyPhase();
			}
			if (widget != null && !widget.IsDisposed && widget.Visible) widget.Invalidate();
			for (int i = 0; i < locks.Count; i++)
			{
				if (!locks[i].IsDisposed) locks[i].Invalidate();
			}
		}

		void ApplyPhase()
		{
			if (closing) return;
			if (session.Current == Phase.Done)
			{
				Finish();
				return;
			}
			if (session.IsBreak) ShowLocks();
			else ShowWidget();
		}

		void ShowWidget()
		{
			guard.Active = false;
			CloseLocks();
			ShowTaskbar();
			if (widget == null || widget.IsDisposed) widget = new WidgetForm(this);
			widget.Show();
			widget.Invalidate();
		}

		void ShowLocks()
		{
			if (widget != null && !widget.IsDisposed) widget.Hide();
			CloseLocks();
			HideTaskbar();
			guard.Active = true;
			Screen[] screens = Screen.AllScreens;
			LockForm mainLock = null;
			for (int i = 0; i < screens.Length; i++)
			{
				bool isMain = screens[i].Primary || screens.Length == 1;
				if (isMain && mainLock != null) isMain = false;
				LockForm form = new LockForm(this, screens[i], isMain);
				locks.Add(form);
				if (isMain) mainLock = form;
				form.Show();
			}
			if (mainLock == null && locks.Count > 0) mainLock = locks[0];
			if (mainLock != null)
			{
				mainLock.TopMost = true;
				mainLock.Activate();
				mainLock.Focus();
			}
		}

		void CloseLocks()
		{
			for (int i = 0; i < locks.Count; i++)
			{
				LockForm form = locks[i];
				if (form != null && !form.IsDisposed) form.ForceClose();
			}
			locks.Clear();
		}

		void HideTaskbar()
		{
			if (taskbarHidden) return;
			Taskbar.Hide();
			taskbarHidden = true;
		}

		void ShowTaskbar()
		{
			if (!taskbarHidden) return;
			Taskbar.Show();
			taskbarHidden = false;
		}

		public void TogglePause()
		{
			if (closing || !session.CanPause) return;
			session.TogglePause();
			Repaint();
		}

		void Repaint()
		{
			if (widget != null && !widget.IsDisposed) widget.Invalidate();
			for (int i = 0; i < locks.Count; i++)
			{
				if (!locks[i].IsDisposed) locks[i].Invalidate();
			}
		}

		// پایان دادن به جلسهٔ فعلی و برگشت به صفحهٔ خوش‌آمد
		public void StopSession()
		{
			if (closing) return;
			if (timer != null) timer.Stop();
			guard.Active = false;
			CloseLocks();
			ShowTaskbar();
			if (widget != null && !widget.IsDisposed) widget.Hide();
			SetupForm form = new SetupForm(session.Config);
			DialogResult answer = form.ShowDialog();
			Settings chosen = form.Result;
			form.Dispose();
			if (answer != DialogResult.OK)
			{
				Quit();
				return;
			}
			chosen.Save();
			session = NewSession(chosen);
			session.Begin();
			phaseDirty = false;
			ApplyPhase();
			if (timer != null) timer.Start();
		}

		public void SkipBreak()
		{
			if (closing || !session.IsBreak) return;
			session.SkipBreak();
			phaseDirty = false;
			ApplyPhase();
		}

		public void OpenSetup()
		{
			if (closing || session.IsBreak) return;
			bool wasPaused = session.Paused;
			if (!session.Paused) session.TogglePause();
			SetupForm form = new SetupForm(session.Config);
			DialogResult answer = form.ShowDialog(widget);
			if (answer == DialogResult.OK)
			{
				Settings updated = form.Result;
				updated.Save();
				session = NewSession(updated);
				session.Begin();
				phaseDirty = false;
				ApplyPhase();
			}
			else if (!wasPaused && session.Paused) session.TogglePause();
			form.Dispose();
			if (widget != null && !widget.IsDisposed)
			{
				widget.TopMost = true;
				widget.Invalidate();
			}
		}

		void Finish()
		{
			if (closing) return;
			closing = true;
			Cleanup();
			try
			{
				MessageBox.Show("همهٔ دوره‌ها تمام شد. آفرین!", "فوکوس لاک", MessageBoxButtons.OK, MessageBoxIcon.Information, MessageBoxDefaultButton.Button1, MessageBoxOptions.RtlReading | MessageBoxOptions.RightAlign);
			}
			catch { }
			ExitThread();
		}

		public void Quit()
		{
			if (closing) return;
			closing = true;
			Cleanup();
			ExitThread();
		}

		void Cleanup()
		{
			if (timer != null)
			{
				timer.Stop();
				timer.Dispose();
				timer = null;
			}
			guard.Remove();
			CloseLocks();
			ShowTaskbar();
			if (widget != null && !widget.IsDisposed)
			{
				widget.ForceClose();
				widget.Dispose();
			}
			widget = null;
		}
	}

	static class Program
	{
		static Mutex single;

		[STAThread]
		static void Main()
		{
			bool fresh = false;
			try { single = new Mutex(true, "FocusLock.Single.4C31", out fresh); }
			catch { fresh = true; }
			if (!fresh)
			{
				MessageBox.Show("فوکوس لاک از قبل در حال اجراست.", "فوکوس لاک", MessageBoxButtons.OK, MessageBoxIcon.Information, MessageBoxDefaultButton.Button1, MessageBoxOptions.RtlReading | MessageBoxOptions.RightAlign);
				return;
			}
			AppDomain.CurrentDomain.ProcessExit += new EventHandler(OnExit);
			Application.EnableVisualStyles();
			Application.SetCompatibleTextRenderingDefault(false);
			Settings saved = Settings.Load();
			SetupForm setup = new SetupForm(saved);
			DialogResult answer = setup.ShowDialog();
			Settings chosen = setup.Result;
			setup.Dispose();
			if (answer != DialogResult.OK) return;
			chosen.Save();
			Application.Run(new AppController(chosen));
		}

		static void OnExit(object sender, EventArgs e)
		{
			try { Taskbar.Show(); }
			catch { }
		}
	}
}
