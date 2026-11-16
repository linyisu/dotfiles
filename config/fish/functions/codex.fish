function codex --wraps=codex --description 'Run Codex with xterm-compatible TERM'
    env TERM=xterm-256color /usr/bin/codex $argv
end
