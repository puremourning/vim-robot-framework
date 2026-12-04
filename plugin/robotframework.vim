" vim-robotframework: <Plug> mappings. None are mapped by default (except the
" ]] and [[ motions, set in the ftplugin); map them in your own config, e.g.
"
"   autocmd FileType robot nmap <buffer> <leader>t <Plug>(robot-run-test)

if exists( 'g:loaded_robotframework' )
  finish
endif
let g:loaded_robotframework = 1

nnoremap <silent> <Plug>(robot-run-file)      <Cmd>call robot#RunFile( '' )<CR>
nnoremap <silent> <Plug>(robot-run-test)      <Cmd>call robot#RunTest( '' )<CR>
nnoremap <silent> <Plug>(robot-run-all)       <Cmd>call robot#RunAll( '' )<CR>
nnoremap <silent> <Plug>(robot-dry-run)       <Cmd>call robot#DryRun( '' )<CR>
nnoremap <silent> <Plug>(robot-rerun-failed)  <Cmd>call robot#RerunFailed( '' )<CR>
nnoremap <silent> <Plug>(robot-open-log)      <Cmd>call robot#OpenLog()<CR>
nnoremap <silent> <Plug>(robot-align-pipes)   <Cmd>call robot#AlignPipes( 0, 0, 0 )<CR>
xnoremap <silent> <Plug>(robot-align-pipes)   :<C-u>call robot#AlignPipes( line( "'<" ), line( "'>" ), 2 )<CR>

" Debugging with vimspector (and robotcode's debug adapter)
nnoremap <silent> <Plug>(robot-debug-test)    <Cmd>call robot#vimspector#DebugTest()<CR>
nnoremap <silent> <Plug>(robot-debug-file)    <Cmd>call robot#vimspector#DebugFile()<CR>
" ... or the Python libraries it uses, with debugpy
nnoremap <silent> <Plug>(robot-debug-test-python) <Cmd>call robot#vimspector#DebugTest( 1 )<CR>
nnoremap <silent> <Plug>(robot-debug-file-python) <Cmd>call robot#vimspector#DebugFile( 1 )<CR>

for s:mode in [ 'n', 'x', 'o' ]
  execute s:mode . 'noremap <silent> <Plug>(robot-next-definition)'
        \ '<Cmd>call robot#NextDefinition( 1, v:count1 )<CR>'
  execute s:mode . 'noremap <silent> <Plug>(robot-prev-definition)'
        \ '<Cmd>call robot#NextDefinition( -1, v:count1 )<CR>'
endfor
unlet s:mode
