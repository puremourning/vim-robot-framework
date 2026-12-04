" vim-robotframework: helpers for running Robot Framework tests.

let s:cpo_save = &cpo
set cpo&vim

let s:root = expand( '<sfile>:p:h:h' )
let s:listener = s:root . '/python/VimQuickfix.py'

" Section names, normalised from the header text.
let s:sections = [
      \   [ '^test', 'tests' ],
      \   [ '^task', 'tasks' ],
      \   [ '^keyword', 'keywords' ],
      \   [ '^setting', 'settings' ],
      \   [ '^variable', 'variables' ],
      \   [ '^comment', 'comments' ],
      \ ]

" Lines at column 0 which aren't headers, comments or continuations: in the
" Test Cases, Tasks and Keywords sections, these are names of definitions.
let s:definition_pattern = '^[^ \t#*.]'


" makeprg {{{

function! robot#Command() abort
  if exists( 'g:robot_command' )
    return g:robot_command
  endif
  let venv = findfile( '.venv/bin/robot', expand( '%:p:h' ) . ';' )
  return empty( venv ) ? 'robot' : fnamemodify( venv, ':p' )
endfunction


" robotcode lives next to robot (e.g. in the same venv).
function! robot#RobotCodeCommand() abort
  if exists( 'g:robot_robotcode_command' )
    return g:robot_robotcode_command
  endif
  let robot = robot#Command()
  if robot =~# '/'
    let robotcode = fnamemodify( robot, ':h' ) . '/robotcode'
    if executable( robotcode )
      return robotcode
    endif
  endif
  return 'robotcode'
endfunction


function! robot#MakePrg() abort
  let args = [ shellescape( robot#Command() ),
             \ '--listener', shellescape( s:listener ),
             \ '--consolecolors', 'off',
             \ '--consolemarkers', 'off' ]

  let output_dir = get( g:, 'robot_output_dir', '' )
  if !empty( output_dir )
    call extend( args, [ '--outputdir', shellescape( output_dir ) ] )
  endif

  let extra = get( g:, 'robot_args', [] )
  if type( extra ) == v:t_list
    call extend( args, map( copy( extra ), 'shellescape( v:val )' ) )
  elseif !empty( extra )
    call add( args, extra )
  endif

  return join( args ) . ' $*'
endfunction

" }}}
" Structure {{{

function! s:NormaliseHeader( line ) abort
  let name = tolower( trim( substitute( a:line, '\*', '', 'g' ) ) )
  for [ pattern, section ] in s:sections
    if name =~# pattern
      return section
    endif
  endfor
  return ''
endfunction


" Returns the section ('tests', 'tasks', 'keywords', 'settings', 'variables',
" 'comments' or '' before the first header) containing line |lnum|.
function! robot#Section( lnum ) abort
  let lnum = a:lnum
  while lnum > 0
    let line = getline( lnum )
    if line =~# '^\*'
      return s:NormaliseHeader( line )
    endif
    let lnum -= 1
  endwhile
  return ''
endfunction


function! s:DefinitionName( line ) abort
  return matchstr( a:line, '^.\{-}\ze\%(\s\{2,}\|\t\|\s*$\)' )
endfunction


" Returns { 'lnum':, 'name':, 'section': } for the test, task or keyword
" containing line |lnum|, or {} if there isn't one.
function! robot#DefinitionAt( lnum ) abort
  let lnum = a:lnum
  while lnum > 0
    let line = getline( lnum )
    if line =~# '^\*'
      return {}
    endif
    if line =~# s:definition_pattern
      let section = robot#Section( lnum )
      if index( [ 'tests', 'tasks', 'keywords' ], section ) < 0
        return {}
      endif
      return { 'lnum': lnum,
             \ 'name': s:DefinitionName( line ),
             \ 'section': section }
    endif
    let lnum -= 1
  endwhile
  return {}
endfunction


" Returns the name of the test or task under the cursor, or ''.
function! robot#TestUnderCursor() abort
  let definition = robot#DefinitionAt( line( '.' ) )
  if empty( definition ) || definition.section ==# 'keywords'
    return ''
  endif
  return definition.name
endfunction

" }}}
" Running {{{

function! s:Error( msg ) abort
  echohl ErrorMsg
  echomsg a:msg
  echohl None
endfunction


" Robot's --test takes a glob-like pattern, so escape the special characters.
function! robot#TestPattern( name ) abort
  return substitute( a:name, '[][*?]', '[&]', 'g' )
endfunction


function! s:Make( args, target ) abort
  if &modified && !empty( expand( '%' ) )
    update
  endif
  compiler robot
  let s:last_target = a:target
  let make = get( g:, 'robot_make_command',
                \ exists( ':Make' ) == 2 ? 'Make' : 'make' )
  execute make join( filter( [ a:args, shellescape( a:target, 1 ) ],
                           \ '!empty( v:val )' ) )
endfunction


function! robot#RunFile( args ) abort
  call s:Make( a:args, expand( '%:p' ) )
endfunction


function! robot#RunTest( args ) abort
  let name = robot#TestUnderCursor()
  if empty( name )
    call s:Error( 'No test or task under the cursor' )
    return
  endif
  echomsg "Running test '" . name . "'"
  call s:Make( '--test ' . shellescape( robot#TestPattern( name ), 1 )
             \ . ' ' . a:args,
             \ expand( '%:p' ) )
endfunction


function! robot#RunAll( args ) abort
  call s:Make( a:args, get( b:, 'robot_suite', get( g:, 'robot_suite', '.' ) ) )
endfunction


function! robot#DryRun( args ) abort
  call s:Make( '--dryrun ' . a:args, expand( '%:p' ) )
endfunction


function! s:OutputFile( name ) abort
  let dir = get( g:, 'robot_output_dir', '' )
  return fnamemodify( ( empty( dir ) ? getcwd() : dir ) . '/' . a:name, ':p' )
endfunction


function! robot#RerunFailed( args ) abort
  let output = s:OutputFile( 'output.xml' )
  if !filereadable( output )
    call s:Error( 'No previous results: ' . output . ' not found' )
    return
  endif
  call s:Make( '--rerunfailed ' . shellescape( output, 1 ) . ' ' . a:args,
             \ get( s:, 'last_target', expand( '%:p' ) ) )
endfunction


function! robot#OpenLog() abort
  let log = s:OutputFile( 'log.html' )
  if !filereadable( log )
    call s:Error( 'No log: ' . log . ' not found' )
    return
  endif
  if exists( ':Open' ) == 2
    execute 'Open' fnameescape( log )
  elseif has( 'mac' )
    call system( 'open ' . shellescape( log ) )
  else
    call system( 'xdg-open ' . shellescape( log ) )
  endif
endfunction

" }}}
" Motions and folding {{{

" Jump to the next (dir > 0) or previous section header or test, task or
" keyword definition.
function! robot#NextDefinition( dir, count ) abort
  normal! m'
  let flags = a:dir > 0 ? 'W' : 'bW'
  for _ in range( a:count )
    while 1
      let lnum = search( '^\*\|' . s:definition_pattern, flags )
      if lnum == 0
        return
      endif
      if getline( lnum ) =~# '^\*' ||
            \ index( [ 'tests', 'tasks', 'keywords' ],
            \        robot#Section( lnum ) ) >= 0
        break
      endif
    endwhile
  endfor
endfunction


" Sections are fold level 1, and anything starting at column 0 (tests,
" keywords, settings, variables) starts a level 2 fold.
function! robot#FoldExpr( lnum ) abort
  let line = getline( a:lnum )
  if line =~# '^\*'
    return '>1'
  elseif line =~# s:definition_pattern
    return '>2'
  endif
  return '='
endfunction

" }}}

let &cpo = s:cpo_save
unlet s:cpo_save

" vim: foldmethod=marker
