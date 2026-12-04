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


  def OnEvent_debugpyStarted( self, message ):
    """With "attachPython": true in the launch request, robotcode starts
    debugpy (debugpy.listen()) in the robot process and sends this custom
    event, rather than the DAP startDebugging reverse request. Its VS Code
    extension then attaches a second session to debug the Python code, e.g.
    keyword libraries. Do the same: start a child debugpy session attached to
    that port, as vimspector does for startDebugging. robotcode waits for this
    client to connect before running anything."""
    body = message.get( 'body' ) or {}
    port = body.get( 'port' )
    if not port:
      return False

    addresses = body.get( 'addresses' )
    if isinstance( addresses, list ):
      addresses = addresses[ 0 ] if addresses else None
    host = addresses or '127.0.0.1'

    parent = self.debug_session
    configuration = {
      'request': 'attach',
      'name': 'Python (debugpy)',
      'justMyCode': True,
    }
    # As DebugSession._DoStartDebuggingRequest, but there's no request to
    # respond to.
    session = parent.manager.NewSession( session_name = configuration[ 'name' ],
                                         parent_session = parent )
    session._launch_config = configuration
    session._StartWithConfiguration( {
      'configuration': configuration,
      # Robot raises and catches exceptions a lot; don't stop for those, or
      # ask about debugpy's exception filters.
      'breakpoints': {
        'exception': { 'raised': 'N', 'uncaught': '', 'userUnhandled': '' },
      },
    }, {
      'name': 'debugpy',
      'host': host,
      'port': port,
      'custom_handler': 'vimspector.custom.python.Debugpy',
    } )
    return True


# vimspector dispatches events to OnEvent_<name>, found with dir()
for _event in SYNCED_EVENTS:
  setattr( RobotCodeDebugAdapter, 'OnEvent_' + _event,
           RobotCodeDebugAdapter._Sync )
