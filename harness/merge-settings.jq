# Merges the harness settings into a machine's ~/.claude/settings.json.
# Run: jq -n --slurpfile cur <settings.json> --slurpfile tpl <harness settings.json>
#        --slurpfile hooks <hooks.json> --arg dir <~/.claude, forward slashes> --arg os mac|windows -f merge-settings.jq
# Rules: objects merge key by key, the harness value wins; arrays keep the machine's
# items and add the missing harness items; a hook is added only when no hook with the
# same command exists. Keys the harness does not name (autoMode, CLAUDE_CODE_PLUGIN_DIRS,
# the Herdr SessionStart hook, Windows-only hooks) stay as they are.
def fill: walk(if type == "string" then gsub("__CLAUDE_DIR__"; $dir) else . end);
def merge(a; b):
  if (a | type) == "object" and (b | type) == "object" then
    reduce (b | keys_unsorted[]) as $k (a; .[$k] = merge(a[$k]; b[$k]))
  elif (a | type) == "array" and (b | type) == "array" then
    a + [b[] as $x | select(a | index([$x]) | not) | $x]
  else b end;

($cur[0] // {}) as $c
| ($tpl[0] | fill) as $t
| reduce ($hooks[0][] | select(.os == "all" or .os == $os) | fill) as $h
    (merge($c; $t);
     if ([.hooks[$h.event][]?.hooks[]?.command] | index($h.command)) then .
     else .hooks[$h.event] += [{matcher: $h.matcher,
            hooks: [{type: "command", command: $h.command, timeout: $h.timeout}]}]
     end)
