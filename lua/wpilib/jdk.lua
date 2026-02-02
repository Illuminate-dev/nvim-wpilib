-- WPILib JDK detection and management
-- Detects and provides paths to the WPILib bundled JDK

local M = {}

--- Check if a directory exists
---@param path string Directory path
---@return boolean
local function dir_exists(path)
  local stat = vim.loop.fs_stat(path)
  return stat ~= nil and stat.type == "directory"
end

--- Get the home directory path
---@return string
local function get_home_dir()
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    return os.getenv("USERPROFILE") or "C:\\Users\\Public"
  else
    return vim.fn.expand("~")
  end
end

--- Get the WPILib base installation path for the current OS
---@return string
local function get_wpilib_base_path()
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    return "C:\\Users\\Public\\wpilib"
  else
    return get_home_dir() .. "/wpilib"
  end
end

--- Get the current year
---@return number
local function get_current_year()
  return tonumber(os.date("%Y"))
end

--- Generate list of years to check (current year first, then previous years)
---@param specific_year number|nil Specific year to use (nil = auto-detect)
---@return table List of years to check
local function get_years_to_check(specific_year)
  if specific_year then
    return { specific_year }
  end

  local current_year = get_current_year()
  local years = {}

  -- Check current year and a few previous years
  for i = 0, 3 do
    table.insert(years, current_year - i)
  end

  return years
end

--- Detect the WPILib JDK path
---@param specific_year number|nil Specific year to look for (nil = auto-detect)
---@return string|nil jdk_path Path to JDK if found, nil otherwise
---@return number|nil year The year of the detected JDK
function M.detect_jdk(specific_year)
  local base_path = get_wpilib_base_path()
  local years = get_years_to_check(specific_year)

  for _, year in ipairs(years) do
    local jdk_path = base_path .. "/" .. tostring(year) .. "/jdk"

    -- On Windows, use backslashes
    if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
      jdk_path = base_path .. "\\" .. tostring(year) .. "\\jdk"
    end

    if dir_exists(jdk_path) then
      return jdk_path, year
    end
  end

  return nil, nil
end

--- Get the JAVA_HOME path to use for Gradle commands
--- Respects user configuration for custom paths or disabling WPILib JDK
---@param config table Plugin configuration
---@return string|nil java_home JAVA_HOME path to use, nil to use system default
---@return string|nil source Source of the JAVA_HOME ("wpilib", "custom", or nil for system)
function M.get_java_home(config)
  -- Custom JAVA_HOME takes priority
  if config.custom_java_home then
    local expanded = vim.fn.expand(config.custom_java_home)
    if dir_exists(expanded) then
      return expanded, "custom"
    else
      -- Warn but fall through to other options
      vim.schedule(function()
        vim.notify(
          "nvim-wpilib: custom_java_home path does not exist: " .. config.custom_java_home,
          vim.log.levels.WARN
        )
      end)
    end
  end

  -- Check if WPILib JDK detection is enabled
  if config.use_wpilib_jdk == false then
    return nil, nil
  end

  -- Try to detect WPILib JDK
  local jdk_path, _ = M.detect_jdk(config.wpilib_year)
  if jdk_path then
    return jdk_path, "wpilib"
  end

  return nil, nil
end

--- Build environment table for jobstart with JAVA_HOME set
---@param config table Plugin configuration
---@return table env Environment variables table
---@return string|nil java_home The JAVA_HOME that was set (for display purposes)
---@return string|nil source Source of JAVA_HOME
function M.build_env(config)
  local env = vim.fn.environ()
  local java_home, source = M.get_java_home(config)

  if java_home then
    env.JAVA_HOME = java_home
  end

  return env, java_home, source
end

--- Get status information about JDK detection
---@param config table Plugin configuration
---@return table Status information
function M.get_status(config)
  local status = {
    use_wpilib_jdk = config.use_wpilib_jdk ~= false,
    wpilib_year = config.wpilib_year,
    custom_java_home = config.custom_java_home,
    detected_jdk = nil,
    detected_year = nil,
    active_java_home = nil,
    active_source = nil,
    system_java_home = os.getenv("JAVA_HOME"),
  }

  -- Try to detect WPILib JDK
  local jdk_path, year = M.detect_jdk(config.wpilib_year)
  status.detected_jdk = jdk_path
  status.detected_year = year

  -- Get what will actually be used
  local active_home, source = M.get_java_home(config)
  status.active_java_home = active_home
  status.active_source = source

  return status
end

return M
