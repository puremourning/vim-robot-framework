"""Robot Framework listener which prints failures as `file:line: message`.

Robot's console output doesn't include source locations, so this listener
reports each failed test (and failed suite setup/teardown) at the innermost
failing step, in a format that's trivial to parse with 'errorformat':

    /path/to/suite.robot:12: [FAIL] Suite.Test Name: the failure message

Used by compiler/robot.vim via `--listener`.
"""

import sys


class VimQuickfix:
  ROBOT_LISTENER_API_VERSION = 3

  def __init__( self ):
    self._failure = None


  def start_test( self, data, result ):
    self._failure = None


  def start_suite( self, data, result ):
    self._failure = None


  def end_keyword( self, data, result ):
    # Keywords end innermost-first, so the first failure we see is the one
    # that actually failed (possibly inside a user keyword in another file).
    if self._failure is None and result.failed:
      source = getattr( data, 'source', None )
      lineno = getattr( data, 'lineno', None )
      if source and lineno:
        self._failure = ( source, lineno )


  def end_test( self, data, result ):
    if result.failed:
      source, lineno = self._failure or ( data.source, data.lineno )
      self._Report( source, lineno, result.full_name, result.message )
    self._failure = None


  def end_suite( self, data, result ):
    # Only report failures of the suite itself (setup/teardown), not those
    # which just propagated from its tests.
    for fixture in ( result.setup, result.teardown ):
      if fixture and fixture.failed:
        source, lineno = self._failure or ( data.source, 1 )
        self._Report( source, lineno, result.full_name, fixture.message )
    self._failure = None


  def _Report( self, source, lineno, name, message ):
    message = ' | '.join( str( message ).splitlines() )
    # Robot has usually written the test name without a newline.
    sys.__stdout__.write( f'\n{ source }:{ lineno }: [FAIL] { name }: '
                          f'{ message }\n' )
    sys.__stdout__.flush()
