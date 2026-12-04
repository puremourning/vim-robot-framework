" vim-robotframework: debugging with vimspector and robotcode's debug adapter.
"
" Launches use ad-hoc configurations with the adapter inline, so nothing needs
" to be configured in .vimspector.json and vimspector's global adapters and
" configurations are left alone.

let s:cpo_save = &cpo
set cpo&vim

let s:handler = 'vim_robotframework.vimspector.RobotCodeDebugAdapter'


" vimspector expands ${...} in configuration strings; $$ is a literal $.
function! s:Escape( value ) abort
  return substitute( a:value, '\$', '$$', 'g' )
endfunction


" Returns a vimspector ad-hoc configuration (a dict of name -> configuration)
" to debug the current file with robot |args|.
function! robot#vimspector#Configuration( name, args ) abort
  let configuration = {
        \ 'request': 'launch',
        \ 'cwd': s:Escape( getcwd() ),
        \ 'paths': [ s:Escape( expand( '%:p' ) ) ],
        \ 'args': map( copy( a:args ), 's:Escape( v:val )' ),
        \ 'console': 'integratedTerminal',
        \ }

  let output_dir = get( g:, 'robot_output_dir', '' )
  if !empty( output_dir )
    let configuration.outputDir = s:Escape( fnamemodify( output_dir, ':p' ) )
  endif

  " Anything else for robotcode's launch request, e.g. { 'stopOnEntry': v:true }
  call extend( configuration, get( g:, 'robot_debug_launch', {} ) )

  " Answer vimspector's exception breakpoint questions up front: '' means the
  " adapter's default (only uncaught_failed_keyword is on), 'Y' or 'N'.
  let exception_breakpoints = extend( {
        \   'failed_keyword': '',
        \   'uncaught_failed_keyword': '',
        \   'failed_test': '',
        \   'failed_suite': '',
        \ }, get( g:, 'robot_debug_exception_breakpoints', {} ) )

  return { a:name : {
        \   'breakpoints': { 'exception': exception_breakpoints },
        \   'adapter': {
        \     'name': 'robotcode',
        \     'command': [ s:Escape( robot#RobotCodeCommand() ),
        \                  'debug-launch', '--stdio' ],
        \     'custom_handler': s:handler,
        \   },
        \   'configuration': configuration,
        \ } }
endfunction


function! s:Launch( name, args ) abort
  if &modified && !empty( expand( '%' ) )
    update
  endif
  try
    call vimspector#LaunchWithConfigurations(
          \ robot#vimspector#Configuration( a:name, a:args ) )
  catch /^Vim\%((\a\+)\)\=:E117:/
    echohl ErrorMsg
    echomsg 'vimspector is not installed'
    echohl None
  endtry
endfunction


function! robot#vimspector#DebugTest() abort
  let name = robot#TestUnderCursor()
  if empty( name )
    echohl ErrorMsg
    echomsg 'No test or task under the cursor'
    echohl None
    return
  endif
  echomsg "Debugging test '" . name . "'"
  call s:Launch( 'robot: ' . name, [ '--test', robot#TestPattern( name ) ] )
endfunction


function! robot#vimspector#DebugFile() abort
  call s:Launch( 'robot: ' . expand( '%:t' ), [] )
endfunction

let &cpo = s:cpo_save
unlet s:cpo_save
