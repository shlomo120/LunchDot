# LunchDot

A floating glass bubble for Windows that sits on top of every window. Click it and you get a menu of your shortcuts. Each shortcut can do more than open a path: it can run a whole sequence of steps, such as opening a terminal tab, waiting, typing a command and pressing Enter.

[עברית למטה](#עברית)

```
        ╭─────╮
        │ ›_  │   ← drag it anywhere, click for the menu
        ╰─────╯
   ┌──────────────────────────────┐
   │ Project terminal + dev server│
   │ Two tabs: cd + git status    │
   │ Folder: Downloads            │
   │ Website: GitHub              │
   │──────────────────────────────│
   │ Edit shortcuts               │
   │ Exit                         │
   └──────────────────────────────┘
```

## Features

- Always-on-top glass bubble, draggable. It remembers where you left it.
- Left or right click opens the shortcut menu.
- Shortcuts are step sequences: run a program, wait, type text, press keys.
- Typing works with any keyboard layout (Hebrew, English and others), because characters are sent as Unicode.
- Edit `shortcuts.json` and the next click picks up the change. No restart needed.
- Nothing to install. It is one PowerShell script that uses what ships with Windows (PowerShell 5.1 + WPF).

## Requirements

- Windows 10 or 11
- Windows PowerShell 5.1 (built into Windows)
- Optional: [Windows Terminal](https://aka.ms/terminal) for the `wt.exe` examples

## Quick start

1. Download or clone this repo, for example to `%USERPROFILE%\LunchDot`.
2. Run it:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\LunchDot\lunchdot.ps1"
   ```

3. Click the bubble, then choose **Edit shortcuts** to add your own.

### Start with Windows, without a console window

Run this once. It creates a shortcut in your Startup folder:

```powershell
$s = (New-Object -ComObject WScript.Shell).CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\LunchDot.lnk")
$s.TargetPath = "$env:SystemRoot\System32\conhost.exe"
$s.Arguments  = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$env:USERPROFILE\LunchDot\lunchdot.ps1`""
$s.WindowStyle = 7
$s.Save()
```

You can put the same `.lnk` on your desktop, taskbar or dock.

## shortcuts.json

```json
{
  "shortcuts": [
    {
      "name": "Project terminal + dev server",
      "steps": [
        { "run": "wt.exe", "args": "-w 0 nt -d %USERPROFILE%\\Projects\\my-app" },
        { "wait": 1500 },
        { "type": "npm run dev" },
        { "key": "enter" }
      ]
    }
  ]
}
```

| Step | What it does | Example |
|---|---|---|
| `run` | Starts a program, file, folder or URL. Optional `args`, `dir` (working directory) and `"admin": true` (run as administrator, with a UAC prompt). | `{ "run": "explorer.exe", "args": "%USERPROFILE%\\Downloads" }` |
| `wait` | Pauses for N milliseconds. | `{ "wait": 1500 }` |
| `type` | Types text into the focused window. | `{ "type": "git status" }` |
| `key` | Presses a key or a combination. | `{ "key": "enter" }`, `{ "key": "ctrl+shift+t" }` |

- Environment variables such as `%USERPROFILE%` work in `run`, `args`, `dir` and `type`.
- Backslashes in JSON have to be doubled: `C:\\Projects\\my-app`.
- A trailing comma before `]` or `}` is tolerated.
- With `"admin": true`, put the whole command in `args`. Windows blocks keystrokes from a normal app into an elevated window (UIPI), so `type` and `key` can't reach it. Example: `{ "run": "powershell.exe", "args": "-NoExit -Command Restart-Service -Name Spooler", "admin": true }`
- Key names: letters, digits, `enter`, `tab`, `esc`, `space`, `back`, `del`, `up`, `down`, `left`, `right`, `home`, `end`, `F1` to `F12`, plus the modifiers `ctrl`, `shift`, `alt` and `win`. Names come from .NET's `System.Windows.Forms.Keys`.

### Windows Terminal tips

- `-w 0 nt` opens a new tab in the most recent Terminal window. `-w new` opens a new window.
- `-d <folder>` sets the folder the tab starts in.
- `--title "API" --tabColor "#FF8800"` gives the tab a name and a color.

## Run a shortcut from the command line

```powershell
powershell -File lunchdot.ps1 -Run "Project terminal + dev server"
```

## Good to know

- `type` and `key` send keystrokes to **whatever window has focus**. If you click elsewhere while a shortcut is running, the text goes there. Give new windows enough `wait` time to open.
- Errors are shown in a popup and also written to `lunchdot.log` next to the script.
- The bubble's position is saved in `position.json`.

## License

MIT

---

<div dir="rtl">

## עברית

**LunchDot** היא בועת זכוכית קטנה שצפה מעל כל החלונות ב-Windows. לחיצה עליה פותחת תפריט קיצורים. קיצור יכול לעשות יותר מלפתוח נתיב: הוא יכול להריץ רצף פעולות, למשל לפתוח לשונית בטרמינל, לחכות, להקליד פקודה וללחוץ Enter.

### מה יש בה

- בועה שתמיד מעל כל החלונות. אפשר לגרור אותה, והיא זוכרת את המיקום שלה.
- לחיצה (שמאלית או ימנית) פותחת את תפריט הקיצורים.
- כל קיצור הוא רצף שלבים: הפעלת תוכנה, השהיה, הקלדת טקסט, לחיצה על מקשים.
- ההקלדה עובדת בכל שפת מקלדת (עברית, אנגלית ואחרות), כי התווים נשלחים כ-Unicode.
- עורכים את `shortcuts.json` והשינוי נכנס בלחיצה הבאה. אין צורך להפעיל מחדש.
- אין מה להתקין: זה סקריפט PowerShell אחד שמשתמש במה שכבר קיים ב-Windows.

### דרישות

- Windows 10 או 11
- Windows PowerShell 5.1 (מגיע עם Windows)
- אופציונלי: Windows Terminal, בשביל הדוגמאות עם `wt.exe`

### התחלה מהירה

1. מורידים או משכפלים את הריפו, למשל ל-`%USERPROFILE%\LunchDot`.
2. מריצים:

</div>

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\LunchDot\lunchdot.ps1"
```

<div dir="rtl">

3. לוחצים על הבועה, ואז על **Edit shortcuts** כדי להוסיף קיצורים משלכם.

כדי שהבועה תעלה אוטומטית עם Windows ובלי חלון קונסול, מריצים פעם אחת את קטע הקוד שבחלק האנגלי, תחת "Start with Windows, without a console window".

### סוגי השלבים ב-shortcuts.json

| שלב | מה הוא עושה |
|---|---|
| `run` | מפעיל תוכנה, קובץ, תיקייה או כתובת אינטרנט. אפשר להוסיף `args` (פרמטרים), `dir` (תיקיית עבודה) ו-`"admin": true` (הרצה כמנהל, עם אישור UAC). |
| `wait` | השהיה של מספר מילישניות. |
| `type` | מקליד טקסט לחלון שנמצא בפוקוס. |
| `key` | לוחץ על מקש או על צירוף מקשים, למשל `enter` או `ctrl+shift+t`. |

- משתני סביבה כמו `%USERPROFILE%` עובדים ב-`run`, ב-`args`, ב-`dir` וב-`type`.
- ב-JSON צריך לכתוב כל לוכסן הפוך פעמיים: `C:\\Projects\\my-app`.
- פסיק מיותר לפני `]` או `}` לא שובר את הקובץ.
- עם `"admin": true` צריך לשים את כל הפקודה ב-`args`. Windows חוסם הקלדה מתוכנה רגילה לחלון שרץ כמנהל, ולכן `type` ו-`key` לא יגיעו אליו.

### טיפים ל-Windows Terminal

- `-w 0 nt` פותח לשונית חדשה בחלון הטרמינל האחרון. `-w new` פותח חלון חדש.
- `-d <תיקייה>` קובע באיזו תיקייה הלשונית תיפתח.
- `--title "API" --tabColor "#FF8800"` נותן ללשונית שם וצבע.

### חשוב לדעת

- `type` ו-`key` שולחים הקשות **לחלון שנמצא בפוקוס**. אם תלחצו על חלון אחר באמצע רצף, הטקסט יוקלד לשם. כדאי לתת לחלונות חדשים מספיק זמן `wait` כדי להיפתח.
- שגיאות מוצגות בחלון קופץ ונשמרות גם בקובץ `lunchdot.log` שליד הסקריפט.

### רישיון

MIT

</div>
