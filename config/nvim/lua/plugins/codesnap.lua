local save_dir = vim.fn.expand "~/Code/Snapshots"

local function build_snapshot_path()
  vim.fn.mkdir(save_dir, "p")
  return string.format("%s/CodeSnap_%s.png", save_dir, os.date "%Y-%m-%d_at_%H.%M.%S")
end

local function save_highlight(save_path)
  local config_module = require "codesnap.config"
  local modal = require "codesnap.modal"
  local module = require "codesnap.module"
  local static = require "codesnap.static"

  local original_config = config_module.get_config()
  if not original_config or not original_config.content or not original_config.content.content then
    vim.notify("No code is selected", vim.log.levels.ERROR)
    return
  end

  local selected_text = original_config.content.content
  local filetype = vim.bo.filetype

  modal.pop_modal(selected_text, filetype, function(selection)
    if not selection then
      vim.notify("Selection cancelled", vim.log.levels.INFO)
      return
    end

    local lines = vim.split(selected_text, "\n", { plain = true })
    local start_line, end_line = selection[1], selection[2]

    if start_line < 1 or end_line > #lines or start_line > end_line then
      vim.notify("Invalid selection range", vim.log.levels.ERROR)
      return
    end

    local config = config_module.get_config()
    if not config or not config.content then
      vim.notify("Failed to get configuration", vim.log.levels.ERROR)
      return
    end

    config.content.highlight_lines = {
      { start_line, end_line, static.config.highlight_color },
    }

    local target_path = (save_path and save_path ~= "") and save_path or build_snapshot_path()
    module.load_generator().save(target_path, config)
    vim.cmd "delmarks <>"
    vim.notify("Save snapshot in " .. target_path .. " successfully")
  end)
end

---@type LazyPluginSpec
return {
  "mistricky/codesnap.nvim",
  version = "^v2.1.0",
  cmd = {
    "CodeSnap",
    "CodeSnapSave",
    "CodeSnapASCII",
    "CodeSnapHighlight",
    "CodeSnapHighlightSave",
    "CodeSnapSaveHighlight",
  },

  keys = {
    {
      "<leader>cs",
      ":'<,'>CodeSnap<CR>",
      desc = "CodeSnap (clipboard)",
      mode = "v",
      silent = true,
    },
    {
      "<leader>cS",
      ":'<,'>CodeSnapSave<CR>",
      desc = "CodeSnap (save)",
      mode = "v",
      silent = true,
    },
    {
      "<leader>ch",
      ":'<,'>CodeSnapHighlight<CR>",
      desc = "CodeSnap with highlight (clipboard)",
      mode = "v",
      silent = true,
    },
    {
      "<leader>cH",
      ":'<,'>CodeSnapSaveHighlight<CR>",
      desc = "CodeSnap with highlight (save)",
      mode = "v",
      silent = true,
    },
  },
  opts = {
    snapshot_config = {
      window = {
        mac_window_bar = false,
        margin = {
          x = 92,
          y = 64,
        },
      },
      code_config = {
        font_family = "JetBrainsMono Nerd Font",
        breadcrumbs = {
          font_family = "JetBrainsMono Nerd Font",
        },
      },
      background = "#181825",
    },
  },
  config = function(_, opts)
    local codesnap = require "codesnap"
    codesnap.setup(opts)
    require("codesnap.static").config.snapshot_config.watermark = nil

    local original_save = codesnap.save
    codesnap.save = function(save_path)
      local target_path = (save_path and save_path ~= "") and save_path or build_snapshot_path()
      return original_save(target_path)
    end
    codesnap.save_highlight = save_highlight

    vim.api.nvim_create_user_command("CodeSnapSave", function(detail)
      xpcall(function()
        codesnap.save(detail.fargs[1])
      end, function(err)
        vim.notify(tostring(err), vim.log.levels.ERROR)
      end)
    end, { nargs = "*", range = "%" })

    for _, command in ipairs { "CodeSnapSaveHighlight", "CodeSnapHighlightSave" } do
      vim.api.nvim_create_user_command(command, function(detail)
        xpcall(function()
          codesnap.save_highlight(detail.fargs[1])
        end, function(err)
          vim.notify(tostring(err), vim.log.levels.ERROR)
        end)
      end, { nargs = "*", range = "%" })
    end
  end,
}
