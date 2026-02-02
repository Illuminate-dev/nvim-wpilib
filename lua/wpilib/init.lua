-- nvim-wpilib: Neovim plugin for FRC WPILib development
-- Main entry point and public API

local M = {}

local config = require("wpilib.config")
local commands = require("wpilib.commands")
local ui = require("wpilib.ui")

-- Version info
M.version = "1.0.0"

--- Setup the plugin with user configuration
---@param opts table|nil User configuration options
function M.setup(opts)
  config.setup(opts)

  -- Register user commands
  M.register_commands()
end

--- Register all user commands
function M.register_commands()
  local cmd = vim.api.nvim_create_user_command

  cmd("WPILibBuild", function()
    commands.build()
  end, {
    desc = "Build WPILib robot code",
  })

  cmd("WPILibDeploy", function(args)
    local team = nil
    if args.args and args.args ~= "" then
      team = tonumber(args.args)
      if not team then
        ui.notify_error("Invalid team number: " .. args.args)
        return
      end
    end
    commands.deploy(team)
  end, {
    desc = "Deploy code to RoboRIO",
    nargs = "?",
  })

  cmd("WPILibSimulate", function(args)
    local sim_type = nil
    if args.args and args.args ~= "" then
      sim_type = args.args
    end
    commands.simulate(sim_type)
  end, {
    desc = "Run robot simulation",
    nargs = "?",
    complete = function()
      return { "java", "cpp" }
    end,
  })

  cmd("WPILibClean", function()
    commands.clean()
  end, {
    desc = "Clean build artifacts",
  })

  cmd("WPILibTest", function()
    commands.test()
  end, {
    desc = "Run robot tests",
  })

  cmd("WPILibStatus", function()
    commands.status()
  end, {
    desc = "Show WPILib project status",
  })

  cmd("WPILibStop", function()
    commands.stop()
  end, {
    desc = "Stop running WPILib command",
  })
end

-- Expose commands module functions directly for programmatic access
M.build = commands.build
M.deploy = commands.deploy
M.simulate = commands.simulate
M.clean = commands.clean
M.test = commands.test
M.status = commands.status
M.stop = commands.stop

-- Expose utility functions
M.is_wpilib_project = commands.detect_wpilib_project
M.get_config = config.get

return M
