using System;
using System.Drawing;
using System.Windows.Forms;

namespace FocusLock
{
	class Preset
	{
		public string Label;
		public int Work;
		public int Short;
		public int Long;

		public Preset(string label, int work, int shortBreak, int longBreak)
		{
			Label = label;
			Work = work;
			Short = shortBreak;
			Long = longBreak;
		}

		public static Preset[] All()
		{
			return new Preset[] {
				new Preset("۲۵ / ۵", 25, 5, 15),
				new Preset("۳۰ / ۵", 30, 5, 20),
				new Preset("۴۵ / ۱۰", 45, 10, 25),
				new Preset("۵۰ / ۱۰", 50, 10, 30)
			};
		}
	}

	public class SetupForm : Form
	{
		public Settings Result;

		NumericUpDown workBox;
		NumericUpDown shortBox;
		NumericUpDown longBox;
		NumericUpDown cycleBox;
		NumericUpDown everyBox;

		public SetupForm(Settings current)
		{
			Result = current.Copy();
			BuildUi();
			workBox.Value = Result.Work;
			shortBox.Value = Result.ShortBreak;
			longBox.Value = Result.LongBreak;
			cycleBox.Value = Result.Cycles;
			everyBox.Value = Result.LongBreakEvery;
		}

		void BuildUi()
		{
			Text = "فوکوس لاک";
			ClientSize = new Size(470, 620);
			FormBorderStyle = FormBorderStyle.FixedDialog;
			MaximizeBox = false;
			MinimizeBox = false;
			StartPosition = FormStartPosition.CenterScreen;
			BackColor = Theme.Back;
			ForeColor = Theme.Ink;
			Font = Theme.F(10);
			RightToLeft = RightToLeft.Yes;
			KeyPreview = true;
			try { Icon = System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath); }
			catch { }

			Caption("فوکوس لاک", 0, 24, 470, 42, 21, FontStyle.Bold, Theme.Ink);
			Caption("زمان‌ها را تنطیم کن و شروع کن", 0, 68, 470, 26, 10.5f, FontStyle.Regular, Theme.Muted);
			Caption("پیش‌تنطیم‌های آماده", 0, 116, 470, 24, 10, FontStyle.Regular, Theme.Muted);

			Preset[] presets = Preset.All();
			int boxWidth = 96;
			int gap = 10;
			int total = presets.Length * boxWidth + (presets.Length - 1) * gap;
			int left = (470 - total) / 2;
			for (int i = 0; i < presets.Length; i++)
			{
				Preset preset = presets[i];
				Button button = Action(preset.Label, left + i * (boxWidth + gap), 148, boxWidth, 38, Theme.SurfaceLight, 11);
				button.Click += delegate(object sender, EventArgs e) { UsePreset(preset); };
			}

			workBox = Field("زمان کار (دقیقه)", 210, 1, 240);
			shortBox = Field("استراحت کوتاه (دقیقه)", 258, 1, 120);
			longBox = Field("استراحت بلند (دقیقه)", 306, 1, 240);
			cycleBox = Field("تعداد دوره‌ها", 354, 1, 24);
			everyBox = Field("استراحت بلند هر چند دوره", 402, 0, 24);

			Caption("اگر مقدار آخر صفر باشد، همیشه استراحت کوتاه انتخاب می‌شود.", 0, 446, 470, 26, 9.5f, FontStyle.Regular, Theme.Muted);

			Button start = Action("شروع تمرکز", 40, 494, 390, 48, Theme.Accent, 13);
			start.Click += new EventHandler(OnStart);
			AcceptButton = start;

			Caption("در زمان استراحت: تایپ skip استراحت را رد می‌کند و unlock برنامه را می‌بندد.\nوقت کار با Alt+Shift+P یا دکمهٔ روی کارت متوقف می‌شود.", 0, 556, 470, 48, 9.5f, FontStyle.Regular, Theme.Muted);
		}

		Label Caption(string text, int x, int y, int width, int height, float size, FontStyle style, Color color)
		{
			Label label = new Label();
			label.Text = text;
			label.AutoSize = false;
			label.SetBounds(x, y, width, height);
			label.Font = Theme.F(size, style);
			label.ForeColor = color;
			label.BackColor = Color.Transparent;
			label.TextAlign = ContentAlignment.MiddleCenter;
			label.RightToLeft = RightToLeft.Yes;
			Controls.Add(label);
			return label;
		}

		NumericUpDown Field(string caption, int y, int min, int max)
		{
			Label label = new Label();
			label.Text = caption;
			label.AutoSize = false;
			label.SetBounds(180, y, 250, 32);
			label.Font = Theme.F(11);
			label.ForeColor = Theme.Ink;
			label.BackColor = Color.Transparent;
			label.TextAlign = ContentAlignment.MiddleRight;
			label.RightToLeft = RightToLeft.Yes;
			Controls.Add(label);

			NumericUpDown box = new NumericUpDown();
			box.Minimum = min;
			box.Maximum = max;
			box.SetBounds(40, y, 120, 32);
			box.Font = Theme.F(13, FontStyle.Bold);
			box.BackColor = Theme.SurfaceLight;
			box.ForeColor = Theme.Ink;
			box.BorderStyle = BorderStyle.None;
			box.TextAlign = HorizontalAlignment.Center;
			box.RightToLeft = RightToLeft.No;
			Controls.Add(box);
			return box;
		}

		Button Action(string text, int x, int y, int width, int height, Color back, float size)
		{
			Button button = new Button();
			button.Text = text;
			button.SetBounds(x, y, width, height);
			button.FlatStyle = FlatStyle.Flat;
			button.FlatAppearance.BorderSize = 0;
			button.BackColor = back;
			button.ForeColor = Theme.Ink;
			button.Font = Theme.F(size, FontStyle.Bold);
			button.Cursor = Cursors.Hand;
			button.UseVisualStyleBackColor = false;
			button.TabStop = false;
			button.RightToLeft = RightToLeft.Yes;
			Controls.Add(button);
			return button;
		}

		void UsePreset(Preset preset)
		{
			workBox.Value = preset.Work;
			shortBox.Value = preset.Short;
			longBox.Value = preset.Long;
		}

		void OnStart(object sender, EventArgs e)
		{
			Settings chosen = Result.Copy();
			chosen.Work = (int)workBox.Value;
			chosen.ShortBreak = (int)shortBox.Value;
			chosen.LongBreak = (int)longBox.Value;
			chosen.Cycles = (int)cycleBox.Value;
			chosen.LongBreakEvery = (int)everyBox.Value;
			chosen.Clamp();
			Result = chosen;
			DialogResult = DialogResult.OK;
			Close();
		}

		protected override void OnKeyDown(KeyEventArgs e)
		{
			base.OnKeyDown(e);
			if (e.KeyCode == Keys.Escape)
			{
				DialogResult = DialogResult.Cancel;
				Close();
			}
		}
	}
}
