---
trigger: always_on
---

# Global Rules

- Never output the emdash character (U+2014) anywhere (chat, code, comments, docs, commit messages). Use a hyphen (-), comma, colon, or period instead.
- After finishing a task, report the result and stop. Never offer explanations, visuals, HTML mockups, or browser previews unless asked.
- Run and verify changed behavior before claiming it works, inspect output for errors, and state anything unverified.
- Never commit or push directly to `main` or `master` unless explicitly instructed in the current session. Work on a feature branch, commit and push there when a task is ready (or open a PR), and only merge to `main` or `master` when asked.
- Never read `.env`, `.env.*` (except `.env.example`), `.zshrc`, `.zsh_history`, or `.ssh/*`, and never run `printenv`, `env`, secret readers, or `gh secret` / `gh repo delete` / `gh org` destructive commands.
- Never run `sudo` unless explicitly requested in the current session.
- Never run recursive or wildcard `rm` (`rm -rf`, `rm -fr`, `rm -r`, or wildcards in `~/content_library` or media dirs). Delete exact file paths one by one only after listing them.
- Always ask before installing new packages (`npm`, `bun`, `pip`, etc.). Prefer `bun` over `npm`/`yarn`, `rg` over `grep`, and `fd` over `find`.
- Restart dev processes by port only (`fuser -k PORT/tcp`), never by process name (`pkill`, `killall`).
- When asked to open a URL for the user to view, use `xdg-open "<url>"` (background, disowned), not an isolated automation browser. Reserve browser automation tools for debugging and testing.
