# nvim-habit

> [!IMPORTANT]
> This plugin is under active development. Breaking changes may occur.

A Neovim plugin that logs your keystrokes and commands to reveal your habits and typos.


## Features

- **Key ranking**: see which keys you press most
- **Command ranking**: see which commands you use most
- **Typo analysis**: see which commands you mistype and how you fix them
- **Session stats**: see how long you keep Neovim open

## Requirements
- Neovim 0.10 or later (Vim is not supported)
- Linux or macOS (only tested on Linux)
- Nix (recommended)
- nixvim (optional, a module is provided)
- image.nvim (optional, for image graphs)

> [!NOTE]
> With Nix, Python and its dependencies are bundled, so you don't need to install them.
> This repository does not officially support plugin managers such as lazy.nvim.
> If you want to use one, install the Python dependencies listed in [requirements.txt](./Python/requirements.txt) yourself.

## Installation

Add this repository to your flake inputs:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nvim-habit = {
      url = "github:taitan291/nvim-habit";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  # outputs = ...
}
```

Then choose **one** of the following methods.
The examples use `inputs`, so pass it to your modules with `specialArgs` (NixOS) or `extraSpecialArgs` (Home Manager).

### Home Manager

```nix
{pkgs, inputs, ...}: {
  programs.neovim = {
    enable = true;
    plugins = [
      inputs.nvim-habit.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
```

### Overlay

```nix
{inputs, ...}: {
  nixpkgs.overlays = [
    inputs.nvim-habit.overlays.default
  ];
}
```

```nix
{pkgs, ...}: {
  programs.neovim = {
    enable = true;
    plugins = [pkgs.nvim-habit];
  };
}
```

### nixvim

```nix
{inputs, ...}: {
  programs.nixvim = {
    imports = [inputs.nvim-habit.nixvimModules.default];
    plugins.nvimhabit = {
      enable = true;
      image.enable = true;
      settings = {
        lang = "en";
        graph = "auto";
      };
    };
  };
}
```

## Usage

Run `:Habit` to open the menu.

| Key | Action |
| --- | --- |
| `j` / `k` | Move |
| `<CR>` | Run the selected analysis |
| `<Tab>` | Enter the table |
| `/` | Search in the table |
| `<Esc>` | Leave the table |
| `+` / `-` | Change the bar width |
| `<BS>` | Back to the menu |
| `q` | Close |

## Configuration

The plugin works without any configuration. To change the options, call `setup`:

```lua
require("nvimhabit").setup({
  lang = "ja",
})
```

| Option | Default | Description |
| --- | --- | --- |
| `lang` | `"en"` | Display language (`"ja"` or `"en"`) |
| `graph` | `"auto"` | Graph style (`"auto"` or `"text"`) |
| `log.flush_every` | `50` | Number of records to buffer before writing to the log file |
| `table.max_rows` | `10` | Max rows shown at once (`0` for no limit) |
| `during_time.bin_seconds` | `0` | Width of each bar in seconds (`0` for auto) |
| `during_time.bin_steps` | `{ 5, 10, 20, 30, 60, 120, 300, 600 }` | Bar widths you can switch between with `+` / `-` |
| `during_time.max_bins` | `8` | Max number of bars (the last bar collects the rest) |
| `commands.exec_keys` | `{ "<CR>", "<C-M>", "<C-J>", "<NL>" }` | Keys that run a command |
| `commands.abort_keys` | `{ "<Esc>", "<C-[>", "<C-C>" }` | Keys that cancel a command |

## Privacy

> [!WARNING]
> Every key you press in Neovim is recorded, including text typed in insert mode.
> Passwords or other sensitive text may be saved in plain text.

The following data is saved to `~/.local/share/nvim/nvimhabit/logs.jsonl`:

- Each key you press, with the mode and time
- Each `:` command you type, with its result (succeeded, failed, or canceled)
- The time you open and close Neovim

All data stays on your computer. This plugin never sends it anywhere.
To delete your data, close Neovim and remove the file.

## Use of Generative AI

Generative AI (Claude) was used in the following stages:

| Stage | AI Contribution | My Contribution |
| --- | --- | --- |
| Planning | Refining the plan | Brainstorming, requirements definition, technology selection, etc. |
| Lua Implementation | Code review, UI implementation | Calling Neovim APIs, implementing Python integration |
| Python Implementation | Code review | Implementing core logic |
| Nix Support | Code review | Environment setup, packaging, implementing nixvim support |
| README Creation | English proofreading | Writing the original draft |

## Development

Started in December 2026.

### Setup

Run `nix develop` to enter the development shell, or `direnv allow` if you use direnv.

### Tech Stack

| Language | Used for | Libraries / Tools |
| --- | --- | --- |
| Python | Log analysis and graphs | orjson, matplotlib |
| Lua | Recording keys and showing the UI | Neovim API, image.nvim (optional) |
| Nix | Packaging and the development environment | flake-parts, treefmt, git-hooks.nix |


## License

This project is licensed under the [MIT License](./LICENSE).
