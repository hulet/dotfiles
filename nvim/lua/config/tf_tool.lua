-- Which binary a Terraform-language project uses: "tofu" or "terraform".
local M = {}

local cache = {}

-- `path` is a file path or buffer number inside the project. The project's
-- .terraform.lock.hcl records the registry its providers came from, which
-- says which tool ran `init`. Without a lock file (not initialised yet),
-- use terraform if it's installed, else tofu.
function M.for_path(path)
  local dir = path and vim.fs.root(path, ".terraform.lock.hcl")
  if dir then
    local lock = dir .. "/.terraform.lock.hcl"
    local stat = vim.uv.fs_stat(lock)
    local key = lock .. ":" .. (stat and stat.mtime.sec or 0)
    if cache[key] == nil then
      local f = io.open(lock)
      local text = f and f:read("*a") or ""
      if f then
        f:close()
      end
      cache[key] = text:find("registry.opentofu.org", 1, true) and "tofu"
        or text:find("registry.terraform.io", 1, true) and "terraform"
        or false
    end
    if cache[key] then
      return cache[key]
    end
  end
  return vim.fn.executable("terraform") == 1 and "terraform" or "tofu"
end

return M
