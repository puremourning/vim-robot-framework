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


" The python which runs robot, e.g. the venv's, for debugging libraries.
function! robot#PythonCommand() abort
  if exists( 'g:robot_python_command' )
    return g:robot_python_command
  endif
  let robot = robot#Command()
  if robot =~# '/'
    for name in [ 'python3', 'python' ]
      let python = fnamemodify( robot, ':h' ) . '/' . name
      if executable( python )
        return python
      endif
    endfor
  endif
  return exepath( 'python3' )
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
" Pipe separated format {{{

" Like robot: a line in the pipe format starts with '|' and then whitespace (or
" nothing), and cells are separated by a '|' with whitespace either side.
function! s:IsPipeLine( line ) abort
  return a:line =~# '^|\%(\s\|$\)'
endfunction


" Returns [ cells, has_trailing_pipe ] for a pipe separated line. The leading
" pipe isn't a cell; an indent shows up as empty cells.
function! s:PipeCells( line ) abort
  let rest = substitute( a:line, '^|\s*', '', '' )
  let rest = substitute( rest, '\s\+$', '', '' )
  let cells = []
  let trailing = 0
  while !empty( rest )
    if rest =~# '^|\%(\s\|$\)'
      " A separator straight away: an empty cell
      call add( cells, '' )
      let rest = substitute( rest, '^|\s*', '', '' )
      continue
    endif
    let [ _, start, end ] = matchstrpos( rest, '\s\+|\%(\s\+\|$\)' )
    if start < 0
      call add( cells, rest )
      break
    endif
    call add( cells, rest[ : start - 1 ] )
    let rest = rest[ end : ]
    if empty( rest )
      let trailing = 1
    endif
  endwhile
  return [ cells, trailing ]
endfunction


" Align the cells of each block of consecutive pipe separated lines in
" line1..line2 into columns. Without a range, align the block around the
" cursor. The last cell of each line (often a comment or a long value) isn't
" padded, unless the line ends with a pipe. Other lines are untouched.
function! robot#AlignPipes( line1, line2, has_range ) abort
  let [ first, last ] = [ a:line1, a:line2 ]
  if !a:has_range
    if !s:IsPipeLine( getline( '.' ) )
      call s:Error( 'Not a pipe separated line' )
      return
    endif
    let [ first, last ] = [ line( '.' ), line( '.' ) ]
    while first > 1 && s:IsPipeLine( getline( first - 1 ) )
      let first -= 1
    endwhile
    while last < line( '$' ) && s:IsPipeLine( getline( last + 1 ) )
      let last += 1
    endwhile
  endif

  let block = []
  for lnum in range( first, last )
    if s:IsPipeLine( getline( lnum ) )
      call add( block, lnum )
    else
      call s:AlignPipeBlock( block )
      let block = []
    endif
  endfor
  call s:AlignPipeBlock( block )
endfunction


function! s:AlignPipeBlock( lines ) abort
  let rows = []
  let widths = []
  for lnum in a:lines
    let [ cells, trailing ] = s:PipeCells( getline( lnum ) )
    call add( rows, [ lnum, cells, trailing ] )
    for i in range( len( cells ) )
      if i == len( cells ) - 1 && !trailing
        break
      endif
      if i >= len( widths )
        call add( widths, 0 )
      endif
      let widths[ i ] = max( [ widths[ i ], strdisplaywidth( cells[ i ] ) ] )
    endfor
  endfor

  for [ lnum, cells, trailing ] in rows
    let out = '|'
    for i in range( len( cells ) )
      let cell = cells[ i ]
      if i == len( cells ) - 1 && !trailing
        let out .= ' ' . cell
      elseif widths[ i ] == 0
        " A column which is always empty, e.g. the indent: '| |'
        let out .= ' |'
      else
        let out .= ' ' . cell
              \ . repeat( ' ', widths[ i ] - strdisplaywidth( cell ) ) . ' |'
      endif
    endfor
    let out = substitute( out, '\s\+$', '', '' )
    if out !=# getline( lnum )
      call setline( lnum, out )
    endif
  endfor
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
