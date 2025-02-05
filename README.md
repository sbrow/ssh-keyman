# sshk

> Manage your all your public ssh keys across your machines.

- Show your local keyring:

`sshk keys`

- Show all hosts you've connected to:

`sshk hosts`

- Copy keys to a remote keyring:

`sshk install {{remote}}`

- Remove keys from a remote keyring:

`sshk revoke {{remote}}`

- View the diff between local and remote keyrings:

`sshk diff {{remote}}`

- Find hosts where a given key is installed:

`sshk installed {{key_name}}`

- Find hosts where a given key is *not* installed:

`sshk missing {{key_name}}`
