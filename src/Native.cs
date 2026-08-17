using System;
using System.Runtime.InteropServices;

namespace FocusLock
{
	static class Native
	{
		public const int WH_KEYBOARD_LL = 13;
		public const int WM_KEYDOWN = 0x0100;
		public const int WM_SYSKEYDOWN = 0x0104;
		public const int WM_HOTKEY = 0x0312;
		public const int SW_HIDE = 0;
		public const int SW_SHOW = 5;
		public const uint MOD_ALT = 0x0001;
		public const uint MOD_SHIFT = 0x0004;
		public const int VK_SHIFT = 0x10;
		public const int VK_CONTROL = 0x11;
		public const int VK_MENU = 0x12;
		public const int VK_TAB = 0x09;
		public const int VK_ESCAPE = 0x1B;
		public const int VK_F4 = 0x73;
		public const int VK_LWIN = 0x5B;
		public const int VK_RWIN = 0x5C;

		public delegate IntPtr HookProc(int code, IntPtr message, IntPtr data);

		[StructLayout(LayoutKind.Sequential)]
		public struct KeyInfo
		{
			public uint VkCode;
			public uint ScanCode;
			public uint Flags;
			public uint Time;
			public IntPtr Extra;
		}

		[DllImport("user32.dll", SetLastError = true)]
		public static extern IntPtr SetWindowsHookEx(int type, HookProc proc, IntPtr module, uint thread);

		[DllImport("user32.dll", SetLastError = true)]
		public static extern bool UnhookWindowsHookEx(IntPtr hook);

		[DllImport("user32.dll")]
		public static extern IntPtr CallNextHookEx(IntPtr hook, int code, IntPtr message, IntPtr data);

		[DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
		public static extern IntPtr GetModuleHandle(string name);

		[DllImport("user32.dll")]
		public static extern short GetAsyncKeyState(int key);

		[DllImport("user32.dll", SetLastError = true)]
		public static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);

		[DllImport("user32.dll", SetLastError = true)]
		public static extern bool UnregisterHotKey(IntPtr window, int id);

		[DllImport("user32.dll", CharSet = CharSet.Auto)]
		public static extern IntPtr FindWindow(string className, string caption);

		[DllImport("user32.dll", CharSet = CharSet.Auto)]
		public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string className, string caption);

		[DllImport("user32.dll")]
		public static extern bool ShowWindow(IntPtr window, int command);
	}

	// در زمان استراحت کلیدهای فرار را می‌بلعد
	class KeyGuard
	{
		public bool Active;

		IntPtr hook = IntPtr.Zero;
		Native.HookProc alive;

		public void Install()
		{
			if (hook != IntPtr.Zero) return;
			try
			{
				alive = new Native.HookProc(Callback);
				hook = Native.SetWindowsHookEx(Native.WH_KEYBOARD_LL, alive, Native.GetModuleHandle(null), 0);
			}
			catch { hook = IntPtr.Zero; }
		}

		public void Remove()
		{
			Active = false;
			if (hook == IntPtr.Zero) return;
			try { Native.UnhookWindowsHookEx(hook); }
			catch { }
			hook = IntPtr.Zero;
			alive = null;
		}

		IntPtr Callback(int code, IntPtr message, IntPtr data)
		{
			if (code >= 0 && Active)
			{
				int kind = message.ToInt32();
				if (kind == Native.WM_KEYDOWN || kind == Native.WM_SYSKEYDOWN)
				{
					Native.KeyInfo info = (Native.KeyInfo)Marshal.PtrToStructure(data, typeof(Native.KeyInfo));
					int key = (int)info.VkCode;
					bool alt = Held(Native.VK_MENU);
					bool ctrl = Held(Native.VK_CONTROL);
					if (key == Native.VK_LWIN || key == Native.VK_RWIN) return new IntPtr(1);
					if (alt && (key == Native.VK_TAB || key == Native.VK_ESCAPE || key == Native.VK_F4)) return new IntPtr(1);
					if (ctrl && key == Native.VK_ESCAPE) return new IntPtr(1);
				}
			}
			return Native.CallNextHookEx(hook, code, message, data);
		}

		static bool Held(int key)
		{
			return (Native.GetAsyncKeyState(key) & 0x8000) != 0;
		}
	}

	static class Taskbar
	{
		public static void Hide()
		{
			Apply(Native.SW_HIDE);
		}

		public static void Show()
		{
			Apply(Native.SW_SHOW);
		}

		static void Apply(int command)
		{
			try
			{
				IntPtr tray = Native.FindWindow("Shell_TrayWnd", null);
				if (tray != IntPtr.Zero) Native.ShowWindow(tray, command);
				IntPtr extra = IntPtr.Zero;
				for (int i = 0; i < 8; i++)
				{
					extra = Native.FindWindowEx(IntPtr.Zero, extra, "Shell_SecondaryTrayWnd", null);
					if (extra == IntPtr.Zero) break;
					Native.ShowWindow(extra, command);
				}
			}
			catch { }
		}
	}
}
