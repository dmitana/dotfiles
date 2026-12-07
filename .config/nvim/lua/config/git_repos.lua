-- Git helpers for working with several repos from one nvim (e.g. cwd is a folder of sibling repos)
local M = {}

-- Repo root of cwd, else of the current file buffer, else nil
function M.current_root()
  local root = vim.fs.root(vim.uv.cwd(), ".git")
  if root then return root end
  if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
    return vim.fs.root(0, ".git")
  end
end

-- Repos in cwd and its direct subdirectories, with status; dirty repos first
function M.list_repos(cwd)
  local dirs = {}
  if vim.uv.fs_stat(vim.fs.joinpath(cwd, ".git")) then
    table.insert(dirs, cwd)
  end
  for name, type in vim.fs.dir(cwd) do
    local path = vim.fs.joinpath(cwd, name)
    if type == "directory" and vim.uv.fs_stat(vim.fs.joinpath(path, ".git")) then
      table.insert(dirs, path)
    end
  end

  -- Spawn all first so the git calls run in parallel
  local jobs = {}
  for i, dir in ipairs(dirs) do
    jobs[i] = vim.system({ "git", "-C", dir, "status", "--porcelain=v2", "--branch" }, { text = true })
  end

  local repos = {}
  for i, dir in ipairs(dirs) do
    local res = jobs[i]:wait(5000)
    local repo = { path = dir, name = vim.fs.basename(dir), branch = "?", changed = 0, ahead = 0, behind = 0 }
    for line in (res.stdout or ""):gmatch("[^\n]+") do
      local head = line:match("^# branch%.head (.+)$")
      local ahead, behind = line:match("^# branch%.ab %+(%d+) %-(%d+)$")
      if head then
        repo.branch = head
      elseif ahead then
        repo.ahead, repo.behind = tonumber(ahead), tonumber(behind)
      elseif not line:match("^#") then
        repo.changed = repo.changed + 1
      end
    end
    table.insert(repos, repo)
  end

  table.sort(repos, function(a, b)
    if (a.changed > 0) ~= (b.changed > 0) then return a.changed > 0 end
    return a.name < b.name
  end)
  return repos
end

-- Neogit names its status buffer "NeogitStatus" relative to the current cwd and reuses a buffer with that full name,
-- so from a parent folder every repo would share one status buffer. Open it with the window's cwd temporarily set
-- to the repo, then restore the original window's directory scope.
function M.neogit(root)
  local win = vim.api.nvim_get_current_win()
  local restore
  if vim.fn.haslocaldir() == 1 then
    restore = "lcd " .. vim.fn.fnameescape(vim.fn.getcwd())
  elseif vim.fn.haslocaldir(-1, 0) == 1 then
    restore = "tcd " .. vim.fn.fnameescape(vim.fn.getcwd(-1, 0))
  else
    restore = "cd " .. vim.fn.fnameescape(vim.fn.getcwd(-1))
  end

  vim.cmd.lcd(vim.fn.fnameescape(root))
  local ok, err = pcall(require("neogit").open, { cwd = root })
  -- Restore by really entering the window: nvim_win_call doesn't keep a global :cd made inside it
  local neogit_win = vim.api.nvim_get_current_win()
  vim.api.nvim_set_current_win(win)
  vim.cmd(restore)
  vim.api.nvim_set_current_win(neogit_win)
  if not ok then error(err) end
end

-- Telescope picker over repos; <CR> runs opts.on_select (default: Neogit), <C-d> Diffview, <C-f> find_files
function M.pick(opts)
  opts = opts or {}
  local on_select = opts.on_select or M.neogit
  -- A Neogit status window's lcd is the repo itself; list its siblings from the tab/global cwd instead
  local in_neogit = vim.bo.filetype == "NeogitStatus"
  local cwd = in_neogit and vim.fn.getcwd(-1, 0) or vim.uv.cwd()
  local repos = M.list_repos(cwd)
  if #repos == 0 then
    vim.notify("No git repos in " .. cwd, vim.log.levels.WARN)
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local previewers = require("telescope.previewers")
  local entry_display = require("telescope.pickers.entry_display")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local conf = require("telescope.config").values

  local file_root = in_neogit and vim.fn.getcwd() or (vim.bo.buftype == "" and vim.fs.root(0, ".git") or nil)
  local default_index, name_width, branch_width = 1, 0, 0
  for i, repo in ipairs(repos) do
    if repo.path == file_root then default_index = i end
    name_width = math.max(name_width, #repo.name)
    branch_width = math.max(branch_width, #repo.branch)
  end

  local displayer = entry_display.create({
    separator = "  ",
    items = { { width = name_width }, { width = branch_width }, { width = 5 }, { width = 4 }, { remaining = true } },
  })

  pickers.new({}, {
    prompt_title = "Git repos",
    default_selection_index = default_index,
    finder = finders.new_table({
      results = repos,
      entry_maker = function(repo)
        return {
          value = repo,
          ordinal = repo.name,
          display = function()
            return displayer({
              repo.name,
              { repo.branch, "TelescopeResultsIdentifier" },
              { repo.changed > 0 and ("● " .. repo.changed) or "", "DiagnosticWarn" },
              { repo.ahead > 0 and ("↑" .. repo.ahead) or "", "DiagnosticInfo" },
              { repo.behind > 0 and ("↓" .. repo.behind) or "", "DiagnosticHint" },
            })
          end,
        }
      end,
    }),
    sorter = conf.generic_sorter({}),
    previewer = previewers.new_termopen_previewer({
      get_command = function(entry)
        return { "git", "-C", entry.value.path, "-c", "color.status=always", "status", "-sb" }
      end,
    }),
    attach_mappings = function(prompt_bufnr, map)
      local function with_selection(fn)
        return function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then fn(entry.value.path) end
        end
      end
      actions.select_default:replace(with_selection(on_select))
      map({ "i", "n" }, "<C-d>", with_selection(function(root)
        vim.cmd("DiffviewOpen -C" .. vim.fn.fnameescape(root))
      end), { desc = "diffview" })
      map({ "i", "n" }, "<C-f>", with_selection(function(root)
        require("telescope.builtin").find_files({ cwd = root })
      end), { desc = "find_files" })
      return true
    end,
  }):find()
end

-- Wrap fn(root) into a keymap callback: resolve the repo, or let the user pick one
function M.with_root(fn)
  return function()
    local root = M.current_root()
    if root then
      fn(root)
    else
      M.pick({ on_select = fn })
    end
  end
end

return M
