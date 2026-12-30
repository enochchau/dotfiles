------@brief
---
--- https://github.com/fengkx/beancount-lsp/tree/master/packages/lsp-server
---
--- See https://github.com/fengkx/beancount-lsp/tree/master/packages/lsp-server for configuration options

---@type vim.lsp.Config
return {
    cmd = { "beancount-lsp-server", "--stdio" },
    filetypes = { "beancount", "bean" },
    root_markers = { ".git" },
    settings = {
        beanLsp = {
            mainBeanFile = "ledger/ledger.beancount",
            python3Path = "python3",
            maxNumberOfProblems = 100,
            hover = {
                includeSubaccountBalance = false,
            },
            formatter = {
                enabled = true,
                alignCurrency = false,
            },
        },
    },
    -- server registers semantic tokens dynamically, nvim only reads the static legend
    handlers = {
        ["client/registerCapability"] = function(err, params, ctx)
            local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
            for _, reg in ipairs(params.registrations) do
                if reg.method == "textDocument/semanticTokens" then
                    client.server_capabilities.semanticTokensProvider = reg.registerOptions
                end
            end
            return vim.lsp.handlers["client/registerCapability"](err, params, ctx)
        end,
    },
}
