local M = {}

local config = require("file_ops.config")

local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

local uv = vim.uv or vim.loop

------------------------------------------------------------
-- Helpers
------------------------------------------------------------

local function get_dirs()
	local results = {}
	local cwd = vim.fn.getcwd()

	local handle = uv.fs_scandir(cwd)
	if not handle then
		return results
	end

	while true do
		local name, t = uv.fs_scandir_next(handle)
		if not name then
			break
		end
		if t == "directory" then
			table.insert(results, name)
		end
	end

	table.sort(results)
	return results
end

local function prompt(prompt_text, default)
	return vim.fn.input({ prompt = prompt_text, default = default or "" })
end

local function split_filename(path)
	local name = vim.fn.fnamemodify(path, ":t")
	local base = vim.fn.fnamemodify(name, ":r")
	local ext = vim.fn.fnamemodify(name, ":e")
	return base, ext
end

------------------------------------------------------------
-- Telescope folder picker
------------------------------------------------------------

local function pick_folder(on_select)
	pickers
		.new({}, {
			prompt_title = "Select folder",
			finder = finders.new_table({
				results = get_dirs(),
			}),
			sorter = conf.generic_sorter({}),
			attach_mappings = function(_, map)
				map("i", "<CR>", function(bufnr)
					local entry = action_state.get_selected_entry()
					actions.close(bufnr)
					on_select(entry[1])
				end)
				return true
			end,
		})
		:find()
end

------------------------------------------------------------
-- Create file
------------------------------------------------------------

function M.create_file()
	pick_folder(function(folder)
		local filename = prompt("New file name: ")
		if filename == "" then
			vim.notify("File creation canceled", vim.log.levels.WARN)
			return
		end

		local fullpath = folder .. "/" .. filename

		if vim.fn.filereadable(fullpath) == 1 then
			vim.notify("File already exists", vim.log.levels.ERROR)
			return
		end

		vim.fn.mkdir(vim.fn.fnamemodify(fullpath, ":h"), "p")
		vim.cmd.edit(fullpath)
	end)
end

------------------------------------------------------------
-- Move file
------------------------------------------------------------

function M.move_file(opts)
	opts = vim.tbl_extend("force", {
		rename = config.options.rename_on_move,
		include_extension = config.options.rename_include_extension,
	}, opts or {})

	local current = vim.api.nvim_buf_get_name(0)
	if current == "" then
		vim.notify("No file to move", vim.log.levels.ERROR)
		return
	end

	local base, ext = split_filename(current)

	pick_folder(function(folder)
		local target_name = vim.fn.fnamemodify(current, ":t")

		if opts.rename then
			local default_name = opts.include_extension and target_name or base

			local new_name = prompt("Rename to: ", default_name)
			if new_name == "" then
				vim.notify("Move canceled", vim.log.levels.WARN)
				return
			end

			if not opts.include_extension and ext ~= "" then
				new_name = new_name .. "." .. ext
			end

			target_name = new_name
		end

		local target_path = folder .. "/" .. target_name

		vim.fn.mkdir(folder, "p")
		vim.cmd.write()
		vim.fn.rename(current, target_path)

		vim.cmd.edit(target_path)
		vim.notify("Moved to " .. target_path)
	end)
end

------------------------------------------------------------
-- Setup
------------------------------------------------------------

function M.setup(opts)
	config.setup(opts)

	local maps = config.options.mappings

	if maps.create_file then
		vim.keymap.set("n", maps.create_file, M.create_file, {
			desc = "Create file (Telescope folder picker)",
		})
	end

	if maps.move_file then
		vim.keymap.set("n", maps.move_file, function()
			M.move_file()
		end, {
			desc = "Move file (Telescope folder picker)",
		})
	end
end

return M
