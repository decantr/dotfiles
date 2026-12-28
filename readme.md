# dotfiles

Config for various Linux and macOS machines, laid out relative to `~` and deployed with
[mise](https://mise.jdx.dev/dotfiles.html). Usage notes are at the top of each file.

| path                | what                                               |
| ------------------- | -------------------------------------------------- |
| `mise.toml`         | what gets deployed, shared by every machine        |
| `mise.omarchy.toml` | extras for Omarchy machines, deploying `omarchy/`  |
| `scripts/`          | standalone scripts                                 |
| `scripts/get.sh`    | install single files without cloning               |

## single file install

```sh
curl -fsSL "https://raw.githubusercontent.com/decantr/dotfiles/refs/heads/master/scripts/get.sh" | sh
```
