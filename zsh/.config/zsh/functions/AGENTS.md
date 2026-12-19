# Functions directory rules

Every function here MUST have a zsh completion file in `../completions`.

- Name file `_<function-name>`. Example: `sys-report` has `../completions/_sys-report`.
- Functions with the same options can share one file. Put each name on the `#compdef` line. Example:
  `_wezterm::send-pane` covers `wezterm::bring-pane`.
- Start file with `#compdef <function-name>`.
- End file with vim modeline used by other completion files.
- Add or change completion in same commit as function.
- Cover every option function parses with `zparseopts`.
- Use `../completions/_sys-report` and `../completions/_mkrepeat` as templates.
- Function with no options and no arguments: completion is `_message 'no arguments'`.
- Internal helpers need no completion. Helpers: `dotfiles::_pick`, `wezterm::_pane`. List new ones here.
- Rebuild `../functions.zwc` after adding or deleting a function.

Read `../completions/AGENTS.md` before writing completion.

## Function body

Start from the `mkfn` skeleton.

- Name grouped functions `ns::verb`. Use kebab-case otherwise. Name a shared private helper file `ns::_name`.
- Set options with `emulate -L zsh`. Parse with `zparseopts -D -F -K` into `opt_*` arrays.
- Help: `Usage: $0 ...`, then `Options:`, then one lowercase line per option.
- `-d, --debug` turns on xtrace. Give `-d` no other meaning. Spell a dry run `--dry-run`.
- Report problems with `log::error` or `log::warn`. Report progress with `log::info`. Do not use `print -u2`.
- Missing argument: `log::error "$0 requires <what>"`. Missing tool:
  `(( $+commands[x] )) || { log::error "$0 requires x"; return 1 }`.
- Run external commands with `command`.
- Name inline helpers `<function>::<name>`. Remove them on return with `always` or `trap ... EXIT`.
- Modeline: `# vim: set et ft=zsh sw=2 sts=2 ts=2 tw=100:`. Vim stops the colon form at the first `:`.
