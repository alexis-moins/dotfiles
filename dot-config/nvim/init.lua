_G.Config = {}

local gr = vim.api.nvim_create_augroup("UserConfig", {})

_G.Config.new_autocmd = function(event, pattern, callback, desc)
    local opts = { group = gr, pattern = pattern, callback = callback, desc = desc }
    vim.api.nvim_create_autocmd(event, opts)
end

_G.Config.map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { desc = desc })
end

_G.Config.maplocal = function(mode, lhs, rhs, desc, buffer)
    vim.keymap.set(mode, lhs, rhs, { desc = desc, buffer = buffer or true })
end

-- The terminal draws the cursor itself (xterm-ghostty has no `Cs` capability), so send
-- the background of the Cursor highlight group with OSC 12, and reset it on exit.
local function sync_cursor_color()
    local bg = vim.api.nvim_get_hl(0, { name = "Cursor", link = false }).bg
    if bg then
        vim.api.nvim_chan_send(2, string.format("\27]12;#%06x\7", bg))
    end
end

Config.new_autocmd({ "ColorScheme", "UIEnter" }, "*", sync_cursor_color, "Sync terminal cursor color")
Config.new_autocmd("VimLeave", "*", function()
    vim.api.nvim_chan_send(2, "\27]112\7")
end, "Reset terminal cursor color")

vim.cmd.color "grayscale-bright"

vim.opt.runtimepath:prepend("/Users/alexis/git/bruce-ml/_opam/share/ocp-indent/vim")
