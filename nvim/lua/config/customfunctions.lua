local M = {}

function M.filter_quickfix_exclude_suffixes()
    -- Prompt for suffixes
    local suffixes_input = vim.fn.input('Enter suffixes to exclude (comma-separated): ')
    vim.notify("Filter quickfix input received: " .. suffixes_input, vim.log.levels.INFO)

    -- Split input into table
    local suffixes = vim.split(suffixes_input, ',')
    for i, suffix in ipairs(suffixes) do
        suffixes[i] = vim.trim(suffix)
    end
    vim.notify("Parsed suffixes: " .. vim.inspect(suffixes), vim.log.levels.DEBUG)
    
    -- Get and filter quickfix list
    local qflist = vim.fn.getqflist()
    vim.notify("Original quickfix list size: " .. #qflist, vim.log.levels.DEBUG)
    local filtered_qflist = {}
    
    for _, item in ipairs(qflist) do
        local ext = vim.fn.fnamemodify(vim.fn.bufname(item["bufnr"]), ':e')
        if not vim.tbl_contains(suffixes, ext) then
            table.insert(filtered_qflist, item)
        end
    end
    
    -- Set filtered list
    vim.fn.setqflist(filtered_qflist)
end

-- Inkdrop cannot open source files, so this mirrors the buffer into a note (one per file path) and opens it.
-- The file path -> note id map lives in stdpath('state'); a deleted note gets recreated.
-- Required: ~/.claude.json (not in git) with mcpServers.inkdrop.env.INKDROP_LOCAL_USERNAME and
-- INKDROP_LOCAL_PASSWORD; INKDROP_LOCAL_SERVER_URL is optional (default http://localhost:19840).
function M.open_in_inkdrop()
    local file = vim.fn.expand('%:p')
    if file == '' then
        return vim.notify('No file in this buffer', vim.log.levels.WARN)
    end
    local ok, cfg = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(vim.fn.expand('~/.claude.json')), '\n')).mcpServers.inkdrop.env
    end)
    if not ok then
        return vim.notify('Inkdrop credentials not found in ~/.claude.json', vim.log.levels.ERROR)
    end
    local url = (cfg.INKDROP_LOCAL_SERVER_URL or 'http://localhost:19840'):gsub('/$', '')
    local function call(method, path, payload)
        local cmd = { 'curl', '-sS', '--max-time', '5', '-X', method, '-u',
            cfg.INKDROP_LOCAL_USERNAME .. ':' .. cfg.INKDROP_LOCAL_PASSWORD, '-H', 'Content-Type: application/json' }
        if payload then vim.list_extend(cmd, { '-d', vim.json.encode(payload) }) end
        table.insert(cmd, url .. path)
        local out = vim.system(cmd):wait()
        local good, res = pcall(vim.json.decode, out.stdout)
        return out.code == 0 and good and type(res) == 'table' and res or nil
    end

    -- fence longer than any backtick run in the buffer, so the content cannot close it early
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local text = table.concat(lines, '\n')
    local fence = '```'
    for run in text:gmatch('`+') do
        if #run >= #fence then fence = run .. '`' end
    end
    local body = string.format('`%s:%d`\n\n%s%s\n%s\n%s\n', file, vim.fn.line('.'), fence, vim.bo.filetype, text, fence)

    local state_file = vim.fn.stdpath('state') .. '/inkdrop_notes.json'
    local okm, map = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(state_file), '\n')) end)
    if not okm or type(map) ~= 'table' then map = {} end

    local note = map[file] and call('GET', '/' .. map[file])
    if note and note._id then
        note.body, note.updatedAt = body, os.time() * 1000
        if not call('POST', '/notes', note) then
            return vim.notify('Inkdrop note not updated', vim.log.levels.ERROR)
        end
    else
        note = call('POST', '/notes', {
            doctype = 'markdown', bookId = 'book:EIojyj99', status = 'active',
            title = vim.fn.fnamemodify(file, ':t'), body = body,
        })
        local id = note and (note.id or note._id)
        if not id then
            return vim.notify('Inkdrop note not created', vim.log.levels.ERROR)
        end
        map[file] = id
        vim.fn.writefile({ vim.json.encode(map) }, state_file)
        note = { _id = id }
    end
    vim.system({ 'open', 'inkdrop://' .. note._id:gsub(':', '/') })
end

return M
