function rgd --wraps rg --description 'ripgrep rendered through delta'
	rg --json $argv | delta
end
