# Completions for aws-keyring: subcommands, and profile names from ~/.aws/config.sso
function __aws_keyring_profiles
    sed -n 's/^\[profile \(.*\)\]$/\1/p; s/^\[\(default\)\]$/\1/p' ~/.aws/config.sso 2>/dev/null
end

complete -c aws-keyring -f
complete -c aws-keyring -n __fish_use_subcommand -a shell -d 'Start a shell with its own keyring'
complete -c aws-keyring -n __fish_use_subcommand -a login -d 'Sign in in this shell'
complete -c aws-keyring -n __fish_use_subcommand -a creds -d 'Print credentials for credential_process'
complete -c aws-keyring -n __fish_use_subcommand -a logout -d 'Remove the token from this shell'
complete -c aws-keyring -n '__fish_seen_subcommand_from login logout creds; and test (count (commandline -opc)) -eq 2' \
    -a '(__aws_keyring_profiles)'
