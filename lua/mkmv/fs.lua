local M = {}

local uv = vim.uv or vim.loop

------------------------------------------------------------
-- Copy file (streaming, safe for large files)
------------------------------------------------------------
function M.copy_file(src, dst)
	local rfd = assert(uv.fs_open(src, "r", 438))
	local wfd = assert(uv.fs_open(dst, "w", 438))

	local stat = assert(uv.fs_fstat(rfd))
	local offset = 0
	local chunk = 8192

	while offset < stat.size do
		local data = assert(uv.fs_read(rfd, chunk, offset))
		if not data then
			break
		end
		assert(uv.fs_write(wfd, data, -1))
		offset = offset + #data
	end

	uv.fs_close(rfd)
	uv.fs_close(wfd)
end

------------------------------------------------------------
-- Move with EXDEV fallback
------------------------------------------------------------
function M.move_file(src, dst)
	local ok, err = uv.fs_rename(src, dst)
	if ok then
		return true
	end

	-- Cross-device link error
	if err and err:match("EXDEV") then
		M.copy_file(src, dst)
		uv.fs_unlink(src)
		return true
	end

	return false, err
end

return M
