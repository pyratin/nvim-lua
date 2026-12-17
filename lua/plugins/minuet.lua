return {
	'milanglacier/minuet-ai.nvim',
	dependencies = { 'nvim-lua/plenary.nvim' },
	config = function()
		local minuet_config = require('minuet.config')
		local chat_input =
			vim.deepcopy(minuet_config.default_chat_input_prefix_first)
		local default_system =
			vim.deepcopy(minuet_config.default_system_prefix_first)

		default_system.guidelines =
			table.concat(
				{
					default_system.guidelines,
					'- You are an inline single-word completion engine. Return ONLY the single word or identifier that positionally best fits at cursorPosition.',
					'- Preserve exact pluralization and casing from the surrounding context or referenced names.',
					'- Stop immediately after the word. Do not output punctuation, colons, values, or subsequent tokens.'
				},
				'\n'
			)

		-- Enrich context with package.json dependencies (cached by file mtime)
		local pkg_cache = {}
		local function get_package_deps()
			local root = vim.fs.root(0, { 'package.json', '.git' })
			if not root then
				return nil
			end

			local pkg_file = root .. '/package.json'
			local stat = vim.uv.fs_stat(pkg_file)
			if not stat or stat.type ~= 'file' then
				return nil
			end

			local cached = pkg_cache[pkg_file]
			if cached and cached.mtime == stat.mtime.sec then
				return cached.deps
			end

			local ok_read, lines = pcall(vim.fn.readfile, pkg_file)
			if not ok_read then
				return nil
			end

			local ok_json, parsed =
				pcall(vim.json.decode, table.concat(lines, '\n'))
			if not ok_json or type(parsed) ~= 'table' then
				return nil
			end

			local deps = {}
			for _, key in ipairs({ 'dependencies', 'devDependencies' }) do
				for k in pairs(parsed[key] or {}) do
					table.insert(deps, k)
				end
			end

			table.sort(deps)
			local result = #deps > 0 and table.concat(deps, ', ') or nil
			pkg_cache[pkg_file] = {
				mtime = stat.mtime.sec,
				deps = result
			}
			return result
		end

		chat_input.language = function()
			local lang = require('minuet.utils').add_language_comment()
			local deps = get_package_deps()
			return deps and (lang .. '\n# Project dependencies: ' .. deps) or lang
		end

		require('minuet').setup({
			provider = 'gemini',
			n_completions = 3,
			context_window = 4096,
			context_ratio = 0.75,
			throttle = 1000,
			debounce = 0,
			request_timeout = 15,
			notify = 'warn',
			add_single_line_entry = false,
			provider_options = {
				gemini = {
					model = 'gemini-3.5-flash-lite',
					api_key = 'GEMINI_API_KEY',
					stream = false,
					system = default_system,
					few_shots = {},
					chat_input = chat_input,
					optional = {
						generationConfig = {
							maxOutputTokens = 64,
							temperature = 0.1
						}
					}
				}
			},
			virtualtext = {
				auto_trigger_ft = {}
			}
		})
	end
}
