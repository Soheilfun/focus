using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace FocusLock
{
	// کارت کوچک بازهٔ کار — بالای همهٔ پنجره‌ها و قابل جابه‌جایی
	public class WidgetForm : Form
	{
		const int HotkeyId = 0x4C31;
		const int QuitHotkeyId = 0x4C32;

		AppController app;
		Rectangle pauseHit = new Rectangle(14, 14, 34, 30);
		Rectangle gearHit = new Rectangle(52, 14, 34, 30);
		Rectangle stopHit = new Rectangle(90, 14, 34, 30);
		Rectangle closeHit = new Rectangle(252, 14, 34, 30);
		bool dragging;
		Point dragFrom;
		string typed = "";
		bool allowClose;

		public WidgetForm(AppController controller)
		{
			app = controller;
			FormBorderStyle = FormBorderStyle.None;
			ShowInTaskbar = false;
			TopMost = true;
			StartPosition = FormStartPosition.Manual;
			ClientSize = new Size(300, 170);
			BackColor = Theme.Surface;
			DoubleBuffered = true;
			KeyPreview = true;
			Text = "Focus Lock";
			Rectangle area = Screen.PrimaryScreen.WorkingArea;
			Location = new Point(area.Right - Width - 28, area.Top + 28);
			using (GraphicsPath shape = Draw.Round(new Rectangle(0, 0, Width, Height), 18))
			{
				Region = new Region(shape);
			}
		}

		public void ForceClose()
		{
			allowClose = true;
			Close();
		}

		protected override void OnHandleCreated(EventArgs e)
		{
			base.OnHandleCreated(e);
			try { Native.RegisterHotKey(Handle, HotkeyId, Native.MOD_ALT | Native.MOD_SHIFT, (uint)Keys.P); }
			catch { }
			try { Native.RegisterHotKey(Handle, QuitHotkeyId, Native.MOD_ALT | Native.MOD_SHIFT, (uint)Keys.Q); }
			catch { }
		}

		protected override void OnHandleDestroyed(EventArgs e)
		{
			try { Native.UnregisterHotKey(Handle, HotkeyId); }
			catch { }
			try { Native.UnregisterHotKey(Handle, QuitHotkeyId); }
			catch { }
			base.OnHandleDestroyed(e);
		}

		protected override void WndProc(ref Message m)
		{
			if (m.Msg == Native.WM_HOTKEY)
			{
				int id = m.WParam.ToInt32();
				if (id == HotkeyId) app.TogglePause();
				else if (id == QuitHotkeyId)
				{
					app.Quit();
					return;
				}
			}
			base.WndProc(ref m);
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
			Color tone = Theme.WorkTone;
			if (session.IsBreak) tone = Theme.RestTone;

			Draw.Fill(g, new Rectangle(0, 0, Width, Height), 18, Theme.Surface);
			using (Pen edge = new Pen(Color.FromArgb(48, 255, 255, 255)))
			using (GraphicsPath shape = Draw.Round(new Rectangle(0, 0, Width - 1, Height - 1), 18))
			{
				g.DrawPath(edge, shape);
			}

			string title = session.PhaseTitle;
			if (session.Paused) title = "متوقف";
			Draw.Text(g, title, Theme.F(11, FontStyle.Bold), tone, new Rectangle(126, 12, 122, 34), true);

			Color clockColor = Theme.Ink;
			if (session.Paused) clockColor = Theme.Muted;
			Draw.Text(g, Fa.Clock(session.RemainingWhole), Theme.F(38, FontStyle.Bold), clockColor, new Rectangle(0, 48, 300, 66), false);

			string glyph = "⏸";
			if (session.Paused) glyph = "▶";
			Color glyphColor = Theme.Ink;
			if (!session.CanPause) glyphColor = Theme.Muted;
			Draw.Text(g, glyph, Theme.F(13), glyphColor, pauseHit, false);
			Draw.Text(g, "⚙", Theme.F(13), Theme.Muted, gearHit, false);
			Draw.Text(g, "⏹", Theme.F(13), Theme.Muted, stopHit, false);
			Draw.Text(g, "✕", Theme.F(13), Theme.Muted, closeHit, false);

			Draw.Bar(g, new Rectangle(24, 122, 252, 6), session.Progress, Theme.SurfaceLight, tone);

			int cycles = session.Config.Cycles;
			if (cycles <= 8) Draw.Dots(g, 150, 148, cycles, session.DoneCycles, tone, Theme.SurfaceLight);
			else
			{
				string text = "دورهٔ " + Fa.Num(session.Cycle) + " از " + Fa.Num(cycles);
				Draw.Text(g, text, Theme.F(9.5f), Theme.Muted, new Rectangle(0, 136, 300, 26), true);
			}
		}

		protected override void OnMouseDown(MouseEventArgs e)
		{
			base.OnMouseDown(e);
			Activate();
			if (pauseHit.Contains(e.Location))
			{
				app.TogglePause();
				Invalidate();
				return;
			}
			if (gearHit.Contains(e.Location))
			{
				app.OpenSetup();
				return;
			}
			if (stopHit.Contains(e.Location))
			{
				app.StopSession();
				return;
			}
			if (closeHit.Contains(e.Location))
			{
				app.Quit();
				return;
			}
			dragging = true;
			dragFrom = e.Location;
		}

		protected override void OnMouseMove(MouseEventArgs e)
		{
			base.OnMouseMove(e);
			if (!dragging) return;
			Location = new Point(Location.X + e.X - dragFrom.X, Location.Y + e.Y - dragFrom.Y);
		}

		protected override void OnMouseUp(MouseEventArgs e)
		{
			base.OnMouseUp(e);
			dragging = false;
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
			string word = app.Current.Config.UnlockWord;
			if (word.Length > 0 && typed.EndsWith(word)) app.Quit();
		}
	}
}
