" Vim filetype plugin for Robot Framework (.robot and .resource files).
" Replaces $VIMRUNTIME/ftplugin/robot.vim, which only sets 'comments'.

if exists( 'b:did_ftplugin' )
  finish
endif
let b:did_ftplugin = 1

let s:cpo_save = &cpo
set cpo&vim

setlocal comments=:# commentstring=#\ %s
setlocal expandtab shiftwidth=4 softtabstop=4
setlocal formatoptions-=t formatoptions+=croql
setlocal suffixesadd=.robot,.resource,.py

compiler robot

let b:undo_ftplugin = 'setlocal comments< commentstring< expandtab<'
      \ . ' shiftwidth< softtabstop< formatoptions< suffixesadd<'
      \ . ' makeprg< errorformat<'
      \ . ' | unlet! b:current_compiler'

if !empty( get( g:, 'robot_separator_marker', '' ) ) && has( 'conceal' )
  " The marker is shown by concealing (see syntax/robot.vim)
  setlocal conceallevel=2
  let b:undo_ftplugin .= ' | setlocal conceallevel<'
endif

if get( g:, 'robot_folding', 0 )
  setlocal foldmethod=expr foldexpr=robot#FoldExpr(v:lnum)
  let b:undo_ftplugin .= ' | setlocal foldmethod< foldexpr<'
endif

command! -buffer -nargs=* -complete=file RobotRun
      \ call robot#RunFile( <q-args> )
command! -buffer -nargs=* -complete=file RobotRunTest
      \ call robot#RunTest( <q-args> )
command! -buffer -nargs=* -complete=file RobotRunAll
      \ call robot#RunAll( <q-args> )
command! -buffer -nargs=* -complete=file RobotDryRun
      \ call robot#DryRun( <q-args> )
command! -buffer -nargs=* -complete=file RobotRerunFailed
      \ call robot#RerunFailed( <q-args> )
command! -buffer -nargs=0 RobotOpenLog call robot#OpenLog()
command! -buffer -nargs=0 -bang RobotDebugTest
      \ call robot#vimspector#DebugTest( <bang>0 )
command! -buffer -nargs=0 -bang RobotDebugFile
      \ call robot#vimspector#DebugFile( <bang>0 )
command! -buffer -range RobotAlignPipes
      \ call robot#AlignPipes( <line1>, <line2>, <range> )

let b:undo_ftplugin .= ' | delcommand -buffer RobotRun'
      \ . ' | delcommand -buffer RobotRunTest'
      \ . ' | delcommand -buffer RobotRunAll'
      \ . ' | delcommand -buffer RobotDryRun'
      \ . ' | delcommand -buffer RobotRerunFailed'
      \ . ' | delcommand -buffer RobotOpenLog'
      \ . ' | delcommand -buffer RobotDebugTest'
      \ . ' | delcommand -buffer RobotDebugFile'
      \ . ' | delcommand -buffer RobotAlignPipes'

if !get( g:, 'no_plugin_maps', 0 ) && !get( g:, 'no_robot_maps', 0 )
  for s:mode in [ 'n', 'x', 'o' ]
    execute s:mode . 'map <buffer> ]] <Plug>(robot-next-definition)'
    execute s:mode . 'map <buffer> [[ <Plug>(robot-prev-definition)'
    " :unmap takes | as part of its argument, hence the :execute
    let b:undo_ftplugin .= ' | execute "silent! ' . s:mode . 'unmap <buffer> ]]"'
          \ . ' | execute "silent! ' . s:mode . 'unmap <buffer> [["'
  endfor
  unlet s:mode
endif

let &cpo = s:cpo_save
unlet s:cpo_save
