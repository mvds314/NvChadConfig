# Copilot GitHub Enterprise Authentication Design

## Goal

Configure `copilot.lua` to authenticate against a GitHub Enterprise host
without committing tenant-specific details into shared plugin configuration.

## Design

Keep the existing `auth_provider_url = vim.env.COPILOT_AUTH_PROVIDER_URL`
setting in `lua/plugins/ai.lua`. Set `COPILOT_AUTH_PROVIDER_URL` to the
organization's GitHub Enterprise URL in the user's untracked
`~/.bashrc.local`, which is already sourced by `~/.bashrc`. Update
`.github/copilot-instructions.md` to document the export template, shell
reload, and `:Copilot auth` login steps without a tenant-specific value.

## Validation

Confirm the local shell configuration has the intended export and Neovim
receives the variable. Check that the plugin spec continues to read the
environment variable and the repository instructions document the setup
without embedding any tenant host.
