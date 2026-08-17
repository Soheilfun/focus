using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace FocusLock
{
	// صفحهٔ قفل استراحت — برای هر نمایشگر یک پنجره
	public class LockForm : Form
	{
		AppController app;
		bool main;
		bool allowClose;
		string typed = "";

		public LockForm(AppController controller, Screen screen, bool isMain)
		{
			app = controller;
			main = isMain;
			FormBorderStyle = FormBorderStyle.None;
			ShowInTaskbar = false;
			ControlBox = false;
			StartPosition = FormStartPosition.Manual;
			Bounds = screen.Bounds;
			TopMost = true;
			BackColor = Theme.LockBottom;
			DoubleBuffered = true;
			KeyPreview = true;
			Text = "Focus Lock";
		}

		public void ForceClose()
		{
			allowClose = true;
			Close();
		}

		protected override void OnShown(EventArgs e)
		{
			base.OnShown(e);
			TopMost = true;
			if (main)
			{
				Activate();
				Focus();
			}
		}

		protected override void OnDeactivate(EventArgs e)
		{
			base.OnDeactivate(e);
			if (!main || allowClose || !app.Locked) return;
			try
			{
				BeginInvoke(new MethodInvoker(Reclaim));
			}
			catch { }
		}

		void Reclaim()
		{
			if (IsDisposed || allowClose || !app.Locked) return;
			TopMost = true;
			try { Activate(); }
			catch { }
		}

		protected override void OnFormClosing(FormClosingEventArgs e)
		{
			if (!allowClose && e.CloseReason == CloseReason.UserClosing)
			{
				e.Cancel = true;
				return;
			}
			base.OnFormClosing(e);
		}

		protected override void OnPaint(PaintEventArgs e)
		{
			Graphics g = e.Graphics;
			g.SmoothingMode = SmoothingMode.AntiAlias;
			Session session = app.Current;
			Rectangle full = new Rectangle(0, 0, ClientSize.Width, ClientSize.Height);
			if (full.Width <= 0 || full.Height <= 0) return;
			using (LinearGradientBrush background = new LinearGradientBrush(full, Theme.LockTop, Theme.LockBottom, LinearGradientMode.Vertical))
			{
				g.FillRectangle(background, full);
			}

			int centerX = full.Width / 2;
			int centerY = full.Height / 2;

			if (!main)
			{
				Draw.Text(g, session.PhaseTitle, Theme.F(14, FontStyle.Bold), Theme.RestTone, new Rectangle(0, centerY - 90, full.Width, 40), true);
				Draw.Text(g, Fa.Clock(session.RemainingWhole), Theme.F(54, FontStyle.Bold), Theme.Ink, new Rectangle(0, centerY - 45, full.Width, 100), false);
				return;
			}

			Draw.Text(g, session.PhaseTitle, Theme.F(19, FontStyle.Bold), Theme.RestTone, new Rectangle(0, centerY - 210, full.Width, 50), true);
			Draw.Text(g, Fa.Clock(session.RemainingWhole), Theme.F(86, FontStyle.Bold), Theme.Ink, new Rectangle(0, centerY - 150, full.Width, 190), false);

			int barWidth = 440;
			if (barWidth > full.Width - 120) barWidth = full.Width - 120;
			if (barWidth > 40) Draw.Bar(g, new Rectangle(centerX - barWidth / 2, centerY + 70, barWidth, 8), session.Progress, Color.FromArgb(46, 255, 255, 255), Theme.RestLight);

			int cycles = session.Config.Cycles;
			if (cycles <= 10) Draw.Dots(g, centerX, centerY + 108, cycles, session.DoneCycles, Theme.RestLight, Color.FromArgb(60, 255, 255, 255));
			else
			{
				string text = "دورهٔ " + Fa.Num(session.Cycle) + " از " + Fa.Num(cycles);
				Draw.Text(g, text, Theme.F(11), Theme.RestLight, new Rectangle(0, centerY + 96, full.Width, 28), true);
			}

			Settings config = session.Config;
			string hint;
			if (config.SkipWord.Length > 0) hint = "برای رد کردن این استراحت کلمهٔ " + config.SkipWord + " و برای بستن برنامه کلمهٔ " + config.UnlockWord + " را تایپ کن";
			else hint = "برای بستن برنامه کلمهٔ " + config.UnlockWord + " را تایپ کن";
			Draw.Text(g, hint, Theme.F(11), Theme.Muted, new Rectangle(40, centerY + 150, full.Width - 80, 60), true);
		}

		protected override void OnKeyPress(KeyPressEventArgs e)
		{
			base.OnKeyPress(e);
			char c = char.ToLowerInvariant(e.KeyChar);
			if (c < 'a' || c > 'z')
			{
				typed = "";
				return;
			}
			typed = typed + c;
			if (typed.Length > 24) typed = typed.Substring(typed.Length - 24);
			Settings config = app.Current.Config;
			if (config.UnlockWord.Length > 0 && typed.EndsWith(config.UnlockWord))
			{
				typed = "";
				app.Quit();
				return;
			}
			if (config.SkipWord.Length > 0 && typed.EndsWith(config.SkipWord))
			{
				typed = "";
				app.SkipBreak();
			}
		}
	}
}
