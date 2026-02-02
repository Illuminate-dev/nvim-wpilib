# nvim-wpilib

A Neovim plugin for FRC (FIRST Robotics Competition) WPILib development. Run Gradle commands, deploy to your RoboRIO, and simulate your robot code without leaving Neovim.

Also this is 100% vibecoded

## Features

- **Build, Deploy, Simulate** - Run all common WPILib Gradle commands
- **Async Execution** - Commands run in the background without blocking Neovim
- **Project Detection** - Automatically detects WPILib projects
- **Flexible Output** - View output in floating windows, splits, or quickfix list
- **Cross-Platform** - Works on Linux, macOS, and Windows
- **Team Number Config** - Configure your team number for easy RoboRIO deployment

## Requirements

- Neovim >= 0.8.0
- WPILib installed (with Gradle wrapper in your project)
- A WPILib robot project

## Installation

### lazy.nvim

```lua
{
  "illuminate-dev/nvim-wpilib",
  config = function()
    require("wpilib").setup({
      team_number = 1234, -- Your FRC team number
    })
  end,
}
```

### packer.nvim

```lua
use {
  "illuminate-dev/nvim-wpilib",
  config = function()
    require("wpilib").setup({
      team_number = 1234,
    })
  end,
}
```

### vim-plug

```vim
Plug 'illuminate-dev/nvim-wpilib'

" In your init.lua or after plugin loads:
lua require("wpilib").setup({ team_number = 1234 })
```

## Configuration

```lua
require("wpilib").setup({
  -- Path to gradle wrapper (auto-detected if nil)
  gradlew_path = nil, -- "./gradlew" on Unix, "gradlew.bat" on Windows

  -- FRC team number (used to construct RoboRIO address)
  team_number = nil,

  -- Custom RoboRIO address (overrides team_number)
  -- Format: "10.TE.AM.2" (e.g., "10.12.34.2" for team 1234)
  roborio_address = nil,

  -- Automatically detect if current directory is a WPILib project
  auto_detect = true,

  -- WPILib JDK settings
  use_wpilib_jdk = true,    -- Auto-detect and use WPILib bundled JDK (Java 17)
  wpilib_year = nil,        -- Specific WPILib year to use (nil = auto-detect latest)
  custom_java_home = nil,   -- Override with custom JAVA_HOME path

  -- Simulation type: "java" or "cpp"
  simulation_type = "java",

  -- Output display mode: "float", "split", or "quickfix"
  output_mode = "float",

  -- Show notification when command completes
  notify_on_complete = true,

  -- Floating window options
  float = {
    width = 0.8,       -- 80% of screen width
    height = 0.8,      -- 80% of screen height
    border = "rounded",
    title = " WPILib ",
  },

  -- Split window options
  split = {
    position = "botright", -- Where to open the split
    size = 15,             -- Number of lines
  },

  -- Keymaps for output buffer
  output_keymaps = {
    close = "q",           -- Close the output window
    scroll_down = "<C-d>",
    scroll_up = "<C-u>",
  },
})
```

## Commands

| Command                       | Description                               |
| ----------------------------- | ----------------------------------------- |
| `:WPILibBuild`                | Build robot code (`./gradlew build`)      |
| `:WPILibDeploy [team]`        | Deploy to RoboRIO (`./gradlew deploy`)    |
| `:WPILibSimulate [java\|cpp]` | Run simulation                            |
| `:WPILibClean`                | Clean build artifacts (`./gradlew clean`) |
| `:WPILibTest`                 | Run tests (`./gradlew test`)              |
| `:WPILibStatus`               | Show project status and configuration     |
| `:WPILibStop`                 | Stop the currently running command        |

### Command Arguments

**Deploy with team number override:**

```vim
:WPILibDeploy 1234
```

**Simulate with specific type:**

```vim
:WPILibSimulate cpp
```

## Keybinding Examples

### Basic Keybindings

Add to your Neovim config:

```lua
vim.keymap.set("n", "<leader>rb", "<cmd>WPILibBuild<cr>", { desc = "Build Robot" })
vim.keymap.set("n", "<leader>rd", "<cmd>WPILibDeploy<cr>", { desc = "Deploy Robot" })
vim.keymap.set("n", "<leader>rs", "<cmd>WPILibSimulate<cr>", { desc = "Simulate Robot" })
vim.keymap.set("n", "<leader>rc", "<cmd>WPILibClean<cr>", { desc = "Clean Build" })
vim.keymap.set("n", "<leader>rt", "<cmd>WPILibTest<cr>", { desc = "Run Tests" })
vim.keymap.set("n", "<leader>ri", "<cmd>WPILibStatus<cr>", { desc = "Project Info" })
```

### AstroNvim Integration

Create `~/.config/nvim/lua/plugins/wpilib.lua`:

```lua
return {
  "illuminate-dev/nvim-wpilib",
  ft = { "java", "cpp" }, -- Lazy load for Java/C++ files
  cmd = {
    "WPILibBuild",
    "WPILibDeploy",
    "WPILibSimulate",
    "WPILibClean",
    "WPILibTest",
    "WPILibStatus",
  },
  config = function()
    require("wpilib").setup({
      team_number = 1234, -- Your team number
      simulation_type = "java",
    })
  end,
  keys = {
    { "<leader>rb", "<cmd>WPILibBuild<cr>", desc = "Build Robot Code" },
    { "<leader>rd", "<cmd>WPILibDeploy<cr>", desc = "Deploy to Robot" },
    { "<leader>rs", "<cmd>WPILibSimulate<cr>", desc = "Simulate Robot" },
    { "<leader>rc", "<cmd>WPILibClean<cr>", desc = "Clean Build" },
    { "<leader>rt", "<cmd>WPILibTest<cr>", desc = "Run Tests" },
    { "<leader>ri", "<cmd>WPILibStatus<cr>", desc = "WPILib Status" },
  },
}
```

### LazyVim Integration

```lua
return {
  "illuminate-dev/nvim-wpilib",
  cmd = { "WPILibBuild", "WPILibDeploy", "WPILibSimulate" },
  keys = {
    { "<leader>cRb", "<cmd>WPILibBuild<cr>", desc = "Build Robot" },
    { "<leader>cRd", "<cmd>WPILibDeploy<cr>", desc = "Deploy Robot" },
    { "<leader>cRs", "<cmd>WPILibSimulate<cr>", desc = "Simulate Robot" },
  },
  opts = {
    team_number = 1234,
  },
}
```

## Programmatic API

You can also call functions directly from Lua:

```lua
local wpilib = require("wpilib")

-- Run commands
wpilib.build()
wpilib.deploy(1234)  -- Optional team number override
wpilib.simulate("java")
wpilib.clean()
wpilib.test()
wpilib.status()
wpilib.stop()

-- Check if in WPILib project
local is_wpilib, reason = wpilib.is_wpilib_project()

-- Get current config
local config = wpilib.get_config()
```

## Project Detection

The plugin automatically detects WPILib projects by checking for:

1. `build.gradle` file in the current directory
2. `vendordeps/` directory (contains vendor libraries)
3. `.wpilib/wpilib_preferences.json` file
4. WPILib/GradleRIO references in `build.gradle`

You can disable auto-detection with `auto_detect = false` in the config.

## Output Modes

### Float (default)

Shows output in a centered floating window. Press `q` or `<Esc>` to close.

### Split

Opens output in a horizontal split at the bottom of the screen.

```lua
require("wpilib").setup({
  output_mode = "split",
  split = {
    position = "botright",
    size = 20,
  },
})
```

### Quickfix

Parses output and adds errors to the quickfix list. Useful for navigating to compile errors.

```lua
require("wpilib").setup({
  output_mode = "quickfix",
})
```

## WPILib JDK Detection

The plugin automatically detects and uses the WPILib bundled JDK (Java 17) when running Gradle commands. This ensures compatibility with WPILib projects regardless of your system Java version.

### How It Works

The plugin searches for the WPILib JDK at these standard installation locations:

- **Windows**: `C:\Users\Public\wpilib\<YEAR>\jdk`
- **macOS**: `~/wpilib/<YEAR>/jdk`
- **Linux**: `~/wpilib/<YEAR>/jdk`

It checks the current year first (2025, 2024, etc.) and falls back to previous years if not found.

### Configuration Options

```lua
require("wpilib").setup({
  -- Enable/disable WPILib JDK auto-detection (default: true)
  use_wpilib_jdk = true,

  -- Use a specific WPILib year instead of auto-detecting
  wpilib_year = 2025,

  -- Use a completely custom Java installation
  custom_java_home = "/path/to/custom/jdk",
})
```

### Using System Java Instead

To use your system Java instead of the WPILib JDK:

```lua
require("wpilib").setup({
  use_wpilib_jdk = false,
})
```

### Checking JDK Status

Run `:WPILibStatus` to see which JDK will be used. The output shows:

- Whether WPILib JDK detection is enabled
- The detected WPILib JDK path (if found)
- The active JAVA_HOME that will be used for commands
- Any warnings if the WPILib JDK is enabled but not found

## Troubleshooting

### "Not a WPILib project" error

Make sure you're in a directory containing:

- `build.gradle`
- Either `vendordeps/` folder or `.wpilib/wpilib_preferences.json`

Or disable auto-detection:

```lua
require("wpilib").setup({ auto_detect = false })
```

### Gradle wrapper not found

Ensure `gradlew` (Unix) or `gradlew.bat` (Windows) exists in your project root. If it's in a different location:

```lua
require("wpilib").setup({
  gradlew_path = "/path/to/gradlew",
})
```

### Deploy fails to find RoboRIO

1. Ensure your team number is set:

   ```lua
   require("wpilib").setup({ team_number = 1234 })
   ```

2. Or set a custom address:

   ```lua
   require("wpilib").setup({ roborio_address = "10.12.34.2" })
   ```

3. Make sure you're connected to the robot's network

### Commands are slow

WPILib/Gradle builds can take time, especially on first run. The plugin runs commands asynchronously, so you can continue editing while builds run.

### WPILib JDK not detected

If you have WPILib installed but the JDK isn't being detected:

1. Check that WPILib is installed in the standard location (`~/wpilib/<YEAR>/` on Unix, `C:\Users\Public\wpilib\<YEAR>\` on Windows)

2. Specify the year explicitly:

   ```lua
   require("wpilib").setup({ wpilib_year = 2025 })
   ```

3. Or use a custom path:
   ```lua
   require("wpilib").setup({
     custom_java_home = "/path/to/wpilib/2025/jdk",
   })
   ```

### Java version errors

If you see Java version compatibility errors, ensure the WPILib JDK is being used:

1. Run `:WPILibStatus` to check the active JAVA_HOME
2. If it shows your system Java, make sure `use_wpilib_jdk = true` (the default)
3. Verify the WPILib JDK exists at the detected path

## License

GPL-3.0 - See [LICENSE](LICENSE) for details.

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## Acknowledgments

- [WPILib](https://wpilib.org/) - The library that makes FRC programming possible
- [FIRST Robotics Competition](https://www.firstinspires.org/robotics/frc) - Inspiring students in STEM
