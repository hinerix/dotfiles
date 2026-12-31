-- cache init.lua
vim.loader.enable()

-- https://zenn.dev/vim_jp/articles/c96e9b1bdb9241
vim.env.XDG_STATE_HOME = '/tmp'

-- share clipboard with OS
vim.opt.clipboard:append('unnamedplus', 'unnamed')

-- use 2-spaces indent
local tabwith = 2
vim.opt.tabstop = tabwith
vim.opt.shiftwidth = tabwith
vim.opt.softtabstop = tabwith
vim.opt.breakindent = true
vim.opt.shiftround = true
vim.opt.expandtab = true

-- invisible chars
vim.opt.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

-- wrap lines
vim.opt.wrap = true
vim.opt.showbreak = '↪'

-- disable mode display on cmdline
vim.opt.showmode = false

-- true color
vim.opt.termguicolors = true

-- search
vim.opt.wrapscan = true
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- highlight cursor line
vim.opt.cursorline = true

-- split windows
vim.opt.splitright = true
vim.opt.splitbelow = true

-- disable swapfile
vim.opt.swapfile = false

-- undo history
vim.opt.undofile = true
vim.opt.undodir = vim.env.XDG_STATE_HOME .. '/nvim/undo'

-- signcolumn
vim.opt.signcolumn = 'yes'

-- shows the effects of :s, :smagic etc...
vim.opt.inccommand = 'split'

-- scroll offset as 3 lines
vim.opt.scrolloff = 3

local U = require('config.utils')

-- augroup for this config file
local augroup = vim.api.nvim_create_augroup('init.lua', {})

-- wrapper function to use internal augroup
local function create_autocmd(event, opts)
  vim.api.nvim_create_autocmd(
    event,
    vim.tbl_extend('force', {
      group = augroup,
    }, opts)
  )
end

local add = vim.pack.add
add({ 'https://github.com/nvim-mini/mini.nvim' })

local misc = require('mini.misc')

local now = function(f) misc.safely('now', f) end
local later = function(f) misc.safely('later', f) end

now(function()
  add({ 'https://github.com/catppuccin/nvim' })
  local catppuccin = require('catppuccin')
  -- 環境変数 NVIM_TRANSPARENT が "1" かどうかを判定（true または false になる）
  local is_transparent = os.getenv("NVIM_TRANSPARENT") == "1"
  catppuccin.setup({
    -- 環境変数の判定結果を transparent_background に渡す
    transparent_background = is_transparent,
    integrations = {
      mini = {
        enabled = true,
        indentscope_color = 'sky',
      },
    },
    no_italic = true,
    no_underline = true,
  })
  vim.cmd.colorscheme('catppuccin-latte')
end)

now(function()
  require('config.commands')
end)

later(function()
  require('config.keymaps')
end)

now(function()
  require('mini.icons').setup()
end)

later(function()
  add({ 'https://github.com/vim-jp/vimdoc-ja' })
  vim.opt.helplang:prepend('ja')
end)

now(function()
  require('mini.statusline').setup()
  vim.opt.laststatus = 3
end)

now(function()
  misc.setup_restore_cursor()
  vim.api.nvim_create_user_command('Zoom', function()
    misc.zoom(0, {})
  end, { desc = 'Zoom current buffer' })
  vim.keymap.set('n', 'mz', '<cmd>Zoom<cr>', { desc = 'Zoom current buffer' })
end)

now(function()
  require('mini.notify').setup({
    lsp_progress = {
      enable = false,
    },
  })
  vim.notify = require('mini.notify').make_notify()
  vim.api.nvim_create_user_command('NotifyHistory', function()
    MiniNotify.show_history()
  end, { desc = 'Show notify history' })
end)

later(function()
  local hipatterns = require('mini.hipatterns')
  local hi_words = require('mini.extra').gen_highlighter.words
  hipatterns.setup({
    highlighters = {
      -- Highlight standalone 'FIXME', 'HACK', 'TODO','WIP', 'NOTE'
      fixme = hi_words({ 'FIXME', 'Fixme', 'fixme' }, 'MiniHipatternsFixme'),
      hack = hi_words({ 'HACK', 'Hack', 'hack' }, 'MiniHipatternsHack'),
      todo = hi_words({ 'TODO', 'Todo', 'todo' }, 'MiniHipatternsTodo'),
      wip = hi_words({ 'WIP', 'Wip', 'wip' }, 'MiniHipatternsTodo'),
      note = hi_words({ 'NOTE', 'Note', 'note' }, 'MiniHipatternsNote'),
      -- Highlight hex color strings (`#rrggbb`) using that color
      hex_color = hipatterns.gen_highlighter.hex_color(),
    },
  })
end)

later(function()
  require('mini.cursorword').setup()
end)

later(function()
  require('mini.indentscope').setup()
end)

later(function()
  require('mini.trailspace').setup()
  vim.api.nvim_create_user_command(
    'Trim',
    function()
      MiniTrailspace.trim()
      MiniTrailspace.trim_last_lines()
    end,
    { desc = 'Trim trailing space and last blank lines' }
  )
end)

now(function()
  require('mini.sessions').setup()

  local function get_sessions(lead)
    -- ref: https://qiita.com/delphinus/items/2c993527df40c9ebaea7
    return vim
        .iter(vim.fs.dir(MiniSessions.config.directory))
        :map(function(v)
          local name = vim.fs.basename(v)
          return vim.startswith(name, lead) and name or nil
        end)
        :totable()
  end
  vim.api.nvim_create_user_command('SessionWrite', function(arg)
    local session_name = U.blank(arg.args) and vim.v.this_session or arg.args
    if U.blank(session_name) then
      vim.notify('No session name specified', vim.log.levels.WARN)
      return
    end
    vim.cmd('%argdelete')
    MiniSessions.write(session_name)
  end, { desc = 'Write session', nargs = '?', complete = get_sessions })

  vim.api.nvim_create_user_command('SessionDelete', function(arg)
    MiniSessions.select('delete', { force = arg.bang })
  end, { desc = 'Delete session', bang = true })

  vim.api.nvim_create_user_command('SessionLoad', function()
    MiniSessions.select('read', { verbose = true })
  end, { desc = 'Load session' })

  vim.api.nvim_create_user_command('SessionEscape', function()
    vim.v.this_session = ''
  end, { desc = 'Escape session' })

  vim.api.nvim_create_user_command('SessionReveal', function()
    if U.blank(vim.v.this_session) then
      vim.print('No session')
      return
    end
    vim.print(vim.fs.basename(vim.v.this_session))
  end, { desc = 'Reveal session' })
end)

now(function()
  require('mini.starter').setup()
end)

later(function()
  require('mini.pairs').setup()
end)

later(function()
  require('mini.surround').setup()
end)

later(function()
  local gen_ai_spec = require('mini.extra').gen_ai_spec
  require('mini.ai').setup({
    custom_textobjects = {
      B = gen_ai_spec.buffer(),
      D = gen_ai_spec.diagnostic(),
      I = gen_ai_spec.indent(),
      L = gen_ai_spec.line(),
      N = gen_ai_spec.number(),
      J = { { '()%d%d%d%d%-%d%d%-%d%d()', '()%d%d%d%d%/%d%d%/%d%d()' } },
    }
  })
end)

later(function()
  local function mode_nx(keys)
    return { mode = 'n', keys = keys }, { mode = 'x', keys = keys }
  end
  local clue = require('mini.clue')
  clue.setup({
    triggers = {
      -- space triggers
      mode_nx('<space>'),

      -- Built-in completion
      { mode = 'i', keys = '<c-x>' },

      -- 'g' key
      mode_nx('g'),

      -- 'm' key
      { mode = 'n', keys = 'm' },

      -- Marks
      mode_nx("'"),
      mode_nx('`'),

      -- Registers
      mode_nx('"'),
      { mode = 'i', keys = '<c-r>' },
      { mode = 'c', keys = '<c-r>' },

      -- Window commands
      { mode = 'n', keys = '<c-w>' },

      -- bracketed commands
      { mode = 'n', keys = '[' },
      { mode = 'n', keys = ']' },

      -- 'z' key
      mode_nx('z'),

      -- surround
      mode_nx('s'),

      -- text obect
      { mode = 'x', keys = 'i' },
      { mode = 'x', keys = 'a' },
      { mode = 'o', keys = 'i' },
      { mode = 'o', keys = 'a' },
    },
    clues = {
      clue.gen_clues.builtin_completion(),
      clue.gen_clues.g(),
      clue.gen_clues.marks(),
      clue.gen_clues.registers({ show_contents = true }),
      clue.gen_clues.windows({ submode_resize = true, submode_move = true }),
      clue.gen_clues.z(),
      { mode = 'n', keys = 'mm', desc = '+mini.map' },
      { mode = 'n', keys = '<space>b', desc = '+buffer'},
      { mode = 'n', keys = '<space>f', desc = '+mini.pick'},
      { mode = 'n', keys = '<space>g', desc = '+mini.git'},
      { mode = 'n', keys = '<space>s', desc = '+sqls'},
    },
  })
end)

later(function()
  require('mini.fuzzy').setup()
  require('mini.completion').setup({
    lsp_completion = {
      process_items = MiniFuzzy.process_lsp_items,
    },
  })
  require('mini.snippets').setup({
    mappings = {
      expand = '<m-j>',
      jump_prev = '<c-k>',
    },
  })
  -- improve fallback completion
  vim.opt.complete = { '.', 'w', 'k', 'b', 'u' }
  vim.opt.completeopt:append('fuzzy')

  -- define keycodes
  local keys = {
    cn = vim.keycode('<c-n>'),
    cp = vim.keycode('<c-p>'),
    ct = vim.keycode('<c-t>'),
    cd = vim.keycode('<c-d>'),
    cr = vim.keycode('<cr>'),
    cy = vim.keycode('<c-y>'),
  }

  -- select by <tab>/<s-tab>
  vim.keymap.set('i', '<tab>', function()
    -- popup is visible -> next item
    -- popup is NOT visible -> add indent
    return vim.bool_fn.pumvisible() and keys.cn or keys.ct
  end, { expr = true, desc = 'Select next item if popup is visible' })
  vim.keymap.set('i', '<s-tab>', function()
    -- popup is visible -> previous item
    -- popup is NOT visible -> remove indent
    return vim.bool_fn.pumvisible() and keys.cp or keys.cd
  end, { expr = true, desc = 'Select previous item if popup is visible' })

  -- complete by <cr>
  vim.keymap.set('i', '<cr>', function()
    if not vim.bool_fn.pumvisible() then
      -- popup is NOT visible -> insert newline
      return require('mini.pairs').cr()
    end
    local item_selected = vim.fn.complete_info()['selected'] ~= -1
    if item_selected then
      -- popup is visible and item is selected -> complete item
      return keys.cy
    end
    -- popup is visible but item is NOT selected -> hide popup and insert newline
    return keys.cy .. keys.cr
  end, { expr = true, desc = 'Complete current item if item is selected' })
end)

now(function()
  add({ 'https://github.com/neovim/nvim-lspconfig' })
  require('config.lsp')
end)

later(function()
  require('mini.tabline').setup()

  local latte = {
    base = '#eff1f5',
    mantle = '#e6e9ef',
    surface0 = '#ccd0da',
    text = '#4c4f69',
    subtext1 = '#5c5f77',
    subtext0 = '#6c6f85',
    overlay1 = '#8c8fa1',
    blue = '#1e66f5',
    peach = '#fe640b',
  }

  -- 現在開いているバッファ
  vim.api.nvim_set_hl(0, 'MiniTablineCurrent', { fg = latte.text, bg = latte.base, bold = true })
  vim.api.nvim_set_hl(0, 'MiniTablineModifiedCurrent', { fg = latte.peach, bg = latte.base, bold = true })

  -- 別ウィンドウで開いているバッファ
  vim.api.nvim_set_hl(0, 'MiniTablineVisible', { fg = latte.subtext1, bg = latte.surface0 })
  vim.api.nvim_set_hl(0, 'MiniTablineModifiedVisible', { fg = latte.peach, bg = latte.surface0 })

  -- バックグラウンドにあるバッファ
  vim.api.nvim_set_hl(0, 'MiniTablineHidden', { fg = latte.subtext0, bg = latte.mantle })
  vim.api.nvim_set_hl(0, 'MiniTablineModifiedHidden', { fg = latte.peach, bg = latte.mantle })

  -- タブラインの余白・切り詰め表示・タブページ表示
  vim.api.nvim_set_hl(0, 'MiniTablineFill', { bg = latte.mantle })
  vim.api.nvim_set_hl(0, 'MiniTablineTrunc', { fg = latte.overlay1, bg = latte.mantle })
  vim.api.nvim_set_hl(0, 'MiniTablineTabpagesection', { fg = latte.blue, bg = latte.surface0, bold = true })
end)

later(function()
  require('mini.bufremove').setup()

  vim.api.nvim_create_user_command( 'Bufdelete', function(opts)
      MiniBufremove.delete(0, opts.bang)
    end, { desc = 'Remove buffer', bang = true }
  )
  vim.keymap.set('n', '<space>bd', '<Cmd>Bufdelete<CR>', { desc = 'Delete current buffer' })
  vim.keymap.set('n', '<space>bD', '<Cmd>Bufdelete!<CR>', { desc = 'Force delete current buffer' })
end)

now(function()
  require('mini.files').setup()

  vim.api.nvim_create_user_command(
    'Files',
    function()
      MiniFiles.open()
    end,
    { desc = 'Open file exproler' }
  )
  vim.keymap.set('n', '<space>e', '<cmd>Files<cr>', { desc = 'Open file exproler' })
end)

later(function()
  require('mini.pick').setup()

  vim.ui.select = MiniPick.ui_select

  vim.keymap.set('n', '<space>ff', function()
    MiniPick.builtin.files({ tool = 'rg' })
  end, { desc = 'mini.pick.files' })

  vim.keymap.set('n', '<space>fb', function()
    local wipeout_cur = function()
      vim.api.nvim_buf_delete(MiniPick.get_picker_matches().current.bufnr, {})
    end
    local buffer_mappings = { wipeout = { char = '<c-d>', func = wipeout_cur } }
    MiniPick.builtin.buffers({ include_current = false }, { mappings = buffer_mappings })
  end, { desc = 'mini.pick.buffers' })

  vim.keymap.set('n', '<space>fg', function()
    MiniPick.builtin.grep({ tool = 'rg' })
  end, { desc = 'mini.pick.grep' })

  require('mini.visits').setup()
  vim.keymap.set('n', '<space>fh', function()
    require('mini.extra').pickers.visit_paths()
  end, { desc = 'mini.extra.visit_paths' })

  vim.keymap.set('c', 'h', function()
    if vim.fn.getcmdtype() .. vim.fn.getcmdline() == ':h' then
      return '<c-u>Pick help<cr>'
    end
    return 'h'
  end, { expr = true, desc = 'mini.pick.help' })
end)

later(function()
  require('mini.diff').setup({
    view = {
      signs = { add = '+', change = '~', delete = '-' },
    },
  })
end)

later(function()
  require('mini.git').setup()

  vim.keymap.set({ 'n', 'x' }, '<space>gs', MiniGit.show_at_cursor, { desc = 'Show at cursor' })
end)

later(function()
  require('mini.operators').setup({
    replace = { prefix = 'R' },
    exchange = { prefix = 'g/' },
  })

  vim.keymap.set('n', 'RR', 'R', { desc = 'Replace mode' })
end)

later(function()
  require('mini.jump2d').setup({
    allowed_lines = {
      blank = false,
      cursor_at = false,
    },
    mappings = {
      start_jumping = '<m-cr>',
    },
  })
end)

later(function()
  local animate = require('mini.animate')
  animate.setup({
    cursor = {
      -- Animate for 100 milliseconds with linear easing
      timing = animate.gen_timing.linear({ duration = 100, unit = 'total' }),
    },
    scroll = {
      -- Animate for 150 milliseconds with linear easing
      timing = animate.gen_timing.linear({ duration = 150, unit = 'total' }),
    }
  })
end)

later(function()
  local map = require('mini.map')
  map.setup({
    integrations = {
      map.gen_integration.builtin_search(),
      map.gen_integration.diff(),
      map.gen_integration.diagnostic(),
    },
    symbols = {
      scroll_line = '▶',
    }
  })
  vim.keymap.set('n', 'mmf', MiniMap.toggle_focus, { desc = 'MiniMap.toggle_focus' })
  vim.keymap.set('n', 'mms', MiniMap.toggle_side, { desc = 'MiniMap.toggle_side' })
  vim.keymap.set('n', 'mmt', MiniMap.toggle, { desc = 'MiniMap.toggle' })
  vim.keymap.set('n', 'mmr', MiniMap.refresh, { desc = 'MiniMap.refresh' })
end)

later(function()
  add({ 'https://github.com/akinsho/toggleterm.nvim' })
  require('toggleterm').setup({
    size = function(term)
      if term.direction == 'horizontal' then
        return 15
      elseif term.direction == 'vertical' then
        return vim.o.columns * 0.4
      end
    end,
    float_opts = {
      width = function()
        return math.ceil(vim.o.columns * 0.9)
      end,
      height = function()
        return vim.o.lines - 4
      end,
    },
    open_mapping = [[<c-\>]],
    insert_mappings = false,
    hide_numbers = true,
    shade_terminals = true,
    shading_factor = 2,
    start_in_insert = true,
    persist_size = true,
    direction = 'float',
    close_on_exit = true,
  })

  create_autocmd({ 'TermOpen' }, {
    pattern = 'term://*',
    callback = function()
      vim.keymap.set('t', '<esc><esc>', '<c-\\><c-n>', { desc = 'Easy escape', buffer = true })
      vim.keymap.set('t', '<c-[><c-[>', '<c-\\><c-n>', { desc = 'Easy escape', buffer = true })
      local keys = { 'i', 'a', 'A', 'o', 'O' }
      for _, k in ipairs(keys) do
        vim.keymap.set('n', k, 'I', { desc = 'Enter terminal mode', buffer = true })
      end
    end,
    desc = 'Terminal keymaps',
  })

  -- default 'guicursor' includes 't:block-blinkon500-blinkoff500-TermCursor'
  vim.opt.guicursor:remove('t:block-blinkon500-blinkoff500-TermCursor')
  vim.opt.guicursor:append('t:block-TermCursor')
end)

now(function()
  -- avoid error
  vim.treesitter.start = (function(wrapped)
    return function(bufnr, lang)
      lang = lang or vim.api.nvim_get_option_value('filetype', {})
      pcall(wrapped, bufnr, lang)
    end
  end)(vim.treesitter.start)

  vim.api.nvim_create_autocmd('PackChanged', { callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'nvim-treesitter' and kind == 'update' then
      if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
      vim.cmd('TSUpdate')
    end
  end })

  add({
    {
      src = 'https://github.com/nvim-treesitter/nvim-treesitter',
      version = 'main'
    },
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = augroup,
    callback = function(c)
      local filetype = c.match
      local ok = pcall(vim.treesitter.start, c.buf)
      if ok then
        return
      end

      -- on fail, retry after installing the parser
      local ts = require("nvim-treesitter")
      local lang = vim.treesitter.language.get_lang(filetype)
      if not lang then
        return
      end
      local available_langs = ts.get_available(2)

      if not vim.tbl_contains(available_langs, lang) then
        return
      end

      ts.install({ lang }):await(function(err)
        if err then
          vim.notify(err, vim.log.levels.ERROR, { title = "nvim-treesitter" })
        end
        pcall(vim.treesitter.start, c.buf)
      end)
    end,
  })
end)

later(function()
  add({ 'https://github.com/nanotee/sqls.nvim' })
    vim.keymap.set({ "n", "x" }, "<space>sr", "<Cmd>SqlsExecuteQuery<CR>", { desc = 'Run SQL on the buffer(or selected)' })
    vim.keymap.set("n", "<space>sc", "<Cmd>SqlsSwitchConnection<CR>", { desc = 'Choice a connection' })
    vim.keymap.set("n", "<space>sd", "<Cmd>SqlsSwitchDatabase<CR>", { desc = 'Choice a database' })
    vim.keymap.set("n", "<space>st", "<Cmd>SqlsShowTables<CR>", { desc = 'Show connectioins on current connection' })
end)

later(function()
  add({ 'https://github.com/jidn/vim-dbml' })
end)

now(function()
  local goda_config_dir = vim.fn.stdpath('config') .. '/lua/plugins/goda'
  vim.g['goda_cmp#config_dir'] = goda_config_dir
  vim.g['goda_skk#config_dir'] = goda_config_dir
  vim.g['goda_skk#binary'] = vim.fn.stdpath('cache') .. '/goda-cmp/goda-cmp'

  local goda_plugins = {
    'goda.vim',
    'goda-skk.vim',
    'goda-cmp.vim',
    'goda-cmp-ui-native.vim',
  }
  local build_pending = false
  create_autocmd('PackChanged', {
    callback = function(ev)
      local name, kind = ev.data.spec.name, ev.data.kind
      if vim.tbl_contains(goda_plugins, name) and (kind == 'install' or kind == 'update') and not build_pending then
        build_pending = true
        vim.api.nvim_create_autocmd('SafeState', {
          once = true,
          callback = function()
            build_pending = false
            vim.fn['goda#rebuild']('cmp')
          end,
        })
      end
    end,
  })

  add({
    'https://github.com/Shougo/goda.vim',
    'https://github.com/Shougo/goda-skk.vim',
    'https://github.com/Shougo/goda-cmp.vim',
    'https://github.com/Shougo/goda-cmp-ui-native.vim',
  })

  create_autocmd('BufWritePost', {
    pattern = goda_config_dir .. '/*.go',
    callback = function()
      vim.fn['goda#rebuild']('cmp')
    end,
    desc = 'Rebuild goda binary on Go config save',
  })

  create_autocmd('User', {
    pattern = 'goda-skk-enable-pre',
    callback = function()
      vim.b.minicompletion_disable = true
      vim.b.goda_cmp_prev_config = vim.fn['goda_cmp#get_buffer']()
      vim.fn['goda_cmp#patch_buffer']({ autoComplete = true })
      vim.fn['goda_cmp#enable']()
    end,
  })
  create_autocmd('User', {
    pattern = 'goda-skk-disable-post',
    callback = function()
      vim.b.minicompletion_disable = false
      vim.fn['goda_cmp#set_buffer'](vim.b.goda_cmp_prev_config or {})
    end,
  })

  vim.keymap.set({ 'i', 'c', 't' }, '<C-j>', '<Plug>(goda-skk-enable)', { remap = true })
  vim.keymap.set({ 'n', 'x' }, '<C-j>', '<Plug>(goda-skk-reconvert)', { remap = true })
end)

later(function()
  vim.fn['goda_cmp#enable']()

  vim.api.nvim_set_hl(0, 'GodaSkkStateLatin', { fg = 'NvimDarkBlue', bg = 'NvimLightGrey2', bold = true })
  vim.api.nvim_set_hl(0, 'GodaSkkStateHira', { fg = 'NvimDarkGrey2', bg = 'NvimLightGreen', bold = true })
  vim.api.nvim_set_hl(0, 'GodaSkkStateKata', { fg = 'NvimDarkGrey2', bg = 'NvimLightYellow', bold = true })
  vim.api.nvim_set_hl(0, 'GodaSkkStateHankata', { fg = 'NvimDarkGrey2', bg = 'NvimLightMagenta', bold = true })
  vim.api.nvim_set_hl(0, 'GodaSkkStateZenkaku', { fg = 'NvimDarkGrey2', bg = 'NvimLightBlue', bold = true })
  vim.api.nvim_set_hl(0, 'GodaSkkStateAbbrev', { fg = 'NvimDarkGrey2', bg = 'NvimLightRed', bold = true })

  local mode_labels = {
    hira = 'ひら',
    kata = 'カタ',
    hankata = '半ｶﾀ',
    zenkaku = '全英',
    abbrev = 'abbr',
  }
  vim.fn['goda_skk#state_popup#config']({
    labels = {
      latin = '英字',
      ['input'] = mode_labels,
      ['input:okurinasi'] = mode_labels,
      ['input:okuriari'] = mode_labels,
      ['henkan'] = mode_labels,
      ['escape'] = mode_labels,
    },
    highlights = {
      latin = 'GodaSkkStateLatin',
      hira = 'GodaSkkStateHira',
      kata = 'GodaSkkStateKata',
      hankata = 'GodaSkkStateHankata',
      zenkaku = 'GodaSkkStateZenkaku',
      abbrev = 'GodaSkkStateAbbrev',
    },
    opts = {
      row = 1,
      col = 1,
      noautocmd = true,
    },
  })
  vim.fn['goda_skk#state_popup#enable']()
end)

now(function()
  -- experimental(see: h ui2)
  require('vim._core.ui2').enable({
    enable = true,
    msg = {
      target = 'cmd',
    },
  })
end)
