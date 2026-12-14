# GitHub token for the test suite

`tests/run.sh` needs `GITHUB_TOKEN`. The bootstrap resolves every tool
through the GitHub API, and the anonymous rate limit (60 requests per hour)
runs out after a run or two, so `install` fails with `HTTP 403`.

Store the token encrypted with [age](https://age-encryption.org) in
`~/.config/mise/config.local.toml`, a global mise file. `~/.config/mise` is a
symlink to `.config/mise/` in this checkout, so the file sits there, but it is
gitignored and excluded from the test image (`.dockerignore`). mise decrypts
it in every directory, this checkout included.

## Quick path

```sh
# 1. Generate an age identity, once per machine (skip it if sops already
#    created ~/.config/sops/age/keys.txt)
mkdir -p ~/.config/sops/age
mise exec age@1.2.1 -- age-keygen -o ~/.config/sops/age/keys.txt

# 2. Store the token encrypted (paste it at the hidden prompt)
mise set --age-encrypt --prompt --file ~/.config/mise/config.local.toml GITHUB_TOKEN

# 3. From the repository root, run the tests; mise decrypts the token
mise exec -- sh tests/run.sh
```

The shared `.config/mise/config.toml` already enables
`experimental = true`, which age decryption needs, and points
`age.key_file` at `~/.config/sops/age/keys.txt`, the identity sops uses too.

Before step 2, create the token as described in
[Create the token](#create-the-token).

The tests pass when `tests/run.sh` exits with `0` and `install.log` in the
newest `logs/` directory has no `HTTP 403`.

## Requirements

| Need | Why | Install |
| --- | --- | --- |
| mise | Encrypts and decrypts the value | Already installed by the bootstrap |
| `age-keygen` | Generates the identity, once | `mise exec age@1.2.1 -- age-keygen` (no global install) |
| A GitHub account | Issues the token | <https://github.com/settings/personal-access-tokens> |

You do **not** need sops. mise has age built in (`mise set --age-encrypt`).
The `age` binary is only used to generate the key.

## Create the token

1. Open <https://github.com/settings/personal-access-tokens/new>
   (fine-grained token).
2. Set an expiration date, for example 90 days.
3. Under **Repository access**, choose **Public repositories**.
4. Leave every permission at **No access**. A token without permissions is
   enough to raise the rate limit to 5,000 requests per hour.
5. Click **Generate token**, then copy it and paste it at the prompt in
   step 2 of the quick path. Do not save it anywhere else.

## Why `--file ~/.config/mise/config.local.toml`

That file is global, so `GITHUB_TOKEN` is set in every directory, and
`.gitignore` keeps it out of this repository. Without `--file`, `mise set` writes to the nearest
`mise.toml`, which is the tracked bootstrap config at the repository root.
That would:

- publish the ciphertext in a public repository (hard rule 1 in
  [AGENTS.md](../AGENTS.md#hard-rules)), and
- break the container bootstrap, because the container has no age identity
  and mise fails on values it cannot decrypt (`age.strict` defaults to
  `true`).

Do not use `--global` either: on a bootstrapped machine,
`~/.config/mise/config.toml` is a symlink to `.config/mise/config.toml` in
this repository.

A `GITHUB_TOKEN` in this checkout's `mise.local.toml` still works and wins
inside the checkout, because project config takes precedence over global
config ([mise precedence](https://mise.jdx.dev/environments/#precedence)).

Every `gh` command now uses this token instead of your `gh auth login`
session, in every directory. A token with no permissions makes
`gh pr create` and `gh pr merge` fail with `Resource not accessible by
personal access token`. Give it the permissions you use `gh` for, or run
those commands as `env -u GITHUB_TOKEN gh ...`.

## How it works

| Step | What happens |
| --- | --- |
| `mise set --age-encrypt` | Writes `GITHUB_TOKEN = { age = "<base64>" }` under `[env]` in `~/.config/mise/config.local.toml`. It encrypts to `~/.config/sops/age/keys.txt` (`age.key_file`), plus `~/.ssh/id_ed25519` and `~/.ssh/id_rsa` when they exist. |
| `mise exec` / `mise run` / an activated shell | Decrypts the value with your identity and exports `GITHUB_TOKEN`. Task output shows it as `[redacted]`. |
| `tests/run.sh` | Passes it by name as a build secret (`docker buildx build --secret id=GITHUB_TOKEN,env=GITHUB_TOKEN`), so the value never shows up in commands, logs, or image layers. |

## Checklist

- [ ] `~/.config/sops/age/keys.txt` exists and is backed up somewhere safe; without
      it you cannot decrypt the token.
- [ ] `~/.config/mise/config.local.toml` contains
      `GITHUB_TOKEN = { age = "..." }`.
- [ ] From `~`, `mise exec -- sh -c 'test -n "$GITHUB_TOKEN" && echo ok'`
      prints `ok`.

## Rotate or remove the token

- **Rotate:** create a new token and run step 2 again; it overwrites the value.
- **Remove:** delete the `GITHUB_TOKEN` line from `~/.config/mise/config.local.toml` and revoke
  the token at <https://github.com/settings/personal-access-tokens>.

## References

- mise age secrets: <https://mise.jdx.dev/environments/secrets/age.html>
- GitHub fine-grained tokens: <https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens>
- GitHub API rate limits: <https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api>
