-- Configuration management for nvim-wpilib
-- Handles default options and user configuration merging

local M = {}

-- Default configuration
M.defaults = {
  -- Path to gradle wrapper (auto-detected for Windows vs Unix)
  gradlew_path = nil, -- nil means auto-detect

  -- FRC team number (used to construct RoboRIO address if roborio_address is nil)
  team_number = nil,

  -- Custom RoboRIO address (overrides team_number-based address)
  -- Format: "10.TE.AM.2" where TE.AM is team number (e.g., 10.12.34.2 for team 1234)
  roborio_address = nil,

  -- Automatically detect if current directory is a WPILib project
  auto_detect = true,

  -- WPILib JDK settings
  use_wpilib_jdk = true,    -- Auto-detect and use WPILib bundled JDK
  wpilib_year = nil,        -- Specific WPILib year to use (nil = auto-detect latest)
  custom_java_home = nil,   -- Override with custom JAVA_HOME path

  -- Simulation type: "java" or "cpp"
  simulation_type = "java",

  -- Output display mode: "float", "split", or "quickfix"
  output_mode = "float",

  -- Show notification when command completes
  notify_on_complete = true,

  -- Floating window configuration
  float = {
    width = 0.8,  -- Percentage of screen width
    height = 0.8, -- Percentage of screen height
    border = "rounded",
    title = " WPILib ",
  },

  -- Split window configuration
  split = {
    position = "botright", -- "botright", "topleft", etc.
    size = 15,             -- Number of lines
  },

  -- Keymaps for output buffer
  output_keymaps = {
    close = "q",
    scroll_down = "<C-d>",
    scroll_up = "<C-u>",
  },
}

-- Current active configuration
M.options = {}

--- Merge user configuration with defaults
---@param user_config table|nil User-provided configuration
---@return table Merged configuration
function M.setup(user_config)
  M.options = vim.tbl_deep_extend("force", {}, M.defaults, user_config or {})
  return M.options
end

--- Get current configuration
---@return table Current configuration
function M.get()
  if vim.tbl_isempty(M.options) then
    return M.defaults
  end
  return M.options
end

--- Get the gradlew path for the current OS
---@return string Path to gradle wrapper
function M.get_gradlew_path()
  local config = M.get()
  if config.gradlew_path then
    return config.gradlew_path
  end

  -- Auto-detect based on OS
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    return "gradlew.bat"
  else
    return "./gradlew"
  end
end

--- Get RoboRIO address from team number or explicit config
---@param override_team number|nil Optional team number override
---@return string|nil RoboRIO address or nil if not configured
function M.get_roborio_address(override_team)
  local config = M.get()

  -- Explicit address takes priority
  if config.roborio_address then
    return config.roborio_address
  end

  -- Use override or configured team number
  local team = override_team or config.team_number
  if not team then
    return nil
  end

  -- Convert team number to RoboRIO address format: 10.TE.AM.2
  local team_str = string.format("%04d", team)
  local te = tonumber(team_str:sub(1, 2))
  local am = tonumber(team_str:sub(3, 4))
  return string.format("10.%d.%d.2", te, am)
end

return M
