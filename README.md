# 📂 **mkmv** – Quick file creation & moving with Telescope  

_Note: This README was AI generated and I didn't read it (but I did read it enough to know it is wrong about some things. I am just posting this so I can use it on other computers)._

A tiny, dependency‑light Neovim plugin that lets you **create** a new file inside any folder you pick with Telescope, and **move** the current buffer to a chosen folder (optionally renaming it on the fly).  

It works out‑of‑the‑box with the built‑in `fd` finder, and falls back to `find` when `fd` isn’t available.

---

## ✨ Features  

| Feature | What it does |
|---------|--------------|
| **Create file** | 1️⃣ Open Telescope → pick a directory  <br>2️⃣ Prompt for a file name  <br>3️⃣ (optionally) write an empty file  <br>4️⃣ Open the new file in the current buffer |
| **Move file** | 1️⃣ Open Telescope → pick a target directory  <br>2️⃣ (optional) rename the file while moving  <br>3️⃣ Buffer is switched to the moved file |
| **Smart picker** | Uses `fd` if it’s on `$PATH`; otherwise falls back to `find` |
| **Fully configurable** | Rename behaviour, empty‑file creation, key‑maps, and more |
| **Zero‑runtime‑cost defaults** | All logic lives in Lua; no external binaries besides `fd`/`find` |

---

## 📦 Installation  

### Using **lazy.nvim**

```lua
{
  "MasterTemple/mkmv",
  dependencies = { "nvim-telescope/telescope.nvim" },
  config = function()
    require("mkmv").setup()   -- ← uses defaults (see below)
  end,
}
```

### Using **packer.nvim**

```lua
use {
  "MasterTemple/mkmv",
  requires = { "nvim-telescope/telescope.nvim" },
  config = function()
    require("mkmv").setup()
  end,
}
```

> **NOTE** – The plugin only needs `fd` (recommended) or `find`.  
> `fd` can be installed with your package manager, e.g. `brew install fd`, `apt install fd-find`, `pacman -S fd`.

---

## 🚀 Quick start  

```vim
" Create a new file in a folder
:CreateInFolder

" Move the current buffer to another folder (no rename)
:MoveToFolder
```

Or use the default key‑maps (see *Configuration* below).

---

## 📜 Commands  

| Command | Lua function | Description |
|---------|--------------|-------------|
| `CreateInFolder` | `M.create_file` | Opens Telescope to pick a folder, prompts for a file name, creates the file (empty if `write_empty_file_on_create`), and loads it. |
| `MoveToFolder`   | `M.move_file`   | Opens Telescope to pick a folder, moves the current buffer there, optionally renames it (controlled by `rename_on_move`). |

Both commands are registered with `vim.api.nvim_create_user_command` in the plugin’s `init.lua`.

---

## ⚙️ Configuration  

```lua
local mkmv = require("mkmv")

mkmv.setup({
  -- Behaviour toggles
  rename_on_move            = false,  -- allow renaming when moving
  rename_include_extension = false,  -- keep the original extension when auto‑renaming
  write_empty_file_on_create = false, -- create an empty file on `CreateInFolder`

  -- Telescope picker options
  picker = {
    -- You can override the underlying command (default is `fd --type d` or `find . -type d`)
    find_command = nil,   -- nil → auto‑detect (`fd` or `find`)
  },

  -- Default key‑maps (only set if you want them)
  mappings = {
    create_file = "<leader>fc",
    move_file   = "<leader>fm",
  },
})
```

### What each option does  

| Option | Type | Effect |
|--------|------|--------|
| `rename_on_move` | `boolean` | If `true`, `:MoveToFolder` will ask for a new name after the folder is chosen. |
| `rename_include_extension` | `boolean` | When `rename_on_move` is true and you type a name **without** an extension, the original file’s extension will be appended automatically. |
| `write_empty_file_on_create` | `boolean` | When `true`, the plugin creates an empty file on disk before opening it (useful for languages that need a file to exist). |
| `picker.find_command` | `string|nil` | Override the command used to list directories. Set to `"fd -t d"` or `"find . -type d"` manually if you need a custom search. |
| `mappings` | table | Normal‑mode mappings that call the user commands. Set a key to `false` or `nil` to disable that mapping. |

#### Example: Enable renaming on move and keep extensions

```lua
mkmv.setup({
  rename_on_move = true,
  rename_include_extension = true,
  mappings = {
    create_file = "<leader>fc",
    move_file   = "<leader>fm",
  },
})
```

Now `:MoveToFolder` (or `<leader>fm`) will ask you for a new name and automatically append the original extension if you omit it.

---

## 🛠️ How it works (for the curious)

1. **Folder picker** – Calls Telescope with a custom finder that runs either  
   * `fd --type d --hidden --exclude .git` (if `fd` exists) or  
   * `find . -type d -not -path '*/\.git/*'` (fallback).  

2. **Create flow**  
   * After the user selects a directory, `vim.ui.input` asks for the file name.  
   * The plugin concatenates `dir .. "/" .. name`.  
   * If `write_empty_file_on_create` is true, it touches the file (`io.open(..., "w")`).  
   * Finally `vim.cmd("edit " .. fname)` loads it in the current buffer.

3. **Move flow**  
   * The current buffer’s absolute path is stored.  
   * Telescope picks the destination folder.  
   * If `rename_on_move` is true, a second prompt asks for the new name.  
   * The plugin builds the target path (`dest_dir .. "/" .. new_name`).  
   * `vim.loop.fs_rename` (libuv) moves the file on disk, then `vim.cmd("edit " .. new_path)` reloads it.  

All operations are non‑blocking and use Neovim’s built‑in async APIs where possible.

---

## 📸 Screenshots  

*(Replace with your own screenshots if you publish the plugin)*  

| Create file | Move file |
|-------------|-----------|
| ![CreateInFolder](https://raw.githubusercontent.com/yourname/nvim-folder-ops/main/assets/create.gif) | ![MoveToFolder](https://raw.githubusercontent.com/yourname/nvim-folder-ops/main/assets/move.gif) |

---

## 🐛 Troubleshooting & FAQ  

**Q: I get “command not found: fd”.**  
A: The plugin automatically falls back to `find`. If you prefer `fd` (much faster) install it, e.g. `brew install fd` or `sudo apt install fd-find`.

**Q: The file isn’t created when `write_empty_file_on_create` is false.**  
A: The plugin only opens a new buffer; the file will be written when you save (`:w`). Set the option to `true` if you need the file on disk immediately.

**Q: My rename prompt shows the full path instead of just the file name.**  
A: The plugin only asks for the *basename*. If you see a full path, you probably have a custom Telescope picker that returns the full filename – use the default picker or set `picker.find_command` to a directory‑only search.

**Q: The buffer doesn’t switch after moving the file.**  
A: Ensure you have write permission in the destination folder. The plugin uses `vim.loop.fs_rename`; any error is echoed via `vim.notify`.

---

## 🤝 Contributing  

1. Fork the repo.  
2. Create a feature branch (`git checkout -b feat/awesome‑thing`).  
3. Write tests (if you add new logic) – the project uses **busted**.  
4. Submit a PR with a clear description.  

All contributions are welcome!  

---

## 📄 License  

`mkmv` is released under the **MIT License** – see the `LICENSE` file for details.

---

## 🙏 Acknowledgements  

* **Telescope** – the amazing fuzzy finder that makes the UI painless.  
* **fd** – for fast directory enumeration.  
* The Neovim community for continuous inspiration.
