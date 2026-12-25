function aws -a cmd -d 'Universal CLI for AWS'

  if ! set -q AWS_REGION
      echo "AWS_REGION not set; setting to eu-west-1" >&2
      set -gx AWS_REGION eu-west-1
  end

  switch "$cmd"

    case sts-decode
      aws sts decode-authorization-message --encoded-message "$argv[2]" | jq -r '.DecodedMessage' | jq

    case is-logged-in
      if set -q AWS_PROFILE
          command aws sts get-caller-identity
          return $status
      end

      return 1

    case export
      if test -z "$AWS_PROFILE"
        echo "AWS_PROFILE is not set; run: set -gx AWS_PROFILE <profile>" >&2
        return 1
      end

      # Clear an earlier export first: the CLI prefers these variables over the profile.
      set -e -g AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_CREDENTIAL_EXPIRATION
      set -l aws_credentials (command aws configure export-credentials --format process); or return

      set -gx AWS_ACCESS_KEY_ID (echo $aws_credentials | jq -r ".AccessKeyId")
      set -gx AWS_SECRET_ACCESS_KEY (echo $aws_credentials | jq -r ".SecretAccessKey")
      set -gx AWS_SESSION_TOKEN (echo $aws_credentials | jq -r ".SessionToken")
      set -gx AWS_CREDENTIAL_EXPIRATION (echo $aws_credentials | jq -r ".Expiration")

      echo "Warning: these credentials are now in environment variables. Every program started from this shell" \
        "gets them, and your other processes can read them through /proc. Use a profile where the tool supports one." >&2

    case '*'
      command aws $argv
  end
end
