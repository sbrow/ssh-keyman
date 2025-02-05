#!/usr/bin/env nu

use std assert

# Manage your ssh keyring across multiple machines.
export def sshk [] {
  help sshk
}

# List the keys available on a given machine.
# 
# Defaults to localhost.
export def "sshk keys" [
  host?: string@hosts # The machine to connect to.
]: nothing -> table {
  if ($host | is-empty) {
    ssh-add -L
  } else {
    ssh -o BatchMode=yes $host 'cat ~/.ssh/authorized_keys'
  } | from ssh-keys
}

# Convert the results of `ssh-add -L` into a table
export def "from ssh-keys" []: string -> table {
  lines
  | where $it !~ '^\s*(#.*)?$'
  | split column ' '
  | rename alg key identity
  | select -o identity alg key
}

# Tab completion for hosts
def hosts [] {
  sshk hosts | get host
}

# List remote hosts that are known about.
export def "sshk hosts" [] {
  open ~/.ssh/known_hosts
  | lines
  | split column ' '
  | rename host alg key
  | sort-by host
  | group-by-key
  | group-by --to-table host 
}

# Group hosts by key
def group-by-key [
]: table<host: string, alg: string, key: string> -> table {
  insert key_hash { |it| $it.key | hash sha256 }
  | group-by key_hash
  | items {|hash, row|
    {
      host: ($row.host | split row ',' | flatten | sort | str join ',')
      alg: $row.alg.0
      key: $row.key.0
    }
  }
}

# View the difference between two keyrings.
export def "sshk diff" [
  right: string@hosts # The machine to check against, typically a remote.
  left?: string@hosts # The "source of truth" machine, defaults to localhost.
] {
  let left_keys = sshk keys $left;
  let left_string = $left | default 'local';

  let right_keys = sshk keys $right;

  (
    $left_keys
    | append $right_keys
    | uniq-by key
    | insert location { |it|
      match [($it.key in $left_keys.key), ($it.key in $right_keys.key)] {
        [true, true] => $'(ansi green)both(ansi reset)',
        [true, false] => $'(ansi red)($left_string)(ansi reset)',
        [false, true] => $'(ansi yellow)($right)(ansi reset)',
        [false, false] => (assert (false == true) "unreachable"),
      }
    }
    | sort-by location
    | move location --after identity
  )
}

# List the remotes where the given key is installed.
export def "sshk installed" [
  identity: string@identities # The id of the key to check
] {
  let key = (sshk keys | where identity == $identity | first)

  sshk hosts | fetch keys | where { |it|
    $key.key in $it.keys.key
  } #| get host
}

# Tab completion for identities
def identities [] {
  {
    options: {}
    completions: (sshk keys | select identity key | rename value description)
  }
}

# Show the keys from multiple hosts
def "fetch keys" []: table -> table<host: string, keys: table> {
  par-each {
    let host = ($in.host | split row ',' | first);
    print -e $"Connecting to ($host)...";
    (
      sshk keys $host
      | {
        host: $host
        keys: $in
      }
    )
  }
}

# Show the remotes where the key is not present
export def "sshk missing" [
  identity: string@identities # The name of the key to check
] {
  let key = (sshk keys | where identity == $identity | first)

  sshk hosts | fetch keys | where { |it|
    not ($key.key in $it.keys.key)
  } | get host
}

# Use ssh-copy-id to install your public key(s) to a remote server.
export def "sshk install" [
  --identity (-i): string # The indentity to install. Will be prompted if not passed.
  remote: string@hosts # The machine to 
]: nothing -> any {
  let remotes = $in;

  # Use the -i flag or query the user for identities to install
  let identities = (
    sshk keys
    | if ($identity | is-empty) {
      input list -m 'Which keys would you like to install?'
    } else {
      where identity == $identity
    }
    | to ssh-keys
  );

  let identities_file = mktemp -t identity.XXX;

  $identities | save -f $identities_file;
  ln -s $identities_file $'($identities_file).pub'

  if (
    ['Continue' 'Cancel']
    | input list $"The following keys will be installed.\n($identities)"
    | $in == 'Continue'
  ) {
    ssh-copy-id -i $identities_file $remote
  }
}

def "to ssh-keys" [
]: table<identity: string, alg: string, key: string> -> string {
  move identity --after key | to csv -ns ' '
}

# Remove a public key from a remote server
export def "sshk revoke" [
  --identity (-i): string # The indentity to install. Will be prompted if not passed.
  remote: string@hosts # The machine to remove the key from
] {
  print -e $'(ansi red)TODO: Finish me :)(ansi reset)'
}
