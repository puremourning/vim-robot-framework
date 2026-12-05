" Vim compiler file
" Compiler: Robot Framework (robot)
"
" Runs `robot` with a listener which prints failures as file:line: message, so
" that :make (or vim-dispatch's :Make) populates the quickfix list.
"
" Options:
"   g:robot_command      the robot executable. Default: the nearest
"                        .venv/bin/robot above the current file, else `robot`
"   g:robot_args         extra arguments for every run (list or string)

if exists( 'current_compiler' )
  finish
endif
let current_compiler = 'robot'

let s:cpo_save = &cpo
set cpo&vim

if exists( ':CompilerSet' ) != 2 " older Vim always used :setlocal
  command -nargs=* CompilerSet setlocal <args>
endif

execute 'CompilerSet makeprg=' . escape( robot#MakePrg(), ' \|"' )

CompilerSet errorformat=
      \%f:%l:\ [FAIL]\ %m,
      \%f:%l:\ [TRACE]\ %m,
      \[\ ERROR\ ]\ Error\ in\ file\ '%f'\ on\ line\ %l:\ %m,
      \[\ WARN\ ]\ Error\ in\ file\ '%f'\ on\ line\ %l:\ %m,
      \%E[\ ERROR\ ]\ %m,
      \%-G%.%#

let &cpo = s:cpo_save
unlet s:cpo_save
