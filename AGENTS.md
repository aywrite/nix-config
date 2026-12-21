# AGENTS.md

Rules for coding agents working in this repo. See `CLAUDE.md` for layout and commands.

## git-crypt

Some files are encrypted with git-crypt. `.gitattributes` is the source of truth; today that is:

- `programs/shell/shell_exports_work`
- `programs/ssh/homelab/**`

Without the key (the usual case for agents and CI) these files are binary ciphertext.

- Don't edit, reformat, move or delete an encrypted file unless asked to and the repo is unlocked.
- Never copy decrypted contents into other files, commits, PRs or logs.
- Don't widen the patterns in `.gitattributes`. Anything Nix reads at build time (for example with `builtins.readFile`) must stay plaintext, or the config won't build without the key.
- Keep encrypted paths excluded from pre-commit hooks that rewrite files (`trailing-whitespace`, `end-of-file-fixer`).

## Commits and PRs

Every commit message, and every PR/MR title and description, follows [Conventional Commits](https://www.conventionalcommits.org/).

- Header: `type(scope): summary`, for example `fix(ssh): add homelab jump host`.
- Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- Mark breaking changes with `!` after the type or a `BREAKING CHANGE:` footer.
- A PR/MR title is a Conventional Commits header. Its description is written like a commit body: what changed and why, with any footers at the end.
- Commit messages are checked by the `commitizen` commit-msg hook in `.pre-commit-config.yaml`. Install it with `pre-commit install --hook-type pre-commit --hook-type commit-msg`, and don't skip it with `--no-verify`.
