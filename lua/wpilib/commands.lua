-- WPILib command implementations
-- Handles Gradle command execution and project detection

local M = {}

local config = require("wpilib.config")
local ui = require("wpilib.ui")
local jdk = require("wpilib.jdk")

--- Check if a file exists
---@param path string File path
---@return boolean
local function file_exists(path)
  return vim.fn.filereadable(path) == 1
end

--- Check if a directory exists
---@param path string Directory path
---@return boolean
local function dir_exists(path)
  return vim.fn.isdirectory(path) == 1
end

--- Detect if the current directory is a WPILib project
---@param cwd string|nil Working directory to check (defaults to current)
---@return boolean is_wpilib True if WPILib project detected
---@return string|nil reason Reason for detection result
function M.detect_wpilib_project(cwd)
  cwd = cwd or vim.fn.getcwd()

  -- Check for build.gradle
  local build_gradle = cwd .. "/build.gradle"
  if not file_exists(build_gradle) then
    return false, "No build.gradle found"
  end

  -- Check for WPILib-specific indicators
  local vendordeps = cwd .. "/vendordeps"
  local wpilib_json = cwd .. "/.wpilib/wpilib_preferences.json"

  if dir_exists(vendordeps) then
    return true, "WPILib project detected (vendordeps found)"
  end

  if file_exists(wpilib_json) then
    return true, "WPILib project detected (wpilib_preferences.json found)"
  end

  -- Check build.gradle content for WPILib plugins
  local ok, content = pcall(function()
    local file = io.open(build_gradle, "r")
    if file then
      local text = file:read("*a")
      file:close()
      return text
    end
    return ""
  end)

  if ok and content then
    if content:match("edu%.wpi%.first") or content:match("GradleRIO") then
      return true, "WPILib project detected (GradleRIO in build.gradle)"
    end
  end

  return false, "build.gradle found but no WPILib indicators"
end

--- Run a Gradle command asynchronously
---@param cmd string Gradle task(s) to run
---@param opts table|nil Options: { title, on_success, on_error, args }
function M.run_gradle(cmd, opts)
  opts = opts or {}
  local cfg = config.get()

  -- Check if WPILib project (if auto_detect enabled)
  if cfg.auto_detect then
    local is_wpilib, reason = M.detect_wpilib_project()
    if not is_wpilib then
      ui.notify_error("Not a WPILib project: " .. (reason or "unknown"))
      return
    end
  end

  -- Build command
  local gradlew = config.get_gradlew_path()
  local full_cmd = { gradlew, cmd }

  -- Add any extra arguments
  if opts.args then
    for _, arg in ipairs(opts.args) do
      table.insert(full_cmd, arg)
    end
  end

  -- Create output window
  local title = opts.title or (" WPILib: " .. cmd .. " ")
  local buf, _ = ui.create_output(title)

  -- Build environment with JAVA_HOME
  local env, java_home, java_source = jdk.build_env(cfg)

  -- Add header to output
  local header_lines = {
    "WPILib Command: " .. gradlew .. " " .. cmd,
    "Working Directory: " .. vim.fn.getcwd(),
    "JAVA_HOME: " .. (java_home or os.getenv("JAVA_HOME") or "(system default)"),
  }
  if java_source then
    table.insert(header_lines, "Java Source: " .. java_source)
  end
  table.insert(header_lines, string.rep("-", 60))
  table.insert(header_lines, "")

  if buf then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, header_lines)
  end

  ui.notify_loading("Running " .. cmd)

  -- Track start time
  local start_time = vim.loop.now()

  -- Run command asynchronously
  local job_id = vim.fn.jobstart(full_cmd, {
    cwd = vim.fn.getcwd(),
    env = env,
    stdout_buffered = false,
    stderr_buffered = false,

    on_stdout = function(_, data, _)
      if data then
        -- Filter empty strings
        local lines = vim.tbl_filter(function(line)
          return line ~= ""
        end, data)
        if #lines > 0 then
          vim.schedule(function()
            ui.append_output(lines)
          end)
        end
      end
    end,

    on_stderr = function(_, data, _)
      if data then
        local lines = vim.tbl_filter(function(line)
          return line ~= ""
        end, data)
        if #lines > 0 then
          vim.schedule(function()
            ui.append_output(lines)
          end)
        end
      end
    end,

    on_exit = function(_, exit_code, _)
      vim.schedule(function()
        local elapsed = (vim.loop.now() - start_time) / 1000
        local elapsed_str = string.format("%.1fs", elapsed)

        ui.set_job_id(nil)

        -- Add footer
        local footer_lines = {
          "",
          string.rep("-", 60),
          string.format("Exit code: %d | Time: %s", exit_code, elapsed_str),
        }
        ui.append_output(footer_lines)

        -- Notify based on result
        if cfg.notify_on_complete then
          if exit_code == 0 then
            ui.notify_success(cmd .. " completed successfully (" .. elapsed_str .. ")")
            if opts.on_success then
              opts.on_success()
            end
          else
            ui.notify_error(cmd .. " failed with exit code " .. exit_code)
            if opts.on_error then
              opts.on_error(exit_code)
            end
          end
        end
      end)
    end,
  })

  if job_id <= 0 then
    ui.notify_error("Failed to start command")
    return
  end

  ui.set_job_id(job_id)
end

--- Build the robot code
function M.build()
  M.run_gradle("build", { title = " WPILib Build " })
end

--- Deploy code to the RoboRIO
---@param team_override number|nil Optional team number override
function M.deploy(team_override)
  local args = {}

  -- Add team number if specified
  local address = config.get_roborio_address(team_override)
  if address then
    -- GradleRIO uses -PteamNumber or can be configured in build.gradle
    -- We pass the address hint
    table.insert(args, "-Ptarget=" .. address)
  end

  M.run_gradle("deploy", {
    title = " WPILib Deploy ",
    args = #args > 0 and args or nil,
  })
end

--- Run robot simulation
---@param sim_type string|nil Simulation type override ("java" or "cpp")
function M.simulate(sim_type)
  local cfg = config.get()
  sim_type = sim_type or cfg.simulation_type

  local task
  if sim_type == "cpp" or sim_type == "native" then
    task = "simulateNative"
  else
    task = "simulateJava"
  end

  M.run_gradle(task, { title = " WPILib Simulate " })
end

--- Clean build artifacts
function M.clean()
  M.run_gradle("clean", { title = " WPILib Clean " })
end

--- Run tests
function M.test()
  M.run_gradle("test", { title = " WPILib Test " })
end

--- Show project status information
function M.status()
  local cfg = config.get()
  local cwd = vim.fn.getcwd()

  local is_wpilib, detection_reason = M.detect_wpilib_project()
  local jdk_status = jdk.get_status(cfg)

  local lines = {
    "WPILib Project Status",
    string.rep("=", 40),
    "",
    "Working Directory: " .. cwd,
    "WPILib Project: " .. (is_wpilib and "Yes" or "No"),
    "Detection: " .. (detection_reason or "N/A"),
    "",
    "Configuration:",
    "  Team Number: " .. (cfg.team_number and tostring(cfg.team_number) or "Not set"),
    "  RoboRIO Address: " .. (config.get_roborio_address() or "Not configured"),
    "  Simulation Type: " .. cfg.simulation_type,
    "  Output Mode: " .. cfg.output_mode,
    "  Gradlew Path: " .. config.get_gradlew_path(),
    "",
    "Java Configuration:",
    "  Use WPILib JDK: " .. (jdk_status.use_wpilib_jdk and "Yes" or "No"),
  }

  if jdk_status.detected_jdk then
    table.insert(lines, "  WPILib JDK Found: " .. jdk_status.detected_jdk)
    table.insert(lines, "  WPILib Year: " .. tostring(jdk_status.detected_year))
  else
    table.insert(lines, "  WPILib JDK Found: Not detected")
    if jdk_status.use_wpilib_jdk then
      table.insert(lines, "  [!] Warning: WPILib JDK not found, will use system Java")
    end
  end

  if jdk_status.custom_java_home then
    table.insert(lines, "  Custom JAVA_HOME: " .. jdk_status.custom_java_home)
  end

  table.insert(lines, "  Active JAVA_HOME: " .. (jdk_status.active_java_home or jdk_status.system_java_home or "(not set)"))
  if jdk_status.active_source then
    table.insert(lines, "  Java Source: " .. jdk_status.active_source)
  elseif jdk_status.system_java_home then
    table.insert(lines, "  Java Source: system")
  end

  table.insert(lines, "")

  -- Check for vendordeps
  local vendordeps_path = cwd .. "/vendordeps"
  if dir_exists(vendordeps_path) then
    table.insert(lines, "Vendor Dependencies:")
    local deps = vim.fn.glob(vendordeps_path .. "/*.json", false, true)
    if #deps > 0 then
      for _, dep in ipairs(deps) do
        local name = vim.fn.fnamemodify(dep, ":t:r")
        table.insert(lines, "  - " .. name)
      end
    else
      table.insert(lines, "  (none found)")
    end
  end

  -- Create float for status display
  local buf, _ = ui.create_float(" WPILib Status ")
  if buf then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  end
end

--- Stop any running WPILib command
function M.stop()
  ui.close_output()
  ui.notify("Command stopped", vim.log.levels.WARN)
end

return M
