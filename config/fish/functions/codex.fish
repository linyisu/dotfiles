function codex --wraps=codex --description 'Run Codex with xterm-compatible TERM'
    TERM=xterm-256color command codex $argv
end
