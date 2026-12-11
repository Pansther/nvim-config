-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit Insert Mode" })
vim.keymap.set("i", "kj", "<Esc>", { desc = "Exit Insert Mode" })
vim.keymap.set("i", "<C-z>", "<C-o>u", { desc = "Undo in insert mode" })
vim.keymap.set("i", "<C-y>", "<C-o><C-r>", { desc = "Redo in insert mode" })
vim.keymap.set("i", "<C-h>", "<C-o>b", { desc = "Move cursor left by word" })
vim.keymap.set("i", "<C-l>", "<C-o>w", { desc = "Move cursor right by word" })

vim.keymap.set("v", "<C-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
vim.keymap.set("v", "<C-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

vim.keymap.set("v", "<leader>y", '"+y', { desc = "Yank to system clipboard" })
vim.keymap.set("n", "<leader>p", '"+p', { desc = "Paste from system clipboard" })
vim.keymap.set("i", "<C-v>", "<C-r>0", { desc = "Paste latest yank" })

vim.keymap.set("n", "K", function()
  if vim.lsp.get_clients() then
    vim.lsp.buf.hover()
  else
    vim.diagnostic.open_float({})
  end
end, { desc = "LSP/Diagnostic Hover/Float" })

vim.keymap.set("n", "<leader>cu", function()
  vim.lsp.buf.code_action({
    apply = true,
    context = { only = { "source.removeUnused.ts" }, diagnostics = {} },
  })
end, { desc = "Remove Unused Imports" })

vim.keymap.set("n", "<leader>r", ":source $MYVIMRC<CR>:lua print('Config Reloaded!')<CR>", { desc = "Reload Config" })

vim.keymap.set("n", "<leader>cv", function()
  vim.fn.system("code .")
  vim.notify("Opening VS Code in the current directory...", vim.log.levels.INFO, { title = "VS Code" })
end, { desc = "Open VS Code" })

vim.keymap.set("n", "<leader>f/", function()
  local root = LazyVim.root()
  local selectionTick

  local function openGrep(picker, opts)
    picker:close()
    vim.schedule(function()
      Snacks.picker.grep(opts)
    end)
  end

  local function grepTypedFolder(picker)
    local folder = vim.trim(picker.input:get()):gsub("/+$", "")
    if folder == "" then
      return
    end

    local escaped = folder:gsub("[\\%[%]{}*?]", "\\%0")
    local glob = escaped:find("/", 1, true) and ("/" .. escaped:gsub("^%./", "") .. "/**")
      or ("**/" .. escaped .. "/**")
    openGrep(picker, { cwd = root, glob = glob })
  end

  local actions = { grep_folder_name = grepTypedFolder }
  for _, name in ipairs({
    "list_down",
    "list_up",
    "list_top",
    "list_bottom",
    "list_scroll_down",
    "list_scroll_up",
    "select_and_next",
    "select_and_prev",
  }) do
    actions[name] = function(picker)
      Snacks.picker.actions[name](picker)
      if picker:current({ resolve = false }) then
        selectionTick = vim.api.nvim_buf_get_changedtick(picker.input.win.buf)
      end
    end
  end

  Snacks.picker.pick({
    title = "Grep in Folder  |  Type a name or move to a folder, then press Enter",
    cwd = root,
    finder = "proc",
    cmd = "fd",
    args = { "--type", "d", "--color", "never", "--exclude", ".git", "--print0", "--strip-cwd-prefix" },
    sep = "\0",
    format = "text",
    layout = { preset = "select" },
    show_empty = true,
    confirm = function(picker, item)
      local tick = vim.api.nvim_buf_get_changedtick(picker.input.win.buf)
      local listFocused = vim.api.nvim_get_current_win() == picker.list.win.win
      if vim.trim(picker.input:get()) ~= "" and selectionTick ~= tick and not listFocused then
        grepTypedFolder(picker)
      elseif item then
        openGrep(picker, { cwd = vim.fs.joinpath(root, item.text) })
      end
    end,
    actions = actions,
    win = {
      input = {
        keys = {
          ["<c-g>"] = { "grep_folder_name", mode = { "i", "n" }, desc = "Grep by typed folder name" },
        },
      },
      list = {
        keys = {
          ["<c-g>"] = { "grep_folder_name", desc = "Grep by typed folder name" },
        },
      },
    },
  })
end, { desc = "Grep in Folder" })

if vim.fn.has("nvim-0.13") == 1 then
  local multicursor_ns = vim.api.nvim_create_namespace("nvim.multicursor")
  local clear_cursors = ("<Cmd>lua vim.api.nvim_buf_clear_namespace(0, %d, 0, -1)<CR>"):format(multicursor_ns)

  for _, mode in ipairs({ "n", "x", "i", "s" }) do
    local previous_escape = vim.fn.maparg("<Esc>", mode, false, true).callback
    vim.keymap.set(mode, "<Esc>", function()
      local escape = previous_escape and previous_escape() or "<Esc>"
      if #vim.api.nvim_buf_get_extmarks(0, multicursor_ns, 0, -1, { limit = 1 }) > 0 then
        return escape .. clear_cursors
      end
      return escape
    end, { expr = true, desc = "Escape and clear multicursors" })
  end
end
