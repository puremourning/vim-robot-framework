" Vim syntax file
" Language: Robot Framework (.robot, .resource)
"
" Deliberately structural: sections, names, settings, variables, comments,
" documentation and inline Python. Semantic highlighting from a language
" server (e.g. robotcode) layers keyword calls, arguments etc. on top.
"
" Options:
"   g:robot_syntax_python   highlight ${{ ... }} as Python (default 1)

if exists( 'b:current_syntax' )
  finish
endif

let s:cpo_save = &cpo
set cpo&vim

syn case match
syn sync fromstart

" Cells are separated by two or more spaces, or a tab.
let s:sep = '\%(\s\{2,}\|\t\)'
let s:cell_start = '\%(^\|' . s:sep . '\)\zs'
let s:cell_end = '\ze\%(' . s:sep . '\|\s*$\)'

" Inline Python for ${{ ... }}
if get( g:, 'robot_syntax_python', 1 )
  syn include @robotPython syntax/python.vim
  unlet! b:current_syntax
endif

" Things that can appear in any cell {{{

syn match robotEscape /\\./ contained
syn match robotContinuation /^\s*\zs\.\.\.\ze\%(\s\|$\)/ contained
execute 'syn match robotComment /' . s:cell_start . '#.*$/ contained contains=@Spell'

syn region robotVariable matchgroup=robotVariableDelim
      \ start=/[$@&%]{/ end=/}/ oneline contained
      \ contains=robotVariable,robotEscape nextgroup=robotVariableItem
syn region robotVariableItem matchgroup=robotVariableDelim
      \ start=/\[/ end=/\]/ oneline contained
      \ contains=robotVariable,robotEscape nextgroup=robotVariableItem

" Defined after robotVariable so that it wins for ${{
syn region robotExpression matchgroup=robotExpressionDelim
      \ start=/\${{/ end=/}}/ keepend oneline contained contains=@robotPython

execute 'syn match robotControl /' . s:cell_start
      \ . '\%(FOR\|IN\%( RANGE\| ENUMERATE\| ZIP\)\=\|END\|IF\|ELSE IF\|ELSE'
      \ . '\|WHILE\|TRY\|EXCEPT\|FINALLY\|BREAK\|CONTINUE\|RETURN\|VAR'
      \ . '\|GROUP\|AS\)' . s:cell_end . '/ contained'

execute 'syn match robotNamedArg /' . s:sep . '\zs[[:alnum:]_]\+\ze=/ contained'

syn match robotSetting
      \ /\c^\s\+\zs\[\%(Tags\|Setup\|Teardown\|Template\|Timeout\|Arguments\|Return\)\]/
      \ contained

" Documentation: the value (including ... continuation lines) is a comment.
" The value starts with the separator (not skipwhite), so the separator can be
" matched, e.g. by robotSeparatorEnd.
syn match robotDocSetting /\c^\s\+\zs\[Documentation\]/ contained
      \ nextgroup=robotDocumentation
syn match robotDocSetting /\c^Documentation\ze\%(\s\{2,}\|\t\|$\)/ contained
      \ nextgroup=robotDocumentation
syn region robotDocumentation start=/\s\+\ze\S/ end=/$\n\%(\s*\.\.\.\%(\s\|$\)\)\@!/
      \ contained contains=robotContinuation,robotVariable,robotEscape,@Spell

syn cluster robotCell contains=robotEscape,robotContinuation,robotComment,
      \robotVariable,robotExpression,robotControl,robotNamedArg,robotSetting,
      \robotDocSetting

" }}}
" Sections {{{

syn match robotHeader /^\*.*$/

execute 'syn match robotSettingName /\c^\%(Library\|Resource\|Variables\|Name'
      \ . '\|Metadata\|Suite Setup\|Suite Teardown'
      \ . '\|\%(Test\|Task\) \%(Setup\|Teardown\|Template\|Timeout\|Tags\)'
      \ . '\|Keyword Tags\|Default Tags\|Force Tags\)' . s:cell_end . '/ contained'

syn match robotTestName /^[^ \t#*.].\{-}\ze\%(\s\{2,}\|\t\|\s*$\)/ contained
      \ contains=robotVariable
syn match robotKeywordName /^[^ \t#*.].\{-}\ze\%(\s\{2,}\|\t\|\s*$\)/ contained
      \ contains=robotVariable

" Content before the first header is ignored by Robot Framework.
syn region robotPreamble start=/\%^/ end=/^\ze\*/ contains=@Spell

syn region robotSettingsSection matchgroup=robotHeader
      \ start=/\c^\*\+\s*settings\=\>.*$/ end=/^\ze\*/
      \ contains=robotSettingName,@robotCell
syn region robotVariablesSection matchgroup=robotHeader
      \ start=/\c^\*\+\s*variables\=\>.*$/ end=/^\ze\*/
      \ contains=@robotCell
syn region robotTestsSection matchgroup=robotHeader
      \ start=/\c^\*\+\s*\%(test\s*cases\=\|tasks\=\)\>.*$/ end=/^\ze\*/
      \ contains=robotTestName,@robotCell
syn region robotKeywordsSection matchgroup=robotHeader
      \ start=/\c^\*\+\s*keywords\=\>.*$/ end=/^\ze\*/
      \ contains=robotKeywordName,@robotCell
syn region robotCommentsSection matchgroup=robotHeader
      \ start=/\c^\*\+\s*comments\=\>.*$/ end=/^\ze\*/
      \ contains=@Spell

" Optionally mark the end of each separator (2+ spaces between cells) by
" concealing its penultimate space as a marker, so it sits just before the next
" cell with a space between them (for a 2 space separator, it abuts the
" previous cell instead).
" Only one space is concealed, so columns don't move. Not the indent, nor before
" a '|' (the pipe separated format), which marks the cell already.
let s:separator_marker = get( g:, 'robot_separator_marker', '' )
if !empty( s:separator_marker ) && has( 'conceal' )
  execute 'syn match robotSeparatorEnd'
        \ '/\%(^\s*\)\@<! \ze [^ \t|]/'
        \ 'conceal cchar=' . s:separator_marker
        \ 'containedin=ALLBUT,robotComment,robotCommentsSection,robotPreamble'
        \ 'display'
endif
unlet s:separator_marker

" }}}
" Highlighting {{{

hi def link robotHeader           Title
hi def link robotPreamble         Comment
hi def link robotCommentsSection  Comment
hi def link robotComment          Comment
hi def link robotDocumentation    Comment
hi def link robotDocSetting       robotSetting
hi def link robotSetting          Special
hi def link robotSettingName      Keyword
hi def link robotTestName         PreProc
hi def link robotKeywordName      Function
hi def link robotControl          Statement
hi def link robotVariable         Identifier
hi def link robotVariableItem     robotVariable
hi def link robotVariableDelim    Delimiter
hi def link robotExpressionDelim  Delimiter
hi def link robotNamedArg         Identifier
hi def link robotContinuation     Delimiter
hi def link robotEscape           SpecialChar

" }}}

let b:current_syntax = 'robot'

let &cpo = s:cpo_save
unlet s:cpo_save s:sep s:cell_start s:cell_end

" vim: foldmethod=marker
