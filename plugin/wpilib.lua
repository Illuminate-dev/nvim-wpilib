-- Auto-load file for nvim-wpilib
-- This file is loaded automatically by Neovim when the plugin is installed

-- Prevent loading twice
if vim.g.loaded_wpilib then
  return
end
vim.g.loaded_wpilib = true

-- Check Neovim version
if vim.fn.has("nvim-0.8.0") == 0 then
  vim.api.nvim_err_writeln("nvim-wpilib requires Neovim >= 0.8.0")
  return
end

-- Create the WPILib command group for autocommands
vim.api.nvim_create_augroup("WPILib", { clear = true })

-- Lazy-load setup: commands will be available after setup() is called
-- Users who don't call setup() can still use the plugin with defaults
-- by calling require("wpilib").setup() or just require("wpilib").build() etc.
