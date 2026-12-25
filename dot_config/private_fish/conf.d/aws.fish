set -e aws_profile

if not set -q aws_completer_path
  set -g aws_completer_path (type -P aws_completer 2> /dev/null)
    or begin; status is-interactive; and echo "aws: unable to find aws_completer, completions unavailable" >&2; end
end
