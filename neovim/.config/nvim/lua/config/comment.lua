-- # Comments
-- Also use CTRL + / in insert mode to toggle comments

local function toggle_comment_now()
  local mode = vim.api.nvim_get_mode().mode
  local is_insert = mode:sub(1, 1) == 'i'
  local is_visual = mode == 'v' or mode == 'V' or mode == '\22'

  local cs = vim.bo.commentstring
  if not cs or cs == '' then
    cs = '# %s'
  end

  local prefix, suffix = cs:match('^(.*)%%s(.*)$')
  prefix = vim.trim(prefix or '#')
  suffix = vim.trim(suffix or '')

  local start_line, end_line = vim.fn.line('.'), vim.fn.line('.')
  if is_visual then
    start_line, end_line = vim.fn.line('v'), vim.fn.line('.')
    if start_line > end_line then
      start_line, end_line = end_line, start_line
    end
  end

  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line_before = vim.api.nvim_get_current_line()

  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

  -- Decide whether to uncomment or comment:
  -- Non-empty lines must all be commented; if every line is blank, comment it.
  local non_empty = 0
  local all_commented = true
  for _, l in ipairs(lines) do
    if l:match('%S') then
      non_empty = non_empty + 1
      if not l:match('^%s*' .. vim.pesc(prefix) .. '%s?') then
        all_commented = false
        break
      end
    end
  end
  if non_empty == 0 then
    all_commented = false
  end

  for i, l in ipairs(lines) do
    if all_commented then
      if l:match('%S') then
        lines[i] = l:gsub('^(%s*)' .. vim.pesc(prefix) .. '%s?', '%1', 1)
        if suffix ~= '' then
          lines[i] = lines[i]:gsub('%s*' .. vim.pesc(suffix) .. '$', '', 1)
        end
      end
    else
      local indent, rest = l:match('^(%s*)(.*)$')
      if rest == '' then
        -- Empty/whitespace-only line: insert comment prefix so you can type right after it
        lines[i] = indent .. prefix .. ' '
      else
        lines[i] = indent .. prefix .. ' ' .. rest .. (suffix ~= '' and (' ' .. suffix) or '')
      end
    end
  end

  vim.api.nvim_buf_set_lines(0, start_line - 1, end_line, false, lines)

  if is_visual then
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)
    return
  end

  local line_after = vim.api.nvim_get_current_line()
  local diff = #line_after - #line_before
  if vim.bo.filetype == 'html' then
    if diff < 0 then
      diff = diff + 4
    else
      diff = diff - 4
    end
  end

  local new_col
  if line_before:match('^%s*$') and not all_commented then
    -- Put cursor right after "# "
    new_col = #line_after
  else
    new_col = math.max(0, math.min(col + diff, #line_after))
  end

  vim.api.nvim_win_set_cursor(0, { row, new_col })

  if is_insert then
    -- In Neovim, cursor at end of line in insert mode needs `A`/append semantics
    vim.schedule(function()
      if vim.api.nvim_get_mode().mode:sub(1, 1) ~= 'i' then
        vim.cmd('startinsert!')
      end
    end)
  end
end

vim.keymap.set({ 'n', 'i', 'x' }, '<C-/>', toggle_comment_now, { desc = 'Toggle comment' })

