 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#{{bg}}',
    base01 = '#{{surface}}',
    base02 = '#{{raised}}',
    base03 = '#{{dim}}',
    base04 = '#{{dim}}',
    base05 = '#{{text}}',
    base06 = '#{{text}}',
    base07 = '#{{text}}',
    base08 = '#{{accent3}}',
    base09 = '#{{accent2}}',
    base0A = '#{{accent2}}',
    base0B = '#{{accent}}',
    base0C = '#{{accent3}}',
    base0D = '#{{accent}}',
    base0E = '#{{accent2}}',
    base0F = '#{{text}}',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  for _, g in ipairs({ 'Normal', 'NormalNC', 'SignColumn', 'EndOfBuffer', 'LineNr', 'FoldColumn' }) do
    local cur = vim.api.nvim_get_hl(0, { name = g, link = false })
    cur.bg, cur.ctermbg = nil, nil
    hi(g, cur)
  end
  hi('CursorLine',   { bg = '#{{surface}}' })
  hi('CursorLineNr', { fg = '#{{accent}}', bold = true })
  for _, g in ipairs({ 'LineNr', 'LineNrAbove', 'LineNrBelow' }) do hi(g, { fg = '#{{line}}' }) end
  hi('SnacksIndent',      { fg = '#{{raised}}' })
  hi('SnacksIndentScope', { fg = '#{{accent}}' })
  hi('Comment',      { fg = '#{{dim}}', italic = true })
  hi('WinSeparator', { fg = '#{{line}}' })
  hi('FloatBorder',  { fg = '#{{accent}}' })
  hi('NormalFloat',  { fg = '#{{text}}', bg = '#{{surface}}' })
  hi('Visual',       { bg = '#{{accent_soft}}' })
  for _, g in ipairs({ 'Error', 'ErrorMsg', 'DiagnosticError', 'DiagnosticSignError', 'DiagnosticVirtualTextError' }) do hi(g, { fg = '#{{alert}}' }) end
  hi('String',       { fg = '#{{ok}}' })

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#{{text}}',          bg = '#{{bg}}' })
  hi('TelescopeBorder',         { fg = '#{{dim}}',             bg = '#{{bg}}' })
  hi('TelescopePromptNormal',   { fg = '#{{text}}',          bg = '#{{bg}}' })
  hi('TelescopePromptBorder',   { fg = '#{{dim}}',             bg = '#{{bg}}' })
  hi('TelescopePromptPrefix',   { fg = '#{{accent}}',             bg = '#{{bg}}' })
  hi('TelescopePromptCounter',  { fg = '#{{dim}}',  bg = '#{{bg}}' })
  hi('TelescopePromptTitle',    { fg = '#{{bg}}',             bg = '#{{accent}}' })
  hi('TelescopePreviewTitle',   { fg = '#{{bg}}',             bg = '#{{accent2}}' })
  hi('TelescopeResultsTitle',   { fg = '#{{bg}}',             bg = '#{{accent3}}' })
  hi('TelescopeSelection',      { fg = '#{{text}}',          bg = '#{{raised}}' })
  hi('TelescopeSelectionCaret', { fg = '#{{accent}}',             bg = '#{{raised}}' })
  hi('TelescopeMatching',       { fg = '#{{accent}}',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#{{text}}',          bg = '#{{bg}}' })
  hi('MiniPickBorder',         { fg = '#{{dim}}',             bg = '#{{bg}}' })
  hi('MiniPickPrompt',   { fg = '#{{text}}',          bg = '#{{bg}}' })
  hi('MiniPickPromptPrefix',   { fg = '#{{accent}}',             bg = '#{{bg}}' })
  hi('MiniPickBorderText',    { fg = '#{{bg}}',             bg = '#{{accent}}' })
  hi('MiniPickMatchCurrent',      { fg = '#{{text}}',          bg = '#{{raised}}' })
  hi('MiniPickPromptCaret', { fg = '#{{accent}}',             bg = '#{{raised}}' })
  hi('MiniPickMatchRanges',       { fg = '#{{accent}}',             bold = true })
end

local function bars()
  local hi = function(g, o) vim.api.nvim_set_hl(0, g, o) end
  for state, c in pairs({ Current = { '#{{accent}}', '#{{raised}}' }, Visible = { '#{{text}}', '#{{surface}}' }, Inactive = { '#{{dim}}', '#{{surface}}' } }) do
    for _, part in ipairs({ '', 'Index', 'Number', 'Mod', 'Sign', 'SignRight', 'Icon', 'Btn', 'ModBtn', 'PinBtn', 'Pin', 'Target' }) do
      hi('Buffer' .. state .. part, { fg = c[1], bg = c[2], bold = state == 'Current' })
    end
  end
  hi('BufferTabpageFill', { fg = '#{{line}}', bg = 'NONE' })
  hi('TabLineFill', { fg = '#{{line}}', bg = 'NONE' })
  if not package.loaded['lualine'] then return end
  local mode = function(c)
    return { a = { fg = '#{{on_accent}}', bg = c, gui = 'bold' }, b = { fg = '#{{text}}', bg = '#{{raised}}' }, c = { fg = '#{{dim}}', bg = 'NONE' } }
  end
  local lualine = require('lualine')
  local config = lualine.get_config()
  config.options.theme = {
    normal = mode('#{{accent}}'), insert = mode('#{{accent2}}'), visual = mode('#{{accent3}}'),
    replace = mode('#{{alert}}'), command = mode('#{{accent2}}'), inactive = mode('#{{dim}}'),
  }
  lualine.setup(config)
end
vim.api.nvim_create_autocmd({ 'User', 'BufWinEnter' }, {
  group = vim.api.nvim_create_augroup('fosforo_bars', { clear = true }),
  callback = function(e)
    if e.event == 'BufWinEnter' or e.match == 'VeryLazy' then vim.schedule(bars) end
  end,
})

-- Register a signal handler for SIGUSR1 (matugen updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
    vim.api.nvim_exec_autocmds('BufWinEnter', { group = 'fosforo_bars' })
  end)
)

return M
