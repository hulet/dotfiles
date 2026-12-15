-- Make the LazyVim terraform extra work for both Terraform and OpenTofu
-- projects. Each project's tool is detected by lua/config/tf_tool.lua; this
-- covers the save-time lint (nvim-lint) and format (conform) steps and the
-- language server (terraform-ls or tofu-ls).
local tf_tool = require("config.tf_tool")

-- Only start a language server when this project's tool is `tool`.
local function root_for(tool)
  return function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, { ".terraform", ".git" })
    if root and tf_tool.for_path(root .. "/x.tf") == tool then
      on_dir(root)
    end
  end
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = function()
      -- terraform_validate is a factory function, not a table, so wrap it.
      local lint = require("lint")
      local orig = lint.linters.terraform_validate
      lint.linters.terraform_validate = function()
        local linter = type(orig) == "function" and orig() or vim.deepcopy(orig)
        linter.cmd = function()
          return tf_tool.for_path(vim.api.nvim_buf_get_name(0))
        end
        return linter
      end
    end,
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters = {
        terraform_fmt = {
          command = function(_, ctx)
            return tf_tool.for_path(ctx.filename)
          end,
        },
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        terraformls = { root_dir = root_for("terraform") },
        tofu_ls = {
          root_dir = root_for("tofu"),
          -- `tofu providers schema` loads state, and cloudflare/ encrypts it
          -- with a passphrase that only ./tofu.sh supplies (from the
          -- keyring). Without it tofu-ls can't fetch the provider schema and
          -- falls back to a bundled v4 one. So when the root has a tofu.sh,
          -- have tofu-ls run tofu through it.
          before_init = function(params, config)
            local wrapper = (config.root_dir or "") .. "/tofu.sh"
            if vim.uv.fs_stat(wrapper) then
              params.initializationOptions = vim.tbl_deep_extend(
                "force",
                params.initializationOptions or {},
                { tofu = { path = wrapper } }
              )
            end
          end,
        },
      },
    },
  },
}
