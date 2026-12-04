"""vimspector custom_handler for robotcode's debug adapter.

robotcode marks its custom robot* events (suite/test started/ended, log
messages, ...) as "synced": the process under test then blocks for up to 15
seconds per event until the client sends robotcode's custom `robot/sync`
request. Only robotcode's VS Code extension knows to do that, so in vimspector
every test costs ~30s. Acknowledge them.

Use with "custom_handler": "vim_robotframework.vimspector.RobotCodeDebugAdapter"
in the adapter config (the plugin's ad-hoc configurations do this already).
"""

SYNCED_EVENTS = (
  'robotEnqueued',
  'robotStarted',
  'robotEnded',
  'robotSetFailed',
  'robotLog',
  'robotMessage',
)


class RobotCodeDebugAdapter( object ):
  def __init__( self, debug_session ):
    self.debug_session = debug_session


  def _Sync( self, message ):
    if ( message.get( 'body' ) or {} ).get( 'synced' ):
      self.debug_session._connection.DoRequest( None, {
        'command': 'robot/sync',
        'arguments': {},
      } )
    # Not handled as far as vimspector is concerned (it ignores these anyway)
    return False


# vimspector dispatches events to OnEvent_<name>, found with dir()
for _event in SYNCED_EVENTS:
  setattr( RobotCodeDebugAdapter, 'OnEvent_' + _event,
           RobotCodeDebugAdapter._Sync )
