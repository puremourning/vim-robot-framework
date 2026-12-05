# vim-robot-framework

[Robot Framework](https://robotframework.org) support for Vim: syntax
highlighting, running tests into the quickfix list, and debugging with
[vimspector](https://github.com/puremourning/vimspector) and
[robotcode](https://github.com/robotcodedev/robotcode).

* **Syntax** for `.robot` and `.resource` files: sections, test/task and keyword
  names, settings, control structures, variables (with `${{ ... }}` highlighted
  as Python), comments and documentation. It's designed to sit underneath
  semantic highlighting from a language server such as robotcode.
* **Running tests** with `:make` (or vim-dispatch's `:Make`): the file, the test
  under the cursor, the whole suite, a dry run, or rerunning failures. A small
  listener reports each failure at the step in the test which failed, followed
  by the keywords it called down to the one that actually failed, so the
  quickfix list takes you to the failing step and `:cnext` walks down the stack.
* **Debugging** the test under the cursor or the current file with vimspector,
  with no `.vimspector.json` needed.
* `]]` / `[[` to move between sections, tests and keywords, and optional
  folding.

<img width="584" height="618" alt="Screenshot 2026-12-05 at 16 32 09" src="https://github.com/user-attachments/assets/55bccf15-f2b4-46b4-99c5-6f6af3ce6230" />

## Requirements

* Vim 8.2 or later.
* Robot Framework. The nearest `.venv/bin/robot` above the file is used if
  there is one, otherwise `robot` from `$PATH`.
* For debugging: vimspector and robotcode (`pip install robotcode[debugger]`),
  and Vim with `+python3`.

## Installation

With any plugin manager, e.g. vim-plug:

```vim
Plug 'puremourning/vim-robot-framework'
```

Or with Vim packages:

```sh
git clone https://github.com/puremourning/vim-robot-framework \
  ~/.vim/pack/plugins/start/vim-robot-framework
```

Then run `:helptags ALL` (or `:helptags` on the plugin's `doc` directory).

## Usage

The plugin defines buffer-local commands in robot files:

| Command             | Does                                                      |
|---------------------|-----------------------------------------------------------|
| `:RobotRun`         | Run the current file                                      |
| `:RobotRunTest`     | Run the test or task under the cursor                     |
| `:RobotRunAll`      | Run the whole suite (`g:robot_suite`, default `.`)        |
| `:RobotDryRun`      | Check the current file with `--dryrun`                    |
| `:RobotRerunFailed` | Rerun the tests that failed last time                     |
| `:RobotOpenLog`     | Open the last `log.html`                                  |
| `:RobotDebugTest`   | Debug the test or task under the cursor with vimspector   |
| `:RobotDebugFile`   | Debug the current file with vimspector                    |
| `:RobotDebugTest!`  | Debug the Python libraries under the test, with debugpy   |
| `:RobotDebugFile!`  | Debug the Python libraries under the file, with debugpy   |
| `:RobotAlignPipes`  | Align pipe separated (`\| cell \| cell`) lines into columns |

Extra arguments go to robot, e.g. `:RobotRun --include smoke`.

No mappings are defined apart from `]]` and `[[`. Map the `<Plug>` mappings you
want, e.g. in `~/.vim/after/ftplugin/robot.vim`:

```vim
nmap <buffer> <leader>rt <Plug>(robot-run-test)
nmap <buffer> <leader>rf <Plug>(robot-run-file)
nmap <buffer> <leader>dt <Plug>(robot-debug-test)
```

See `:help robotframework` for all of the mappings and options.

## Debugging

`:RobotDebugTest` and `:RobotDebugFile` launch vimspector with robotcode's debug
adapter directly, using the robotcode next to the robot that would be run.

A third configuration, "robot: current file (robot and Python)", debugs both at
once: robotcode starts debugpy in the robot process, and the plugin attaches a
child vimspector session to it, so you can step through the test and stop in
your library. It needs `debugpy` installed in the project's virtualenv.

To debug your Python keyword libraries instead, `:RobotDebugTest!` and
`:RobotDebugFile!` run `python -m robot` under vimspector's debugpy gadget, so
you can set breakpoints in the `.py` files.

The plugin also provides a `robotcode` adapter and configurations for both in
`vimspector/`, which vimspector reads from `'runtimepath'`. With those, plain
`:VimspectorContinue` (`<F5>`) works in a robot file too. They run `robotcode`
and `python3` from `$PATH`, so activate the project's virtualenv (e.g. with
direnv), or override them in a `.vimspector.json`.

robotcode's debug adapter waits up to 15 seconds after each test and suite
event for an acknowledgement that only its VS Code extension sends, which makes
debugging painfully slow in other clients. The plugin includes a vimspector
`custom_handler` (`vim_robotframework.vimspector.RobotCodeDebugAdapter`) which
sends it. You can use it in your own adapter configurations:

```json
{
  "adapters": {
    "robotcode": {
      "command": [ "robotcode", "debug-launch", "--stdio" ],
      "custom_handler": "vim_robotframework.vimspector.RobotCodeDebugAdapter"
    }
  }
}
```

## Language server

This plugin doesn't include a language server client. For completion,
diagnostics, go-to-definition, formatting and semantic highlighting, use
robotcode's language server (`robotcode language-server`) with your LSP client
of choice.

## License

MIT. See [LICENSE](LICENSE).
