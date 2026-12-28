# Path Pals Workspace Rules

## Mandatory Living Context & Chat History Maintenance

This project maintains a persistent context-window and chronological history file at [PROJECT_CONTEXT_HISTORY.md](file:///e:/Path_Pals/PROJECT_CONTEXT_HISTORY.md).

1. **At the start of any new chat or resumed task:** Read `PROJECT_CONTEXT_HISTORY.md` first so you have the full project status, architecture rules, technical gotchas, and chronological history.
2. **At the end of every chat turn where work, investigation, decisions, tests, or builds happened (before giving your final reply to the user):** Update `PROJECT_CONTEXT_HISTORY.md`:
   - Refresh `Last Updated`, `Current Project State`, and any changed sections in **Section 1 (Current Work Status)** or **Section 2 (Active Code Map / Rules)**.
   - Append a concise chronological entry under **Section 3 (Complete Chronological History)** and a new row to **Section 4 (Per-Chat Update Log)** recording the date/time, user request summary, files changed, and exact observed test/build verification results.
   - Keep `PROJECT_CONTEXT_HISTORY.md` strictly accurate (never claim unverified tests, builds, or file paths).
3. **Never skip updating `PROJECT_CONTEXT_HISTORY.md`** when wrapping up a conversation unless the turn was a single-word greeting with no repository context or action.
