-- Access system clipboard in VIM
vim.opt.clipboard = "unnamed"

-- Turn off search highlighting
vim.opt.hlsearch = false

-- Ignore case in search patterns (case insensitive search)
vim.opt.ignorecase = true

-- Show tab line even if only one file is open
vim.opt.showtabline = 2

-- Tab labels like the built-in tabline, but a Neogit status tab shows its repo name (Neogit sets the window's lcd to
-- the repo root), so tabs of several repos opened from a parent folder are distinguishable
function _G.TabLine()
  local line = ""
  for n = 1, vim.fn.tabpagenr("$") do
    local bufs = vim.fn.tabpagebuflist(n)
    local win = vim.fn.tabpagewinnr(n)
    local buf = bufs[win]

    local label
    if vim.bo[buf].filetype == "NeogitStatus" then
      label = "Neogit - " .. vim.fn.fnamemodify(vim.fn.getcwd(win, n), ":t")
    else
      local name = vim.api.nvim_buf_get_name(buf)
      label = name == "" and "[No Name]" or vim.fn.pathshorten(vim.fn.fnamemodify(name, ":~:."))
    end

    local prefix = vim.fn.tabpagewinnr(n, "$") > 1 and tostring(vim.fn.tabpagewinnr(n, "$")) or ""
    for _, b in ipairs(bufs) do
      if vim.bo[b].modified then
        prefix = prefix .. "+"
        break
      end
    end

    line = line .. (n == vim.fn.tabpagenr() and "%#TabLineSel#" or "%#TabLine#") .. "%" .. n .. "T "
      .. (prefix ~= "" and prefix .. " " or "") .. label:gsub("%%", "%%%%") .. " "
  end
  line = line .. "%#TabLineFill#%T"
  if vim.fn.tabpagenr("$") > 1 then
    line = line .. "%=%#TabLine#%999XX"
  end
  return line
end
vim.opt.tabline = "%!v:lua.TabLine()"

-- Show cursor line
vim.wo.cursorline = true

-- Set relative number on focus and norelative number when lost focus
vim.cmd [[
  let g:buffers = ["NvimTree", "toggleterm", "Trouble", "dapui_watches", "dapui_stacks", "dapui_scopes", "dapui_breakpoints"]
  augroup numbertoggle
    autocmd!
    autocmd BufEnter,FocusGained,InsertLeave * if index(g:buffers, &ft) < 0 | set number relativenumber | endif
    autocmd BufLeave,FocusLost,InsertEnter   * set norelativenumber
  augroup END
]]

-- Enable to leave a buffer with unsaved changes
vim.opt.hidden = true

-- Always show sign columns
vim.opt.signcolumn = "yes"

-- If this many milliseconds nothing is typed the swap file will be written to
-- disk. Also used for the CursorHold autocommand event - used for
-- nvim-lightbuld.
vim.opt.updatetime = 300

-- Autoopen of quickfix list (etc. after vimgrep)
vim.cmd [[
  augroup autoquickfix
      autocmd!
      autocmd QuickFixCmdPost [^l]* cwindow
      autocmd QuickFixCmdPost    l* lwindow
  augroup END
]]

-- General file configuration
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.autoindent = true
vim.opt.encoding = "utf-8"

-- Set borders
vim.o.winborder = "rounded"

-- Resize windows on display change
vim.api.nvim_command("autocmd VimResized * wincmd =")

-- Keybindings
--
-- Navigation in split windows
vim.api.nvim_set_keymap("n", "<C-j>", "<C-w><C-j>", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", "<C-k>", "<C-w><C-k>", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", "<C-l>", "<C-w><C-l>", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", "<C-h>", "<C-w><C-h>", { noremap = true, silent = true })

-- Tab navigation
vim.api.nvim_set_keymap("n", "<M-l>", "gt", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", "<M-h>", "gT", { noremap = true, silent = true })

-- Quickfix list navigation
vim.api.nvim_set_keymap("n", "]q", ":cnext<CR>", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", "[q", ":cprevious<CR>", { noremap = true, silent = true })

-- Map yanking to PRIMARY and CLIPBOARD registers PRIMARY (*) mnemonic: Star is
-- Select (for copy-on-select) CLIPBOARD (+) mnemonic: CTRL PLUS C (for the
-- common keybind)
vim.api.nvim_set_keymap("", "<Leader>y", '"*y', { noremap = true, silent = false })
vim.api.nvim_set_keymap("", "<Leader>p", '"*p', { noremap = true, silent = false })
vim.api.nvim_set_keymap("", "<Leader>Y", '"+y', { noremap = true, silent = false })
vim.api.nvim_set_keymap("", "<Leader>P", '"+p', { noremap = true, silent = false })

-- Terminal
vim.api.nvim_set_keymap("t", "<Esc>", "<C-\\><C-n>", { noremap = true, silent = false })
vim.api.nvim_set_keymap("t", "<C-[>", "<C-\\><C-n>", { noremap = true, silent = false })

-- Search for visually selected text using //
vim.api.nvim_set_keymap("v", "//", 'y/\\V<C-R>=escape(@","/\")<CR><CR>', { noremap = true, silent = false })
