local preview_layout = {
  layout = {
    box = 'vertical',
    backdrop = false,
    row = -1,
    width = 0,
    height = 0.5,
    border = 'top',
    wo = {
      winhighlight = 'NormalFloat:NormalFloat,FloatBorder:WinSeparator,FloatTitle:FloatTitle',
    },
    title = ' {title} {live} {flags}',
    title_pos = 'left',
    { win = 'input', height = 1, border = 'none' },
    {
      box = 'horizontal',
      { win = 'list', border = 'none' },
      {
        win = 'preview',
        title = '{preview}',
        width = 0.4,
        border = 'left',
        wo = {
          winhighlight = 'NormalFloat:NormalFloat,FloatBorder:WinSeparator,FloatTitle:FloatTitle',
        },
      },
    },
  },
}

local list_layout = {
  layout = {
    box = 'vertical',
    backdrop = false,
    row = -1,
    width = 0,
    height = 8,
    border = 'top',
    wo = {
      winhighlight = 'NormalFloat:NormalFloat,FloatBorder:WinSeparator,FloatTitle:FloatTitle',
    },
    title = ' {title} {live} {flags}',
    title_pos = 'left',
    { win = 'input', height = 1, border = 'none' },
    { win = 'list', height = 0, border = 'none' },
  },
}

local function is_git_repo()
  vim.fn.system({ 'git', '-C', vim.fn.getcwd(), 'rev-parse', '--is-inside-work-tree' })
  return vim.v.shell_error == 0
end

return {
  {
    'folke/snacks.nvim',
    priority = 1000,
    lazy = false,
    keys = {
      {
        '<C-p>',
        function()
          require('real-icons.integrations.snacks_picker').setup()
          Snacks.picker.files({ hidden = true, layout = preview_layout })
        end,
      },
      {
        '<C-f>',
        function()
          require('real-icons.integrations.snacks_picker').setup()
          -- Use git grep as it's significantly faster than ripgrep for large projects,
          -- with fallback to ripgrep if not in a git repo
          if is_git_repo() then
            Snacks.picker.git_grep({
              untracked = true,
              ignorecase = true,
              cmd_args = { '-F' }, -- disable regex
              layout = preview_layout,
            })
            return
          end

          Snacks.picker.grep({ hidden = true, regex = false, layout = preview_layout })
        end,
      },
      {
        'z=',
        function()
          Snacks.picker.spelling({ layout = list_layout })
        end,
      },
    },
    config = function(_, opts)
      -- Rex supports Kitty graphics without Unicode placeholders: https://github.com/folke/snacks.nvim/issues/3008
      table.insert(require('snacks.image.terminal').envs(), 1, {
        name = 'rex',
        terminal = 'rex',
        env = { TERM_PROGRAM = '^[Rr]ex$' },
        supported = true,
        placeholders = false,
      })
      require('snacks').setup(opts)

      local group = vim.api.nvim_create_augroup('snacks-image-reattach', { clear = true })
      vim.api.nvim_create_autocmd('BufWinEnter', {
        group = group,
        pattern = '*.' .. table.concat(Snacks.image.config.formats, ',*.'),
        callback = function(event)
          if not vim.startswith(event.match, 'minifiles://') then
            Snacks.image.buf.attach(event.buf)
          end
        end,
      })

      -- mini.files measures the buffer immediately after this event.
      vim.api.nvim_create_autocmd('User', {
        group = group,
        pattern = 'MiniFilesBufferUpdate',
        callback = function(event)
          local buf = event.data.buf_id
          local src = vim.api.nvim_buf_get_name(buf):match('^minifiles://%d+/(.+)$')
          if src and Snacks.image.supports(src) and vim.fn.isdirectory(src) == 0 then
            vim.b[buf].image_src = src
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn['repeat']({ '' }, vim.o.lines))
            vim.bo[buf].modified = false
          end
        end,
      })

      -- mini.files reuses the preview window without triggering BufWinLeave.
      vim.api.nvim_create_autocmd('User', {
        group = group,
        pattern = 'MiniFilesWindowUpdate',
        callback = function(event)
          local win, buf = event.data.win_id, event.data.buf_id
          local previous = vim.w[win].image_buf
          if previous == buf then
            return
          end
          if previous then
            Snacks.image.placement.clean(previous)
            vim.w[win].image_buf = nil
          end

          local src = vim.b[buf].image_src
          if not src then
            return
          end
          vim.w[win].image_buf = buf
          local preview = Snacks.image.placement.new(buf, src, { inline = true, auto_resize = true })

          -- Snacks counts the tabline twice for editor-relative windows in Rex.
          function preview:render_fallback(state)
            local row, col = unpack(vim.api.nvim_win_get_position(win))
            Snacks.image.terminal.set_cursor({ row + 2, col + 1 })
            Snacks.image.terminal.request({
              a = 'p', i = self.img.id, p = self.id, C = 1, c = state.loc.width, r = state.loc.height,
            })
          end
        end,
      })
    end,
    opts = {
      lazygit = {
        enabled = true,
        configure = false,
        win = {
          height = 0.99,
          width = 0.99,
        },
      },
      bigfile = {
        enabled = true,
        notify = false,
        size = 1024 * 300, -- 300kB
      },
      image = {},
      picker = {
        prompt = ' ',
        sources = {
          select = {
            layout = list_layout,
          },
        },
        limit_live = 1000,
        matcher = {
          fuzzy = true,
          smartcase = true,
          frecency = true,
        },
        win = {
          input = {
            keys = {
              ['<Esc>'] = { 'close', mode = { 'n', 'i' } },
              ['<S-Tab>'] = { 'select_and_prev', mode = { 'i', 'n' } },
              ['<Tab>'] = { 'select_and_next', mode = { 'i', 'n' } },
            },
          },
        },
        formatters = {
          file = {
            truncate = 90, -- default is 60
          },
        },
      },
      input = {
        icon = '',
        win = {
          title_pos = 'left',
          relative = 'cursor',
          row = 1,
          wo = {
            winhighlight = 'NormalFloat:NormalFloat,FloatBorder:FloatBorder,FloatTitle:FloatTitle',
          },
          keys = {
            i_esc = { '<esc>', { 'cmp_close', 'cancel' }, mode = 'i', expr = true },
          },
        },
      },
    },
  },
}
