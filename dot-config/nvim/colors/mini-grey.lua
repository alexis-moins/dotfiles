local hues = require("mini.hues")

local palette

if vim.o.background == "dark" then
	palette = hues.make_palette({
        background =" #14161b",
        foreground =" #e0e2ea",

		saturation = "mediumhigh",
	})

else
	palette = hues.make_palette({
		background = "#eff1f5",
		foreground = "#4c4f69",

		saturation = "high",
	})
end

hues.apply_palette(palette)

vim.g.colors_name = "mini-grey"

