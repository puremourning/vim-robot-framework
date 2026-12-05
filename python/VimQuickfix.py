"""Robot Framework listener which prints failures as `file:line: message`.

Robot's console output doesn't include source locations, so this listener
reports each failed test (and failed suite setup/teardown) in a format that's
trivial to parse with 'errorformat'. The first line is the step in the test
(or the setup/teardown) which failed; the following lines are the keywords it
called which failed, outermost first, down to the one which actually failed:

    /path/to/suite.robot:12: [FAIL] Suite.Test Name: the failure message
    /path/to/suite.robot:40: [TRACE] My Keyword    arg
    /path/to/suite.robot:42: [TRACE] Should Be Equal    ${x}    ${y}

Used by compiler/robot.vim via `--listener`.
"""

import sys

from robot import running


class VimQuickfix:
  ROBOT_LISTENER_API_VERSION = 3

  def __init__( self ):
    # Suite setup/teardown failures, by suite: tests run between the setup
    # and end_suite, which reset the chain.
    self._suite_chains = {}
    self._Reset()


  def _Reset( self ):
    # Failed body items (keywords and control structures), innermost first
    self._chain = []
    # Set once a step directly in a test (or a setup/teardown) has failed: that
    # failure is the one to report, even if e.g. the teardown fails later.
    self._frozen = False


  def start_test( self, data, result ):
    self._Reset()


  def start_suite( self, data, result ):
    self._Reset()


  # Called for keywords and, as we don't implement end_for etc., for control
  # structures too.
  def end_body_item( self, data, result ):
    if self._frozen:
      return

    if not result.failed:
      # Any failure inside this item was handled (TRY/EXCEPT, Run Keyword And
      # Expect Error, ...), so forget it.
      self._chain = []
      return

    source = getattr( data, 'source', None )
    lineno = getattr( data, 'lineno', None )
    if source and lineno:
      location = ( str( source ), lineno )
      # e.g. a FOR and its failed iteration share a line
      if not self._chain or self._chain[ -1 ][ 0 ] != location:
        self._chain.append( ( location, _Describe( data ) ) )

    parent = getattr( data, 'parent', None )
    if isinstance( parent, running.TestSuite ):
      self._suite_chains.setdefault( id( parent ), self._chain )
      self._Reset()
    elif isinstance( parent, running.TestCase ):
      self._frozen = True


  def end_test( self, data, result ):
    if result.failed:
      self._ReportChain( ( str( data.source ), data.lineno ),
                         result.full_name,
                         result.message )
    self._Reset()


  def end_suite( self, data, result ):
    # Only report failures of the suite itself (setup/teardown), not those
    # which just propagated from its tests.
    chain = self._suite_chains.pop( id( data ), [] )
    for fixture in ( result.setup, result.teardown ):
      if fixture and fixture.failed:
        self._chain = chain
        self._ReportChain( ( str( data.source ), 1 ),
                           result.full_name,
                           fixture.message )
    self._Reset()


  def _ReportChain( self, fallback, name, message ):
    chain = list( reversed( self._chain ) )
    location = chain[ 0 ][ 0 ] if chain else fallback
    message = ' | '.join( line for line in str( message ).splitlines()
                          if line.strip() )
    # Robot has usually written the test name without a newline.
    lines = [ '', f'{ location[ 0 ] }:{ location[ 1 ] }: [FAIL] { name }: '
                  f'{ message }' ]
    for ( source, lineno ), description in chain[ 1: ]:
      lines.append( f'{ source }:{ lineno }: [TRACE] { description }' )
    sys.__stdout__.write( '\n'.join( lines ) + '\n' )
    sys.__stdout__.flush()


def _Describe( data ):
  if isinstance( data, running.Keyword ):
    return '    '.join( [ data.name, *map( str, data.args ) ] )
  return str( data ).strip() or data.type
