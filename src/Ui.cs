using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
using System.Text;

namespace FocusLock
{
	static class Theme
	{
		public static readonly Color WorkTone = Color.FromArgb(0x5E, 0x9F, 0xE8);
		public static readonly Color RestTone = Color.FromArgb(0x72, 0xBC, 0x8F);
		public static readonly Color RestLight = Color.FromArgb(0x8F, 0xD3, 0xAC);
		public static readonly Color Accent = Color.FromArgb(0x27, 0x83, 0xDE);
		public static readonly Color Surface = Color.FromArgb(0x1E, 0x22, 0x26);
		public static readonly Color SurfaceLight = Color.FromArgb(0x26, 0x2B, 0x31);
		public static readonly Color Back = Color.FromArgb(0x14, 0x18, 0x1C);
		public static readonly Color Muted = Color.FromArgb(0x9B, 0xA6, 0xB2);
		public static readonly Color Ink = Color.FromArgb(0xF2, 0xF5, 0xF8);
		public static readonly Color LockTop = Color.FromArgb(0x16, 0x33, 0x25);
		public static readonly Color LockBottom = Color.FromArgb(0x0C, 0x17, 0x12);

		static readonly Dictionary<string, Font> cache = new Dictionary<string, Font>();

		public static Font F(float size, FontStyle style)
		{
			string key = size.ToString(CultureInfo.InvariantCulture) + "|" + ((int)style).ToString(CultureInfo.InvariantCulture);
			Font found;
			if (cache.TryGetValue(key, out found)) return found;
			Font made;
			try { made = new Font("Segoe UI", size, style, GraphicsUnit.Point); }
			catch { made = new Font("Tahoma", size, style, GraphicsUnit.Point); }
			cache[key] = made;
			return made;
		}

		public static Font F(float size)
		{
			return F(size, FontStyle.Regular);
		}
	}

	static class Fa
	{
		const string Digits = "۰۱۲۳۴۵۶۷۸۹";

		public static string Num(string text)
		{
			if (text == null) return "";
			StringBuilder builder = new StringBuilder(text.Length);
			for (int i = 0; i < text.Length; i++)
			{
				char c = text[i];
				if (c >= '0' && c <= '9') builder.Append(Digits[c - '0']);
				else builder.Append(c);
			}
			return builder.ToString();
		}

		public static string Num(int value)
		{
			return Num(value.ToString(CultureInfo.InvariantCulture));
		}

		public static string Clock(int seconds)
		{
			if (seconds < 0) seconds = 0;
			int minutes = seconds / 60;
			int rest = seconds % 60;
			string text = minutes.ToString("00", CultureInfo.InvariantCulture) + ":" + rest.ToString("00", CultureInfo.InvariantCulture);
			return Num(text);
		}
	}

	static class Draw
	{
		public static GraphicsPath Round(Rectangle area, int radius)
		{
			GraphicsPath path = new GraphicsPath();
			int size = radius * 2;
			if (size <= 0 || size > area.Width || size > area.Height)
			{
				path.AddRectangle(area);
				return path;
			}
			path.AddArc(area.Left, area.Top, size, size, 180, 90);
			path.AddArc(area.Right - size, area.Top, size, size, 270, 90);
			path.AddArc(area.Right - size, area.Bottom - size, size, size, 0, 90);
			path.AddArc(area.Left, area.Bottom - size, size, size, 90, 90);
			path.CloseFigure();
			return path;
		}

		public static void Fill(Graphics g, Rectangle area, int radius, Color color)
		{
			using (GraphicsPath path = Round(area, radius))
			using (SolidBrush brush = new SolidBrush(color))
			{
				g.FillPath(brush, path);
			}
		}

		public static void Bar(Graphics g, Rectangle area, double progress, Color track, Color fill)
		{
			int radius = area.Height / 2;
			Fill(g, area, radius, track);
			double ratio = progress;
			if (ratio < 0) ratio = 0;
			if (ratio > 1) ratio = 1;
			int width = (int)Math.Round(area.Width * ratio);
			if (width > area.Height) Fill(g, new Rectangle(area.X, area.Y, width, area.Height), radius, fill);
		}

		public static void Dots(Graphics g, int centerX, int centerY, int count, int done, Color active, Color idle)
		{
			int size = 8;
			int gap = 8;
			int total = count * size + (count - 1) * gap;
			int x = centerX - total / 2;
			for (int i = 0; i < count; i++)
			{
				Color color = idle;
				if (i < done) color = active;
				using (SolidBrush brush = new SolidBrush(color))
				{
					g.FillEllipse(brush, x, centerY - size / 2, size, size);
				}
				x = x + size + gap;
			}
		}

		public static void Text(Graphics g, string text, Font font, Color color, Rectangle area, bool rightToLeft)
		{
			if (text == null) return;
			using (SolidBrush brush = new SolidBrush(color))
			using (StringFormat format = new StringFormat())
			{
				format.Alignment = StringAlignment.Center;
				format.LineAlignment = StringAlignment.Center;
				if (rightToLeft) format.FormatFlags = format.FormatFlags | StringFormatFlags.DirectionRightToLeft;
				g.DrawString(text, font, brush, (RectangleF)area, format);
			}
		}
	}
}
