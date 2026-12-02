{ config, lib, ... }:

let
  manualUrl = config.module.nixvim.copilotAuthProviderUrl;
  gheUrlFile = config.module.nixvim.copilotAuthProviderUrlFile;
  ghe = manualUrl == null && gheUrlFile != null;
in
{
  programs.nixvim = {
    plugins.copilot-lua = {
      enable = true;
      settings = {
        server_opts_overrides = {
          settings = {
            telemetry.telemetryLevel = "off";
          };
        };
        suggestion.enabled = false;
        panel.enabled = false;
        filetypes = {
          "*" = true;
        };
      }
      // lib.optionalAttrs (manualUrl != null) {
        auth_provider_url = manualUrl;
      }
      // lib.optionalAttrs ghe {
        # agenix cannot be decrypted at eval time, so read the decrypted URL at plugin setup.
        auth_provider_url.__raw = "_M.gheUrl";
      };
    };

    extraConfigLuaPre = lib.optionalString ghe ''
      -- copilot.lua (via LSP) needs the GHE URL, so read it once here.
      do
        local path = ${builtins.toJSON gheUrlFile}
        local ok, lines = pcall(vim.fn.readfile, path)
        local url = ok and vim.trim(lines[1] or "") or ""
        if url:match("^https://[^/]+/$") then
          _M.gheUrl = url
        else
          vim.notify("copilot: GHE auth provider URL missing or invalid in " .. path, vim.log.levels.WARN)
        end
      end
    '';

    extraConfigLua = ''
      vim.api.nvim_create_user_command("CopilotToggle", function()
        if copilot_enabled then
          vim.cmd("Copilot disable")
          print("Copilot disabled")
        else
          vim.cmd("Copilot enable")
          print("Copilot enabled")
        end
        copilot_enabled = not copilot_enabled
      end, {})

      -- Uses copilot-language-server's internal conversation/create request (no public API),
      -- so auth (incl. GHE) is whatever copilot.lua already set up. Reply streams via $/progress.
      local function copilotGitMessage(prompt)
        local client = vim.lsp.get_clients({ name = "copilot" })[1]
        if not client then
          return vim.notify("copilot: LSP client not running", vim.log.levels.ERROR)
        end
        local diff = vim.system({ "git", "diff", "--cached" }, { text = true }):wait().stdout or ""
        if diff == "" then
          return vim.notify("copilot: no staged changes", vim.log.levels.WARN)
        end

        local buf = vim.api.nvim_get_current_buf()
        local token = "commit-msg-" .. vim.uv.hrtime()
        local chunks = {}
        local prev = client.handlers["$/progress"] or vim.lsp.handlers["$/progress"]
        local function restore()
          client.handlers["$/progress"] = prev
        end

        client.handlers["$/progress"] = function(err, res, ctx, cfg)
          if not res or res.token ~= token then
            return prev and prev(err, res, ctx, cfg)
          end
          local v = res.value or {}
          if v.kind == "report" then
            -- Ask mode streams deltas in editAgentRounds[].reply; older servers used reply.
            table.insert(chunks, v.reply or "")
            for _, round in ipairs(v.editAgentRounds or {}) do
              table.insert(chunks, round.reply or "")
            end
          elseif v.kind == "end" then
            restore()
            if v.error then
              return vim.notify("copilot: " .. vim.inspect(v.error), vim.log.levels.ERROR)
            end
            local msg = vim.trim(table.concat(chunks)):gsub("^```%w*\n", ""):gsub("\n```$", "")
            vim.schedule(function()
              vim.api.nvim_buf_set_lines(buf, 0, 0, false, vim.split(msg, "\n"))
            end)
          end
        end

        vim.notify("copilot: generating commit message...")
        client:request("conversation/create", {
          workDoneToken = token,
          chatMode = "Ask",
          modelInfo = { id = "claude-haiku-5.5" },
          turns = { { request = prompt .. "\n\nStaged diff:\n```diff\n" .. diff .. "\n```" } },
        }, function(err)
          if err then
            restore()
            vim.notify("copilot: " .. (err.message or vim.inspect(err)), vim.log.levels.ERROR)
          end
        end, buf)
      end

      vim.api.nvim_create_user_command("CopilotGitMessage", function()
        local prompt = [[
      Write a git commit message for the staged diff below. Output only the commit message:
      no code fences, no explanation, no preamble.

      ## Conform file

      At the start of any commit workflow, check for `.conform.yml` or `.conform.yaml` in the repo root. If found, read it and extract the allowed types and scopes defined there - those replace the hardcoded defaults below. Obey whatever the conform file specifies; it is the source of truth for this repo.

      ## Commit message structure

      ```
      <type>(<optional scope>): <description>

      [optional body]

      [optional footer]
      ```

      ## Types

      Default (used when no `.conform.yml` is present):

      `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `style`, `test`

      ## Subject line rules

      - Type and description are required; scope is optional
      - Description must immediately follow the type/scope prefix
      - Write in imperative mood: `add`, `fix`, `update`, `remove`, `rename`
      - Limit to 60 characters
      - Lowercase the entire subject line
      - Do not end with punctuation
      - ASCII only: no emdashes, emojis, or other non-ASCII characters. Use hyphens (-) instead of emdashes

      ## Scope rules

      - Use one of the area categories defined in `.conform.yaml`: `module`, `deps`, `devshell`, `configurations`, `home`, `hosts`, `secrets`, `assets`, `flake`
      - `module` covers changes in `modules/` directory
      - `deps` covers flake.lock and dependency updates
      - `devshell` covers dev environment and dev workflows
      - `configurations` covers per-host flake module configurations
      - `home` covers home-manager user configurations
      - `hosts` covers NixOS/darwin system configurations
      - `secrets` covers secret management
      - `assets` covers non-config assets
      - `flake` covers flake.nix structural changes
      - Omit scope when a change is genuinely cross-cutting (touches three or more unrelated areas)
      - The conform hook allows substring matching, so `home` accepts `home-manager`, `homebrew`, etc. - prefer canonical names when possible

      ## Body rules

      - Leave one blank line between subject and body
      - Use bullet points starting with `- `
      - Capitalise the first letter of each bullet point
      - Write each bullet in imperative mood
      - Keep bullet points short and clear
      - ASCII only: no emdashes, emojis, or other non-ASCII characters. Use hyphens (-) instead of emdashes
      - Omit the body entirely if it adds no useful detail beyond the subject
      ]]

        copilotGitMessage(prompt)
      end, {})
    '';
  };
}
