local M = {}

M.defaults = {
	rename_on_move = false,
	rename_include_extension = false,
	write_empty_file_on_create = false,
}

M.options = {}

function M.setup(opts)
	M.options = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

return M
