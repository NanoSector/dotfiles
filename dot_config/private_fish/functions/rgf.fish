function rgf --description 'Live ripgrep with fzf and bat preview; Enter opens the match in $EDITOR'
	fzf --ansi --disabled --query "$argv" \
		--bind "start,change:reload:rg --column --line-number --no-heading --color=always -- {q} || true" \
		--delimiter : \
		--preview 'bat --color=always --highlight-line {2} -- {1}' \
		--preview-window 'up,60%,border-bottom,+{2}+3/3' \
		--bind 'ctrl-/:change-preview-window(hidden|)' \
		--bind 'enter:become($EDITOR {1}:{2}:{3})'
end
