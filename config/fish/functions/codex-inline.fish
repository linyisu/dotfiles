function codex-inline --wraps=codex --description 'Run Codex without alternate screen'
    env TERM=xterm-256color /usr/bin/codex --no-alt-screen $argv
end
