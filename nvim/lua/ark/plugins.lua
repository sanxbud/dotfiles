-- ~/.config/nvim/lua/ark/plugins.lua
-- Remote server config - Neovim 0.12.x

-----------------------------------------------------------
-- lazy.nvim bootstrap
-----------------------------------------------------------

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local output = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })

  if vim.v.shell_error ~= 0 then
    error("Failed to install lazy.nvim:\n" .. output)
  end
end

vim.opt.rtp:prepend(lazypath)

require("lazy").setup({

  -----------------------------------------------------------
  -- Neo-tree - sidebar
  -----------------------------------------------------------

  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",

    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },

    config = function()
      require("neo-tree").setup({
        close_if_last_window = true,

        sources = {
          "filesystem",
          "buffers",
          "git_status",
        },

        window = {
          width = vim.g.neo_tree_width or 30,
        },

        filesystem = {
          follow_current_file = {
            enabled = true,
          },

          hijack_netrw_behavior = "open_default",
        },

        buffers = {
          follow_current_file = {
            enabled = true,
          },
        },
      })

      -- Remember manually resized Neo-tree width
      vim.api.nvim_create_autocmd("WinResized", {
        callback = function()
          local win = vim.api.nvim_get_current_win()
          local bufname = vim.api.nvim_buf_get_name(0)

          if bufname:match("neo%-tree") then
            vim.g.neo_tree_width =
              vim.api.nvim_win_get_width(win)
          end
        end,
      })
    end,
  },

  -----------------------------------------------------------
  -- Bufferline
  -----------------------------------------------------------

  {
    "akinsho/bufferline.nvim",
    version = "*",

    dependencies = {
      "nvim-tree/nvim-web-devicons",
    },

    config = function()
      require("bufferline").setup({
        options = {
          separator_style = "thin",
          show_buffer_close_icons = false,
          show_close_icon = false,
          diagnostics = "nvim_lsp",
        },
      })
    end,
  },

  -----------------------------------------------------------
  -- Lualine
  -----------------------------------------------------------

  {
    "nvim-lualine/lualine.nvim",

    dependencies = {
      "nvim-tree/nvim-web-devicons",
      "catppuccin/nvim",
    },

    config = function()
      require("lualine").setup({
        options = {
          theme = "catppuccin",
          component_separators = "|",
          section_separators = "",
          icons_enabled = false,
        },
      })
    end,
  },

  -----------------------------------------------------------
  -- Treesitter
  --
  -- Deliberately pinned to legacy master.
  --
  -- Current main is a full rewrite for Nvim 0.12 and does
  -- not expose nvim-treesitter.configs. Staying on master
  -- preserves your existing highlighting/indent behaviour.
  -----------------------------------------------------------

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    lazy = false,
    build = ":TSUpdate",

    config = function()
      require("nvim-treesitter.configs").setup({
        highlight = {
          enable = true,
        },

        indent = {
          enable = true,
        },

        ensure_installed = {
          "lua",
          "javascript",
          "typescript",
          "tsx",
          "go",
          "python",
          "html",
          "css",
          "json",
        },
      })
    end,
  },

  -----------------------------------------------------------
  -- Tag autoclosing
  -----------------------------------------------------------

  {
    "windwp/nvim-ts-autotag",

    ft = {
      "html",
      "javascript",
      "javascriptreact",
      "typescriptreact",
      "tsx",
      "vue",
      "svelte",
      "xml",
    },

    config = function()
      require("nvim-ts-autotag").setup()
    end,
  },

  -----------------------------------------------------------
  -- Bracket / quote pairs
  -----------------------------------------------------------

  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",

    config = function()
      require("nvim-autopairs").setup()
    end,
  },

  -----------------------------------------------------------
  -- Surround
  -----------------------------------------------------------

  {
    "kylechui/nvim-surround",

    config = function()
      require("nvim-surround").setup()
    end,
  },

  -----------------------------------------------------------
  -- Images
  --
  -- Keep the functionality available, but don't try to
  -- initialize Kitty graphics on an ordinary SSH terminal.
  -----------------------------------------------------------

  {
    "3rd/image.nvim",

    enabled = function()
      local term = vim.env.TERM or ""

      return term:match("kitty") ~= nil
        or vim.env.KITTY_WINDOW_ID ~= nil
    end,

    config = function()
      require("image").setup({
        backend = "kitty",
        processor = "magick_cli",

        integrations = {
          markdown = {
            enabled = true,
            clear_in_insert_mode = false,
            download_remote_images = true,
            only_render_image_at_cursor = false,
            only_render_image_at_cursor_mode = "popup",
            floating_windows = false,

            filetypes = {
              "markdown",
              "vimwiki",
            },
          },

          neorg = {
            enabled = true,

            filetypes = {
              "norg",
            },
          },

          typst = {
            enabled = true,

            filetypes = {
              "typst",
            },
          },

          html = {
            enabled = false,
          },

          css = {
            enabled = false,
          },
        },

        max_width = nil,
        max_height = nil,
        max_width_window_percentage = nil,
        max_height_window_percentage = 50,

        window_overlap_clear_enabled = false,

        window_overlap_clear_ft_ignore = {
          "cmp_menu",
          "cmp_docs",
          "snacks_notif",
          "scrollview",
          "scrollview_sign",
        },

        editor_only_render_when_focused = false,
        tmux_show_only_in_active_window = false,

        hijack_file_patterns = {
          "*.png",
          "*.jpg",
          "*.jpeg",
          "*.gif",
          "*.webp",
          "*.avif",
        },
      })
    end,
  },

  -----------------------------------------------------------
  -- LSP
  --
  -- Modern vim.lsp.config API.
  -- No deprecated require("lspconfig").foo.setup().
  -----------------------------------------------------------

  {
    "mason-org/mason-lspconfig.nvim",

    dependencies = {
      {
        "mason-org/mason.nvim",
        opts = {},
      },

      "neovim/nvim-lspconfig",
      "hrsh7th/cmp-nvim-lsp",
    },

    config = function()
      require("mason").setup()

      local capabilities =
        require("cmp_nvim_lsp").default_capabilities()

      vim.lsp.config("gopls", {
        capabilities = capabilities,
      })

      vim.lsp.config("pyright", {
        capabilities = capabilities,
      })

      vim.lsp.config("lua_ls", {
        capabilities = capabilities,

        settings = {
          Lua = {
            diagnostics = {
              globals = {
                "vim",
              },
            },
          },
        },
      })

      require("mason-lspconfig").setup({
        ensure_installed = {
          "gopls",
          "pyright",
          "lua_ls",
        },

        automatic_enable = true,
      })
    end,
  },

  -----------------------------------------------------------
  -- Theme
  -----------------------------------------------------------

  {
    "rebelot/kanagawa.nvim",
    lazy = false,
    priority = 1000,

    config = function()
      vim.cmd.colorscheme("kanagawa-wave")
    end,
  },

  -----------------------------------------------------------
  -- Telescope
  -----------------------------------------------------------

  {
    "nvim-telescope/telescope.nvim",

    dependencies = {
      "nvim-lua/plenary.nvim",
    },

    config = function()
      require("telescope").setup({})
    end,
  },

  -----------------------------------------------------------
  -- Autocompletion
  -----------------------------------------------------------

  {
    "hrsh7th/nvim-cmp",

    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
    },

    config = function()
      local cmp = require("cmp")

      cmp.setup({
        snippet = {
          expand = function(args)
            require("luasnip").lsp_expand(args.body)
          end,
        },

        mapping = cmp.mapping.preset.insert({
          ["<Tab>"] =
            cmp.mapping.select_next_item(),

          ["<S-Tab>"] =
            cmp.mapping.select_prev_item(),

          ["<CR>"] =
            cmp.mapping.confirm({
              select = true,
            }),
        }),

        sources = {
          {
            name = "nvim_lsp",
          },

          {
            name = "luasnip",
          },
        },
      })
    end,
  },

})
