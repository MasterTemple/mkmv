local M = {}

local config = require("mkmv.config")
local fs = require("mkmv.fs")

local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

------------------------------------------------------------
-- Recursive directory finder
------------------------------------------------------------
local function find_dirs()
	local cmd
	if vim.fn.executable("fd") == 1 then
		cmd = {
			"fd",
			"--type",
			"d",
			-- "--hidden",
			"--exclude",
			".git",
		}
	else
		-- I do not recommend using 'find'
		cmd = { "find", ".", "-type", "d" }
	end

	return finders.new_oneshot_job(cmd, {
		entry_maker = function(line)
			-- This makes
			line = line:gsub("^%./", ""):gsub("/+$", "")
			return {
				value = line,
				display = line,
				ordinal = line,
			}
		end,
	})
end

local function pick_folder(cb)
	pickers
		.new({}, {
			prompt_title = "Select folder",
			finder = find_dirs(),
			sorter = conf.generic_sorter({}),
			attach_mappings = function(_, map)
				map("i", "<CR>", function(bufnr)
					local entry = action_state.get_selected_entry()
					actions.close(bufnr)
					cb(vim.fn.fnamemodify(entry.value, ":p"))
				end)
				return true
			end,
		})
		:find()
end

------------------------------------------------------------
-- Helpers
------------------------------------------------------------
local function prompt(text, default)
	return vim.fn.input({ prompt = text, default = default or "" })
end

local function split_filename(path)
	local name = vim.fn.fnamemodify(path, ":t")
	return vim.fn.fnamemodify(name, ":r"), vim.fn.fnamemodify(name, ":e")
end

------------------------------------------------------------
-- Create file
------------------------------------------------------------
function M.create_file(opts)
	opts = vim.tbl_extend("force", {
		write = config.options.write_empty_file_on_create,
	}, opts or {})

	pick_folder(function(folder)
		local name = prompt("New file name: ")
		if name == "" then
			return
		end

		local path = folder .. name
		vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")

		vim.cmd("keepalt keepjumps edit " .. vim.fn.fnameescape(path))

		if opts.write then
			vim.cmd.write()
		end
	end)
end

------------------------------------------------------------
-- Move file (undo-safe)
------------------------------------------------------------
function M.move_file(opts)
	opts = vim.tbl_extend("force", {
		rename = config.options.rename_on_move,
		include_extension = config.options.rename_include_extension,
	}, opts or {})

	local src = vim.api.nvim_buf_get_name(0)
	if src == "" then
		vim.notify("No file to move", vim.log.levels.ERROR)
		return
	end

	local base, ext = split_filename(src)

	pick_folder(function(folder)
		local name = vim.fn.fnamemodify(src, ":t")

		if opts.rename then
			local default = opts.include_extension and name or base
			local new = prompt("Rename to: ", default)
			if new == "" then
				return
			end

			if not opts.include_extension and ext ~= "" then
				new = new .. "." .. ext
			end

			name = new
		end

		local dst = folder .. name
		vim.fn.mkdir(folder, "p")

		vim.cmd("silent write")

		vim.cmd("undojoin | keepalt keepjumps edit " .. vim.fn.fnameescape(dst))

		local ok, err = fs.move_file(src, dst)
		if not ok then
			vim.notify(err or "Move failed", vim.log.levels.ERROR)
			return
		end

		vim.cmd("keepalt keepjumps edit " .. vim.fn.fnameescape(dst))
		vim.notify("Moved to " .. dst)
	end)
end

------------------------------------------------------------
-- Setup
------------------------------------------------------------
function M.setup(opts)
	config.setup(opts)

	local m = config.options.mappings

	vim.api.nvim_create_user_command("CreateInFolder", M.create_file, {})
	vim.api.nvim_create_user_command("MoveToFolder", M.move_file, {})

	if m.create_file then
		vim.keymap.set("n", m.create_file, M.create_file, {
			desc = "Create file (recursive folder picker)",
		})
	end

	if m.move_file then
		vim.keymap.set("n", m.move_file, M.move_file, {
			desc = "Move file (recursive folder picker)",
		})
	end
end

return M
