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
		Rectangle pauseBtn = Rectangle.Empty;
		Rectangle skipBtn = Rectangle.Empty;
		Rectangle exitBtn = Rectangle.Empty;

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

			string title = session.PhaseTitle;
			if (session.Paused) title = title + " (متوقف)";
			Color clockColor = Theme.Ink;
			if (session.Paused) clockColor = Theme.RestLight;

			if (!main)
			{
				Draw.Text(g, title, Theme.F(14, FontStyle.Bold), Theme.RestTone, new Rectangle(0, centerY - 90, full.Width, 40), true);
				Draw.Text(g, Fa.Clock(session.RemainingWhole), Theme.F(54, FontStyle.Bold), clockColor, new Rectangle(0, centerY - 45, full.Width, 100), false);
				return;
			}

			Draw.Text(g, title, Theme.F(19, FontStyle.Bold), Theme.RestTone, new Rectangle(0, centerY - 210, full.Width, 50), true);
			Draw.Text(g, Fa.Clock(session.RemainingWhole), Theme.F(86, FontStyle.Bold), clockColor, new Rectangle(0, centerY - 150, full.Width, 190), false);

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

			int buttonWidth = 200;
			int buttonHeight = 48;
			int gap = 16;
			int rowWidth = buttonWidth * 3 + gap * 2;
			if (rowWidth > full.Width - 80)
			{
				buttonWidth = (full.Width - 80 - gap * 2) / 3;
				if (buttonWidth < 90) buttonWidth = 90;
				rowWidth = buttonWidth * 3 + gap * 2;
			}
			int rowLeft = centerX - rowWidth / 2;
			int rowTop = centerY + 152;
			pauseBtn = new Rectangle(rowLeft, rowTop, buttonWidth, buttonHeight);
			skipBtn = new Rectangle(rowLeft + buttonWidth + gap, rowTop, buttonWidth, buttonHeight);
			exitBtn = new Rectangle(rowLeft + (buttonWidth + gap) * 2, rowTop, buttonWidth, buttonHeight);

			string pauseLabel = "⏸  توقف تایمر";
			if (session.Paused) pauseLabel = "▶  ادامهٔ تایمر";
			Pill(g, pauseBtn, pauseLabel, Theme.Ink);
			Pill(g, skipBtn, "⏭  رد کردن استراحت", Theme.RestLight);
			Pill(g, exitBtn, "✕  بستن برنامه", Theme.Ink);

			Settings config = session.Config;
			string hint = "کلید Space توقف و ادامه · کلید Esc بستن برنامه";
			if (config.SkipWord.Length > 0) hint = hint + " · تایپ " + config.SkipWord + " رد کردن استراحت";
			Draw.Text(g, hint, Theme.F(10.5f), Theme.Muted, new Rectangle(40, rowTop + buttonHeight + 18, full.Width - 80, 40), true);
		}

		void Pill(Graphics g, Rectangle area, string label, Color color)
		{
			Draw.Fill(g, area, 14, Color.FromArgb(40, 255, 255, 255));
			using (Pen edge = new Pen(Color.FromArgb(80, 255, 255, 255)))
			using (GraphicsPath shape = Draw.Round(new Rectangle(area.X, area.Y, area.Width - 1, area.Height - 1), 14))
			{
				g.DrawPath(edge, shape);
			}
			Draw.Text(g, label, Theme.F(11, FontStyle.Bold), color, area, true);
		}

		protected override void OnMouseDown(MouseEventArgs e)
		{
			base.OnMouseDown(e);
			if (!main) return;
			if (pauseBtn.Contains(e.Location))
			{
				app.TogglePause();
				Invalidate();
				return;
			}
			if (skipBtn.Contains(e.Location))
			{
				app.SkipBreak();
				return;
			}
			if (exitBtn.Contains(e.Location))
			{
				app.Quit();
			}
		}

		protected override void OnKeyDown(KeyEventArgs e)
		{
			base.OnKeyDown(e);
			if (e.KeyCode == Keys.Space)
			{
				app.TogglePause();
				Invalidate();
				return;
			}
			if (e.KeyCode == Keys.Escape)
			{
				app.Quit();
			}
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
