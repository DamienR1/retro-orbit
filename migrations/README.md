# Migrations

Small scripts that bring an existing install in line with a new Retro Orbit release.
`retro-orbit update` runs each pending one once, oldest first, after installing the new files.
Done ones are recorded in `~/.local/state/retro-orbit/migrations/`. A fresh install marks
every existing migration as done.

- Name: `<unix time>.sh` (`date +%s`). Line 2 is a one-line description, shown while it runs.
- Make it safe to run twice, and never delete the user's files: move them aside instead.
- Exit non-zero to stop the update; that migration runs again next time.
