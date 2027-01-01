--!strict
-- Agent Sidebar & UI (agent-tabs)
--
-- 1. Agent tab icons: 28 coding agent SVG marks (herdr-radar set + droid) rendered crisply at
--    full size (16px, transparent background, no dark card/mask) on both vertical sidebar and
--    horizontal tab rows, without affecting ordinary shell tabs.
-- 2. ACP tab titles use the actual session name, with a folder fallback for unnamed chats.
-- 3. Vertical-sidebar top bar: when vertical sidebar tabs are enabled (html.tabs-v), shows the
--    active tab's agent icon, title, and current/total tab count centered in #tabbar .tb-sp.

local POLL_MS = 5000

type AgentSpec = {
	display: string,
	color: string?,
}

-- 28 supported coding agents (27 from hhdebb/herdr-radar + Factory Droid).
local AGENTS: { [string]: AgentSpec } = {
	claude = { display = "Claude Code", color = "#d97757" },
	codex = { display = "Codex" },
	opencode = { display = "OpenCode" },
	omp = { display = "Oh My Pi" },
	pi = { display = "Pi" },
	droid = { display = "Droid" },
	cline = { display = "Cline", color = "#7c91a3" },
	mastracode = { display = "Mastra" },
	kimi = { display = "Kimi", color = "#1783ff" },
	kilo = { display = "Kilo", color = "#c8c528" },
	maki = { display = "Maki" },
	hermes = { display = "Hermes" },
	cursor = { display = "Cursor" },
	copilot = { display = "Copilot" },
	deepseek = { display = "DeepSeek", color = "#4d6bfe" },
	gemini = { display = "Gemini", color = "#4285f4" },
	gpt = { display = "GPT" },
	qwen = { display = "Qwen", color = "#7b76f5" },
	grok = { display = "Grok" },
	agy = { display = "Antigravity" },
	kiro = { display = "Kiro", color = "#a466ff" },
	amp = { display = "Amp" },
	devin = { display = "Devin" },
	qodercli = { display = "Qoder" },
	glm = { display = "GLM" },
	kimchi = { display = "Kimchi", color = "#ff521d" },
	muse = { display = "Muse", color = "#2b95ff" },
	crush = { display = "Crush", color = "#ff4d97" },
}

local ALIASES: { [string]: string } = {
	["claude-code"] = "claude",
	["tclaude"] = "claude",
	["tcodex"] = "codex",
	["tpi"] = "pi",
	["tdroid"] = "droid",
	["claude-agent-acp"] = "claude",
	["pi-acp"] = "pi",
	["oh-my-pi"] = "omp",
	["antigravity"] = "agy",
	["qoder"] = "qodercli",
	["mastra"] = "mastracode",
	["factory"] = "droid",
	["github-copilot"] = "copilot",
}

local GENERIC_SHELLS: { [string]: boolean } = {
	pwsh = true,
	powershell = true,
	cmd = true,
	bash = true,
	zsh = true,
	sh = true,
	fish = true,
	dash = true,
	ksh = true,
	nu = true,
	nushell = true,
	wsl = true,
	tern = true,
}

local V_ROW = ".nav-group.g-sp-cur .nav-items > div > button.nav-row:nth-of-type(%d)"
local H_ROW = "#tabbar .tb-tabs > button.tt:nth-of-type(%d)"

-- Lazy cache of tinted base64 data URLs for icons/<key>.svg (dark and light theme).
local icon_cache: { [string]: string } = {}
local icon_cache_light: { [string]: string } = {}

local function tint_svg(raw: string, fill_color: string): string
	local style_tag = "<style>path,circle,rect,polygon,polyline,ellipse{fill:" .. fill_color .. ";}</style>"
	local out, count = string.gsub(raw, "<style>.-</style>", style_tag)
	if count == 0 then
		out = string.gsub(raw, "currentColor", fill_color)
	end
	return out
end

local function icon_data_url_themed(key: string, light: boolean): string?
	local spec = AGENTS[key]
	local is_mono = not (spec and spec.color)
	local cache = if light and is_mono then icon_cache_light else icon_cache
	local cached = cache[key]
	if cached then
		return if cached == "" then nil else cached
	end
	local path = "icons/" .. key .. ".svg"
	local ok, raw = pcall(tern.fs.read, path)
	if not ok or type(raw) ~= "string" or raw == "" then
		cache[key] = ""
		return nil
	end
	local fill = if spec and spec.color then spec.color elseif light then "#1f2328" else "#e9e9f0"
	local tinted = tint_svg(raw, fill)
	local url = "data:image/svg+xml;base64," .. tern.base64.encode(tinted)
	cache[key] = url
	return url
end

local function icon_data_url(key: string): string?
	return icon_data_url_themed(key, false)
end

local function icon_data_url_light(key: string): string?
	local spec = AGENTS[key]
	if spec and spec.color then
		return nil
	end
	return icon_data_url_themed(key, true)
end

local function basename(path: string): string
	local name = string.match(path, "([^\\/]+)[\\/]*$")
	return name or path
end

local function strip_exe(name: string): string
	local lower = string.lower(name)
	local stripped = string.match(lower, "^(.+)%.exe$") or string.match(lower, "^(.+)%.com$") or string.match(lower, "^(.+)%.cmd$") or lower
	return stripped
end

local function css_escape(s: string): string
	local cleaned = string.gsub(s, "[\r\n\t]+", " ")
	cleaned = string.gsub(cleaned, "\\", "\\\\")
	cleaned = string.gsub(cleaned, '"', '\\"')
	return cleaned
end

local function absolute_path(path: string): boolean
	return string.sub(path, 1, 1) == "/" or string.sub(path, 1, 2) == "\\\\"
		or string.match(path, "^%a:[/\\]") ~= nil
end

local function match_command(text: string?): string?
	if not text or text == "" then
		return nil
	end
	local lower = string.lower(text)
	local best_key: string? = nil
	local best_len = 0

	for alias, canonical in pairs(ALIASES) do
		local pat = "%f[%w%-]" .. string.gsub(alias, "%-", "%%-") .. "%f[^%w%-]"
		local s, e = string.find(lower, pat)
		if s and e and (e - s + 1) > best_len then
			best_key = canonical
			best_len = e - s + 1
		end
	end
	for key in pairs(AGENTS) do
		local s, e = string.find(lower, "%f[%w]" .. key .. "%f[%W]")
		if s and e and (e - s + 1) > best_len then
			best_key = key
			best_len = e - s + 1
		end
	end
	return best_key
end

local function strip_admin_prefix(title: string): string
	local s = string.match(title, "^%s*(.-)%s*$") or title
	-- Windows ConPTY / OpenConsole prepends localized "Administrator: " when elevated.
	local lower = string.lower(s)
	if string.sub(lower, 1, 14) == "administrator:" then
		s = string.match(string.sub(s, 15), "^%s*(.*)$") or ""
	elseif string.sub(s, 1, 10) == "\231\174\161\231\144\134\229\145\152:" then
		s = string.match(string.sub(s, 11), "^%s*(.*)$") or ""
	elseif string.sub(s, 1, 12) == "\231\174\161\231\144\134\229\145\152\239\188\154" then
		s = string.match(string.sub(s, 13), "^%s*(.*)$") or ""
	end
	return s
end

local function match_title(title: string?): string?
	if not title or title == "" then
		return nil
	end
	local cleaned = strip_admin_prefix(title)
	if cleaned == "" then
		return nil
	end
	if string.sub(cleaned, 1, 2) == "\207\128" then
		return "pi"
	end
	local lower = string.lower(cleaned)
	local trimmed = string.match(lower, "^[^%w]*(.*)$") or lower

	local first_word = string.match(trimmed, "^([%w%-]+)")
	if first_word then
		if ALIASES[first_word] then
			return ALIASES[first_word]
		end
		if AGENTS[first_word] then
			local rest = string.sub(trimmed, #first_word + 1)
			if rest == "" or string.match(rest, "^[%s%-%(%)%·/:]") then
				return first_word
			end
		end
	end

	if string.find(trimmed, "^claude%s+code") then
		return "claude"
	end
	if string.find(trimmed, "^oh%s+my%s+pi") then
		return "omp"
	end
	return nil
end

local function from_program(title: string?): boolean
	if not title or title == "" then
		return true
	end
	local cleaned = strip_admin_prefix(title)
	if cleaned == "" then
		return true
	end
	if string.find(cleaned, "[\\/]") ~= nil then
		return true
	end
	local lower = string.lower(cleaned)
	if string.match(lower, "%.exe$") ~= nil or string.match(lower, "%.com$") ~= nil then
		return true
	end
	if GENERIC_SHELLS[lower] then
		return true
	end
	return false
end

local function detect_pane_agent(pane: PaneInfo, acp_agents: { [number]: string }): string?
	local from_acp = acp_agents[pane.pane]
	if from_acp then
		return from_acp
	end
	if pane.program and pane.program ~= "" then
		local prog = strip_exe(basename(pane.program))
		if not GENERIC_SHELLS[prog] then
			local m = match_command(prog)
			if m then
				return m
			end
		end
	end
	if pane.running and pane.running.line and pane.running.line ~= "" then
		local m = match_command(pane.running.line)
		if m then
			return m
		end
	end
	if pane.last and pane.last.line and pane.last.line ~= "" and from_program(pane.title) then
		local m = match_command(pane.last.line)
		if m then
			return m
		end
	end
	local from_title = match_title(pane.title)
	if from_title then
		return from_title
	end
	if pane.kind == "agent" then
		return "omp"
	end
	return nil
end

local function acp_session_title(pane: PaneInfo?, agent_key: string): string?
	local raw = if pane and pane.title then strip_admin_prefix(pane.title) else nil
	if not raw or raw == "" or absolute_path(raw) then
		return nil
	end
	local lower = string.lower(raw)
	if lower == agent_key or lower == string.lower(AGENTS[agent_key].display) or GENERIC_SHELLS[strip_exe(lower)] then
		return nil
	end
	if pane and pane.program and lower == string.lower(pane.program) then
		return nil
	end
	return raw
end

local function format_agent_title(agent_key: string, session_title: string?, cwd: string?): string
	local spec = AGENTS[agent_key]
	local label = if spec then spec.display else agent_key
	if session_title and session_title ~= "" then
		local prefix = label .. " \194\183 "
		return if string.sub(session_title, 1, #prefix) == prefix then session_title else prefix .. session_title
	end
	local folder = if cwd and cwd ~= "" then basename(cwd) else nil
	if folder and folder ~= "" then
		return label .. " \194\183 " .. folder
	end
	return label
end

-- Shared state read by tern.chrome.tab_title formatter.
local agent_of_pane: { [number]: string } = {}
local title_of_tab: { [number]: string } = {}
local last_title_sig = ""
local installed_icon_css = ""
local installed_topbar_css = ""
local installed_place_css = ""

tern.chrome.tab_title(function(tab: TabInfo): string?
	if tab.name and tab.name ~= "" then
		return nil
	end
	local planned = title_of_tab[tab.id]
	if planned then
		return planned
	end
	local cleaned = if tab.title and tab.title ~= "" then strip_admin_prefix(tab.title) else nil
	if not from_program(cleaned) then
		if cleaned and cleaned ~= "" and cleaned ~= tab.title then
			return cleaned
		end
		return nil
	end
	local agent = agent_of_pane[tab.pane]
	if agent then
		return format_agent_title(agent, nil, tab.cwd)
	end
	if cleaned and cleaned ~= "" and cleaned ~= tab.title then
		return if tab.cwd and tab.cwd ~= "" then basename(tab.cwd) else cleaned
	end
	return nil
end)

local function build_icon_rule(position: number, agent_key: string): string
	local url = icon_data_url(agent_key)
	if not url then
		return ""
	end
	local v = string.format(V_ROW, position)
	local h = string.format(H_ROW, position)
	local parts = {
		-- Hide secondary deck cards (.d1/.d2) in split tabs so transparent agent SVGs never double-stack
		string.format(
			"%s .tn-dk-c.d1, %s .tn-dk-c.d2, %s .tn-dk-c.d1, %s .tn-dk-c.d2 { display: none !important; }",
			v,
			v,
			h,
			h
		),
		-- Hide Tern's default glyph/tile children inside .tn-dk-c and horizontal .tn-face
		string.format(
			"%s .tn-dk-c > *, %s .tn-dk-c > *, %s .fc .tn-face > * { opacity: 0 !important; }",
			v,
			h,
			h
		),
		-- Crisp, bare, full-size SVG mark (herdr-radar style: no dark square card, no shadow, no mask)
		string.format(
			'%s .tn-dk-c:not(.d1):not(.d2), %s .tn-dk-c:not(.d1):not(.d2) { left: 0 !important; top: 0 !important; width: 18px !important; height: 18px !important; border-radius: 0 !important; box-shadow: none !important; background: transparent !important; background-image: url("%s") !important; background-size: 16px 16px !important; background-repeat: no-repeat !important; background-position: center !important; }',
			v,
			h,
			url
		),
		string.format(
			'%s .fc .tn-face { background-image: url("%s") !important; background-size: 15px 15px !important; background-repeat: no-repeat !important; background-position: center !important; }',
			h,
			url
		),
	}
	local light_url = icon_data_url_light(agent_key)
	if light_url then
		table.insert(parts, string.format(
			':root:not([data-theme="dark"]) %s .tn-dk-c, :root:not([data-theme="dark"]) %s .tn-dk-c, :root:not([data-theme="dark"]) %s .fc .tn-face { background-image: url("%s") !important; }',
			v,
			h,
			h,
			light_url
		))
	end
	return table.concat(parts, "\n")
end

local function normalize_agent_title(title: string): string
	local trimmed = strip_admin_prefix(title)
	local lower = string.lower(trimmed)
	if lower == "claude" or lower == "tclaude" or lower == "claude code" then
		return "Claude Code"
	elseif lower == "pi" or lower == "tpi" or trimmed == "\207\128" then
		return "Pi"
	elseif lower == "omp" or lower == "oh my pi" or lower == "oh-my-pi" then
		return "Oh My Pi"
	elseif lower == "droid" or lower == "tdroid" then
		return "Droid"
	elseif lower == "codex" or lower == "tcodex" then
		return "Codex"
	end
	return trimmed
end

local function build_topbar_css(title: string, active_pos: number, total_tabs: number, agent_key: string?): string
	if total_tabs <= 0 then
		return ""
	end
	local safe_title = css_escape(normalize_agent_title(title))
	local count_text = string.format("%d / %d", active_pos, total_tabs)
	local icon_css = ""
	local light_topbar_css = ""
	if agent_key then
		local url = icon_data_url(agent_key)
		if url then
			icon_css = string.format(
				[[
	padding-left: 22px;
	background-image: url("%s");
	background-size: 15px 15px;
	background-repeat: no-repeat;
	background-position: left center;
]],
				url
			)
		end
		local light_url = icon_data_url_light(agent_key)
		if light_url then
			light_topbar_css = string.format(
				':root:not([data-theme="dark"]) html.tabs-v #tabbar .tb-sp::before, html.tabs-v:not([data-theme="dark"]) #tabbar .tb-sp::before { background-image: url("%s"); }\n',
				light_url
			)
		end
	end
	return string.format(
		[[
html.tabs-v #tabbar .tb-sp {
	display: flex !important;
	align-items: center;
	justify-content: center;
	gap: 8px;
	min-width: 0;
	overflow: hidden;
	padding: 0 12px;
}
html.tabs-v #tabbar .tb-sp::before {
	content: "%s";
	color: var(--t2);
	font-size: 12.5px;
	font-weight: 500;
	line-height: 16px;
	overflow: hidden;
	text-overflow: ellipsis;
	white-space: nowrap;
	min-width: 0;
	pointer-events: none;
%s}
html.tabs-v #tabbar .tb-sp::after {
	content: "%s";
	flex: none;
	color: var(--t3);
	background: var(--l1);
	border-radius: 999px;
	padding: 2px 7px;
	font-size: 11px;
	font-weight: 500;
	font-variant-numeric: tabular-nums;
	line-height: 1.2;
	white-space: nowrap;
	pointer-events: none;
}
]],
		safe_title,
		icon_css,
		count_text
	) .. light_topbar_css
end

local hide_finished_steps = false
local installed_finished_steps = false
local function set_finished_steps(hidden: boolean)
	if hidden == installed_finished_steps then return end
	tern.css("finished-steps", if hidden then [[
.tn-pane.on .sf-main[data-surface="omp.session"] [data-role="omp.assistant"] > .sf-tool,
.tn-pane.on .sf-main[data-surface="omp.session"] [data-role="omp.assistant"] > [data-role="omp.thinking"] {
	display: none !important;
}
.tn-pane.on .sf-main[data-surface="omp.session"] [data-role="omp.assistant"] > .sf-md:has(+ .sf-tool) {
	display: none !important;
}
.tn-pane.on .sf-main[data-surface="omp.session"] [data-role="omp.assistant"] > .sf-md:has(+ [data-role="omp.thinking"]) {
	display: none !important;
}
.tn-pane.on .sf-main[data-surface="omp.session"] [data-role="omp.assistant"]:has(+ [data-role="omp.assistant"]) {
	display: none !important;
}
]] else "")
	installed_finished_steps = hidden
end

local WORKSPACE_ROOT = "D:\\Workspace"
local unseen_done: { [number]: boolean } = {}

local STATUS_PRIORITY: { [string]: number } = {
	unread = 1,
	working = 2,
	waiting = 3,
}

local function build_agents_widget_rules(agent_keys: { string }): { string }
	local rules: { string } = {}
	for i, key in ipairs(agent_keys) do
		local url = icon_data_url(key)
		if url then
			local sel = string.format('.wg-agents-tiles > .wg-agents-tile:nth-of-type(%d)', i)
			table.insert(rules, string.format('%s { background: transparent !important; box-shadow: none !important; border-radius: 0 !important; }', sel))
			table.insert(rules, string.format('%s .wg-agents-art { background-image: url("%s") !important; background-size: 14px 14px !important; background-repeat: no-repeat !important; background-position: center !important; }', sel, url))
			table.insert(rules, string.format('%s .wg-agents-art > svg { opacity: 0 !important; }', sel))
			local light_url = icon_data_url_light(key)
			if light_url then
				table.insert(rules, string.format(':root:not([data-theme="dark"]) %s .wg-agents-art { background-image: url("%s") !important; }', sel, light_url))
			end
		end
	end
	return rules
end

local function refresh(cx: WindowCx)
	-- 1. Collect ACP / registered agents from cx.agents:list().
	local focused_pane = cx.session:focused()
	local focused_pi_idle = false
	local acp_agents: { [number]: string } = {}
	local agent_state_of_pane: { [number]: string } = {}
	local ordered_agent_keys: { string } = {}
	local agent_list = cx.agents:list()
	for _, info in ipairs(agent_list) do
		agent_state_of_pane[info.pane] = info.state
		if info.state == "working" or info.state == "waiting_input" then
			unseen_done[info.pane] = nil
		end
		local key = match_command(info.command)
		if key then
			acp_agents[info.pane] = key
		end
	end
	if focused_pane then
		unseen_done[focused_pane] = nil
	end

	-- 2. Detect agent per pane across all panes (ACP + shell-hosted + direct agent binaries).
	local next_agent_of_pane: { [number]: string } = {}
	local pane_by_id: { [number]: PaneInfo } = {}
	for _, pane in ipairs(cx.session:panes()) do
		pane_by_id[pane.pane] = pane
		local key = detect_pane_agent(pane, acp_agents)
		if key then
			next_agent_of_pane[pane.pane] = key
		end
	end
	for pane_id, key in pairs(acp_agents) do
		if not next_agent_of_pane[pane_id] then
			next_agent_of_pane[pane_id] = key
		end
	end
	for _, info in ipairs(agent_list) do
		local resolved_key = acp_agents[info.pane] or next_agent_of_pane[info.pane] or agent_of_pane[info.pane]
		table.insert(ordered_agent_keys, resolved_key or "")
		if info.pane == focused_pane and resolved_key == "pi" then
			focused_pi_idle = info.state == "idle"
		end
	end
	set_finished_steps(hide_finished_steps and focused_pi_idle)
	agent_of_pane = next_agent_of_pane

	-- 3. Identify active tab & current session.
	local active_tab_id = if focused_pane then cx.session:tab_of(focused_pane) else nil
	local tabs = cx.session:tabs()
	local current_session: number? = nil
	local active_tab: TabInfo? = nil

	for _, tab in ipairs(tabs) do
		if tab.id == active_tab_id then
			current_session = tab.session
			active_tab = tab
			break
		end
	end
	if not current_session then
		for _, sess in ipairs(cx.session:sessions()) do
			if sess.current then
				current_session = sess.id
				break
			end
		end
	end
	if not active_tab then
		for _, tab in ipairs(tabs) do
			if not current_session or tab.session == current_session then
				active_tab = tab
				current_session = tab.session
				break
			end
		end
	end

	-- 4. Compute ACP/agent tab titles and per-tab icon CSS for the current session.
	local next_title_of_tab: { [number]: string } = {}
	local agent_of_tab: { [number]: string } = {}
	local title_sig_parts: { string } = {}
	for pane_id in pairs(unseen_done) do
		if not pane_by_id[pane_id] then
			unseen_done[pane_id] = nil
		end
	end

	local icon_rules: { string } = {}
	local session_tab_count = 0

	for _, tab in ipairs(tabs) do
		local agent = next_agent_of_pane[tab.pane]
		local agent_pane = if agent then tab.pane else nil
		if not agent then
			for pane_id, key in pairs(next_agent_of_pane) do
				local p = pane_by_id[pane_id]
				if p and p.tab == tab.id then
					agent = key
					agent_pane = pane_id
					break
				end
			end
		end

		if agent then
			agent_of_tab[tab.id] = agent
		end

		if not tab.name or tab.name == "" then
			local cleaned_tab_title = if tab.title and tab.title ~= "" then strip_admin_prefix(tab.title) else ""
			if agent and agent_pane then
				local is_acp = acp_agents[agent_pane] ~= nil
				local name = if is_acp then acp_session_title(pane_by_id[agent_pane], agent) else nil
				if is_acp or from_program(cleaned_tab_title) then
					local formatted = format_agent_title(agent, name, tab.cwd)
					next_title_of_tab[tab.id] = formatted
					table.insert(title_sig_parts, tostring(tab.id) .. "=" .. formatted)
				elseif cleaned_tab_title ~= "" and cleaned_tab_title ~= tab.title then
					local formatted = normalize_agent_title(cleaned_tab_title)
					next_title_of_tab[tab.id] = formatted
					table.insert(title_sig_parts, tostring(tab.id) .. "=" .. formatted)
				end
			elseif cleaned_tab_title ~= "" and cleaned_tab_title ~= tab.title then
				local formatted = if from_program(cleaned_tab_title) and tab.cwd and tab.cwd ~= "" then basename(tab.cwd) else cleaned_tab_title
				next_title_of_tab[tab.id] = formatted
				table.insert(title_sig_parts, tostring(tab.id) .. "=" .. formatted)
			end
		end

		if tab.session == current_session then
			session_tab_count += 1
			if agent then
				local rule = build_icon_rule(tab.position, agent)
				if rule ~= "" then
					table.insert(icon_rules, rule)
				end
			end

			if tab.id == active_tab_id then
				if tab.pane then
					unseen_done[tab.pane] = nil
				end
				for pane_id, p in pairs(pane_by_id) do
					if p.tab == tab.id then
						unseen_done[pane_id] = nil
					end
				end
			end
		end
	end

	local next_snapshot: { TabSnapshot } = {}
	local snap_sig_parts: { string } = {}
	for _, tab in ipairs(tabs) do
		if tab.session == current_session then
			local ag = agent_of_tab[tab.id]
			local spec = if ag then AGENTS[ag] else nil
			local disp = if spec then spec.display elseif ag then ag else "Shell"
			local title_str = next_title_of_tab[tab.id]
			if not title_str or title_str == "" then
				if tab.name and tab.name ~= "" then
					title_str = tab.name
				elseif tab.title and tab.title ~= "" then
					title_str = normalize_agent_title(tab.title)
				elseif tab.cwd and tab.cwd ~= "" then
					title_str = basename(tab.cwd)
				else
					title_str = disp
				end
			end
			local tab_st: string? = nil
			local bp = 0
			local function chk_st(pid: number?)
				if not pid then return end
				local st = agent_state_of_pane[pid]
				local mapped: string? = nil
				if st == "waiting_input" then mapped = "waiting"
				elseif st == "working" then mapped = "working"
				elseif unseen_done[pid] and tab.id ~= active_tab_id then mapped = "unread"
				end
				if mapped and (STATUS_PRIORITY[mapped] or 0) > bp then
					bp = STATUS_PRIORITY[mapped] or 0
					tab_st = mapped
				end
			end
			chk_st(tab.pane)
			for pane_id, p in pairs(pane_by_id) do
				if p.tab == tab.id and pane_id ~= tab.pane then
					chk_st(pane_id)
				end
			end
			table.insert(next_snapshot, {
				id = tab.id,
				position = tab.position,
				pane = tab.pane,
				agent = ag,
				display = disp,
				title = title_str,
				status = tab_st,
				active = tab.id == active_tab_id,
			})
			table.insert(snap_sig_parts, string.format("%d:%d:%s:%s:%s:%s", tab.position, tab.pane, ag or "", tab_st or "", tostring(tab.id == active_tab_id), title_str))
		end
	end
	table.sort(next_snapshot, function(a, b) return a.position < b.position end)
	all_tabs_snapshot = next_snapshot
	local snap_sig = table.concat(snap_sig_parts, "|")
	if snap_sig ~= last_all_tabs_sig then
		last_all_tabs_sig = snap_sig
		tern.chrome.refresh()
	end

	title_of_tab = next_title_of_tab
	table.sort(title_sig_parts)
	local title_sig = table.concat(title_sig_parts, "|")
	if title_sig ~= last_title_sig then
		last_title_sig = title_sig
		tern.chrome.refresh()
	end

	-- Per-pane icons in Agents popover (.tn-face[data-pane="<id>"])
	for pane_id, key in pairs(next_agent_of_pane) do
		local url = icon_data_url(key)
		if url then
			table.insert(icon_rules, string.format('.tn-face[data-pane="%d"] { background-image: url("%s") !important; background-size: 16px 16px !important; background-repeat: no-repeat !important; background-position: center !important; }', pane_id, url))
			table.insert(icon_rules, string.format('.tn-face[data-pane="%d"] > * { opacity: 0 !important; }', pane_id))
			local light_url = icon_data_url_light(key)
			if light_url then
				table.insert(icon_rules, string.format(':root:not([data-theme="dark"]) .tn-face[data-pane="%d"] { background-image: url("%s") !important; }', pane_id, light_url))
			end
		end
	end
	for _, r in ipairs(build_agents_widget_rules(ordered_agent_keys)) do
		table.insert(icon_rules, r)
	end
	local icon_css = table.concat(icon_rules, "\n")
	if icon_css ~= installed_icon_css then
		tern.css("icons", icon_css)
		installed_icon_css = icon_css
	end

	-- 5. Compute top bar CSS for vertical sidebar mode (html.tabs-v).
	local topbar_css = ""
	if active_tab and session_tab_count > 0 then
		local display_title = ""
		if active_tab.name and active_tab.name ~= "" then
			display_title = active_tab.name
		elseif next_title_of_tab[active_tab.id] then
			display_title = next_title_of_tab[active_tab.id]
		elseif active_tab.title and active_tab.title ~= "" then
			display_title = normalize_agent_title(active_tab.title)
		elseif active_tab.cwd and active_tab.cwd ~= "" then
			display_title = basename(active_tab.cwd)
		else
			display_title = "Tab " .. tostring(active_tab.position)
		end
		topbar_css = build_topbar_css(display_title, active_tab.position, session_tab_count, agent_of_tab[active_tab.id])
	end
	if topbar_css ~= installed_topbar_css then
		tern.css("topbar", topbar_css)
		installed_topbar_css = topbar_css
	end

	-- 6. Show leaf folder name only in native .sf-place on Windows (Tern splits .sf-place-dir on '/' only).
	local active_cwd: string? = nil
	if focused_pane and pane_by_id[focused_pane] and pane_by_id[focused_pane].cwd and pane_by_id[focused_pane].cwd ~= "" then
		active_cwd = pane_by_id[focused_pane].cwd
	elseif active_tab and active_tab.cwd and active_tab.cwd ~= "" then
		active_cwd = active_tab.cwd
	end
	local place_css = ""
	if active_cwd and active_cwd ~= "" then
		local leaf = css_escape(basename(active_cwd))
		place_css = string.format([[
.tn-pane.on .sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place {
	font-size: 0 !important;
}
.tn-pane.on .sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place > :is(.sf-place-dir, .sf-place-sep, .sf-place-leaf) {
	display: none !important;
}
.tn-pane.on .sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place::after {
	content: "%s";
	font-size: 12px !important;
	line-height: 1 !important;
}
]], leaf)
	end
	if place_css ~= installed_place_css then
		tern.css("omp-place", place_css)
		installed_place_css = place_css
	end
end

local function prompt_custom_agent_folder(cx: WindowCx, default_cwd: string, label: string, launch_cmd: string)
	cx:prompt({ value = default_cwd, placeholder = "Folder for the new " .. label .. " chat", action = "open new chat" })
		:next(function(input, _, window)
			if not input or not window then return end
			local path = string.match(input, "^%s*(.-)%s*$") or ""
			if not absolute_path(path) then
				window:toast("warn", "Enter an absolute folder path")
				return
			end
			tern.process.run({ "node", "-e", "if (!require('node:fs').statSync(process.argv[1], { throwIfNoEntry: false })?.isDirectory()) process.exitCode = 1", "--", path },
				{ timeout_ms = 3000 }, function(result, fresh)
					if not fresh then return end
					if result.status ~= 0 then
						fresh:toast("warn", "Folder not found or unavailable", path)
						return
					end
					fresh.layout:new_tab({ cwd = path, command = launch_cmd })
				end)
		end)
end

local function normalize_win_path(path: string): string
	local normalized = string.gsub(path, "/", "\\")
	normalized = string.gsub(normalized, "\\+$", "")
	return normalized
end

local function pick_agent_folder(cx: WindowCx, label: string, launch_cmd: string)
	local focused = cx.session:focused()
	local pane = if focused then cx.session:pane(focused) else nil
	local current_cwd = if pane and pane.cwd and pane.cwd ~= "" then normalize_win_path(pane.cwd) else ""
	local list_script = "const fs=require('node:fs');const root=process.argv[1];let dirs=[];try{dirs=fs.readdirSync(root,{withFileTypes:true}).filter(d=>d.isDirectory()&&!d.name.startsWith('.')).map(d=>d.name).sort((a,b)=>{if(a==='General')return -1;if(b==='General')return 1;return a.localeCompare(b,undefined,{sensitivity:'base'});});}catch{}process.stdout.write(JSON.stringify(dirs));"
	tern.process.run({ "node", "-e", list_script, "--", WORKSPACE_ROOT }, { timeout_ms = 3000 }, function(result, fresh)
		if not fresh then return end
		local items: { PickItem } = {}
		local seen: { [string]: boolean } = {}
		if current_cwd ~= "" and absolute_path(current_cwd) then
			local key = string.lower(current_cwd)
			seen[key] = true
			table.insert(items, {
				label = basename(current_cwd),
				detail = current_cwd,
				group = "Current",
				icon = "folder-open",
				current = true,
				path = current_cwd,
			})
		end
		if result.status == 0 and result.stdout and result.stdout ~= "" then
			local ok, decoded = pcall(tern.json.decode, result.stdout)
			if ok and type(decoded) == "table" then
				for _, name in ipairs(decoded) do
					if type(name) == "string" and name ~= "" then
						local full = WORKSPACE_ROOT .. "\\" .. name
						local key = string.lower(full)
						if not seen[key] then
							seen[key] = true
							table.insert(items, {
								label = name,
								detail = full,
								group = WORKSPACE_ROOT,
								icon = "folder",
								path = full,
							})
						end
					end
				end
			end
		end
		table.insert(items, {
			label = "Custom folder path...",
			detail = "Enter any absolute folder path",
			group = "Other",
			icon = "folder-plus",
			custom = true,
		})
		fresh:pick({
			placeholder = "Pick a folder for new " .. label .. " chat...",
			icon = "folder",
			action = "open " .. label .. " chat",
			items = items,
		}):next(function(chosen, _, win)
			if not chosen or not win then return end
			if chosen.custom then
				prompt_custom_agent_folder(win, current_cwd, label, launch_cmd)
				return
			end
			local target = chosen.path
			if type(target) == "string" and target ~= "" then
				win.layout:new_tab({ cwd = target, command = launch_cmd })
			end
		end)
	end)
end

tern.command({
	id = "omp-in-folder",
	title = "Oh My Pi: New Chat in Folder",
	icon = "folder",
	run = function(cx: WindowCx)
		pick_agent_folder(cx, "Oh My Pi", "omp")
	end,
})

tern.command({
	id = "pi-in-folder",
	title = "Pi ACP: New Chat in Folder",
	icon = "folder",
	run = function(cx: WindowCx)
		pick_agent_folder(cx, "Pi", "tern acp pi")
	end,
})

type TabSnapshot = {
	id: number,
	position: number,
	pane: number,
	agent: string?,
	display: string,
	title: string,
	status: string?,
	active: boolean,
}

local all_tabs_snapshot: { TabSnapshot } = {}
local last_all_tabs_sig = ""
local all_agents_filter = "all" -- "all" | "active" | "unread" | "idle"
local function truncate_label(s: string, max_len: number): string
	local clean = string.gsub(s, "[\r\n\t]+", " ")
	clean = string.match(clean, "^%s*(.-)%s*$") or clean
	if #clean <= max_len then
		return clean
	end
	return string.sub(clean, 1, max_len - 1) .. "…"
end

local last_error: string? = nil

local function safe_refresh(cx: WindowCx?)
	if not cx then
		return
	end
	local ok, err = pcall(refresh, cx)
	if not ok and tostring(err) ~= last_error then
		last_error = tostring(err)
		error(err, 0)
	end
end

local function toggle_finished_steps(cx: WindowCx)
	hide_finished_steps = not hide_finished_steps
	safe_refresh(cx)
	tern.chrome.refresh()
	cx:toast("info", if hide_finished_steps then "Finished chat steps hidden automatically" else "Finished chat steps shown")
end

tern.command({
	id = "toggle-chat-steps",
	title = "Pi ACP: Toggle Finished Steps",
	icon = "list",
	run = toggle_finished_steps,
})

tern.chrome.widget("pi-steps", {
	name = "Pi Steps",
	icon = "list",
	render = function(pane: StatusPaneInfo?)
		if not pane or agent_of_pane[pane.pane] ~= "pi" then
			return nil
		end
		local hidden = hide_finished_steps
		return {
			text = "",
			tone = if hidden then "muted" else "accent",
			title = if hidden then "Show Pi finished steps" else "Hide Pi finished steps",
			command = "plugin.agent-tabs.toggle-chat-steps",
			card = {
				{
					id = "steps",
					text = if hidden then "Process steps hidden after reply" else "All process steps visible",
					actions = {
						{ id = "toggle", label = if hidden then "Show steps" else "Hide steps" },
					},
				},
			},
		}
	end,
})

tern.chrome.widget("all-agents", {
	name = "All Tabs & Agents",
	description = "Shows all tabs and detected coding agents with quick switch",
	icon = "layers",
	render = function(_pane: StatusPaneInfo?)
		local total = #all_tabs_snapshot
		if total == 0 then
			return nil
		end
		local counts: { [string]: number } = {}
		local order: { string } = {}
		local waiting_items: { TabSnapshot } = {}
		local working_items: { TabSnapshot } = {}
		local unread_items: { TabSnapshot } = {}
		local idle_items: { TabSnapshot } = {}
		for _, item in ipairs(all_tabs_snapshot) do
			if not counts[item.display] then
				counts[item.display] = 0
				table.insert(order, item.display)
			end
			counts[item.display] += 1
			if item.status == "waiting" then
				table.insert(waiting_items, item)
			elseif item.status == "working" then
				table.insert(working_items, item)
			elseif item.status == "unread" then
				table.insert(unread_items, item)
			else
				table.insert(idle_items, item)
			end
		end

		local busy_count = #waiting_items + #working_items
		local unread_count = #unread_items
		local idle_count = #idle_items
		local bar_tone: string? = nil
		if #waiting_items > 0 then
			bar_tone = "warn"
		elseif #working_items > 0 then
			bar_tone = "accent"
		elseif unread_count > 0 then
			bar_tone = "ok"
		end

		local status_parts: { string } = {}
		if #waiting_items > 0 then
			table.insert(status_parts, string.format("%d waiting", #waiting_items))
		end
		if #working_items > 0 then
			table.insert(status_parts, string.format("%d working", #working_items))
		end
		if unread_count > 0 then
			table.insert(status_parts, string.format("%d unread", unread_count))
		end
		if #status_parts == 0 then
			table.insert(status_parts, "All idle")
		end

		local rows: { WidgetCardRow } = {
			{
				id = "summary",
				label = string.format("%d/%d active", busy_count, total),
				text = table.concat(status_parts, " · "),
				tone = bar_tone or "muted",
				meter = busy_count / total,
			},
			{
				id = "filter",
				tabs = true,
				actions = {
					{ id = "tab-all", label = string.format("All (%d)", total), selected = all_agents_filter == "all" },
					{ id = "tab-active", label = string.format("Active (%d)", busy_count), selected = all_agents_filter == "active" },
					{ id = "tab-unread", label = string.format("Done (%d)", unread_count), selected = all_agents_filter == "unread" },
					{ id = "tab-idle", label = string.format("Idle (%d)", idle_count), selected = all_agents_filter == "idle" },
				},
			},
		}

		local function append_item_row(item: TabSnapshot)
			if #rows >= 36 then
				return
			end
			local badge = ""
			local row_tone: string? = if item.active then "accent" else "muted"
			if item.status == "waiting" then
				badge = " !"
				row_tone = "warn"
			elseif item.status == "working" then
				badge = " *"
				row_tone = "accent"
			elseif item.status == "unread" then
				badge = " +"
				row_tone = "ok"
			end
			table.insert(rows, {
				id = "pane-" .. tostring(item.pane),
				label = string.format("%d %s%s", item.position, item.display, badge),
				text = truncate_label(item.title, 48),
				tone = row_tone,
				actions = if item.active then nil else {
					{ id = "focus", label = "Switch" },
				},
			})
		end

		local function append_group(heading_text: string, group_items: { TabSnapshot }, show_heading: boolean)
			if #group_items == 0 then
				return
			end
			if show_heading and #rows < 36 then
				table.insert(rows, {
					heading = true,
					text = heading_text,
					label = tostring(#group_items),
				})
			end
			for _, item in ipairs(group_items) do
				append_item_row(item)
			end
		end

		if all_agents_filter == "active" then
			append_group("Needs attention", waiting_items, #waiting_items > 0 and #working_items > 0)
			append_group("Working", working_items, #waiting_items > 0 and #working_items > 0)
			if busy_count == 0 then
				table.insert(rows, { text = "No active agents right now", tone = "muted" })
			end
		elseif all_agents_filter == "unread" then
			append_group("Finished", unread_items, false)
			if unread_count == 0 then
				table.insert(rows, { text = "No unread completions", tone = "muted" })
			end
		elseif all_agents_filter == "idle" then
			append_group("Idle", idle_items, false)
			if idle_count == 0 then
				table.insert(rows, { text = "No idle tabs", tone = "muted" })
			end
		else
			local active_groups = (if #waiting_items > 0 then 1 else 0)
				+ (if #working_items > 0 then 1 else 0)
				+ (if unread_count > 0 then 1 else 0)
				+ (if idle_count > 0 then 1 else 0)
			local show_headings = active_groups > 1
			append_group("Needs attention", waiting_items, show_headings)
			append_group("Working", working_items, show_headings)
			append_group("Finished", unread_items, show_headings)
			append_group("Idle", idle_items, show_headings)
		end

		local summary_parts: { string } = {}
		for _, name in ipairs(order) do
			table.insert(summary_parts, string.format("%d %s", counts[name], name))
		end
		local bar_text = string.format("%d · %s", total, table.concat(summary_parts, " · "))
		return {
			text = bar_text,
			tone = bar_tone,
			title = "All tabs & agents",
			card = rows,
		}
	end,
})

tern.on("widget_action", function(ev: WidgetActionEvent, cx: WindowCx)
	if ev.widget == "pi-steps" and ev.act == "toggle" then
		toggle_finished_steps(cx)
		return true
	end
	if ev.widget == "all-agents" and ev.row == "filter" then
		if ev.act == "tab-all" then
			all_agents_filter = "all"
		elseif ev.act == "tab-active" then
			all_agents_filter = "active"
		elseif ev.act == "tab-unread" then
			all_agents_filter = "unread"
		elseif ev.act == "tab-idle" then
			all_agents_filter = "idle"
		else
			return false
		end
		tern.chrome.refresh()
		return true
	end
	if ev.widget == "all-agents" and ev.act == "focus" then
		local pid_str = string.match(ev.row, "^pane%-(%d+)$")
		local pid = if pid_str then tonumber(pid_str) else nil
		if pid then
			cx.layout:focus(pid)
			return true
		end
	end
	return false
end)

local EVENTS = {
	"window_start",
	"focus",
	"tab_created",
	"tab_closed",
	"pane_created",
	"pane_closed",
	"pane_exited",
	"pane_alert_changed",
	"settings_changed",
	"title",
	"cwd",
	"agent_state",
	"agent_finished",
}
for _, ev_name in ipairs(EVENTS) do
	tern.on(ev_name, function(a: any, b: any)
		local cx: WindowCx? = if ev_name == "window_start" then a else b
		if ev_name == "agent_finished" and type(a) == "table" and type(a.pane) == "number" and a.result == "done" and cx then
			local focused = cx.session:focused()
			if focused ~= a.pane then
				unseen_done[a.pane] = true
			end
		elseif ev_name == "agent_state" and type(a) == "table" and type(a.pane) == "number" then
			if a.new == "working" or a.new == "waiting_input" then
				unseen_done[a.pane] = nil
			end
		elseif (ev_name == "focus" or ev_name == "pane_exited") and type(a) == "table" and type(a.pane) == "number" then
			unseen_done[a.pane] = nil
		elseif ev_name == "pane_alert_changed" and type(a) == "table" and type(a.pane) == "number" and a.alert == false then
			unseen_done[a.pane] = nil
		end
		safe_refresh(cx)
	end)
end

local function poll(cx: WindowCx?)
	local ok, err = true, nil
	if cx then
		ok, err = pcall(refresh, cx)
	end
	tern.timer(POLL_MS, poll)
	if not ok and tostring(err) ~= last_error then
		last_error = tostring(err)
		error(err, 0)
	end
end

tern.timer(0, poll)

-- Chrome/Arc-style icon-only vertical tab rail when Hide side tabs (tabs-auto) is enabled.
-- Performance critical: NEVER put :has() on html or body (Stencil's CSS engine would re-scan
-- the entire window DOM on every pointer hover). Instead, collapsed 52px is the unconditional
-- base state, and expansion uses only direct/sibling selectors on #sidebar and #tabbar.
local SIDEBAR_RAIL_CSS = [[
html.tabs-v.tabs-auto {
	--vt-strip: 52px !important;
}
html.tabs-v.tabs-auto #sidebar {
	transform: none !important;
	width: 52px !important;
	padding-left: 8px !important;
	padding-right: 6px !important;
	overflow-x: hidden !important;
	transition:
		width 0.18s var(--out),
		background-color 0.18s var(--ease),
		box-shadow 0.18s var(--ease) !important;
}
html.tabs-v.tabs-auto #sidebar > * {
	opacity: 1 !important;
}
html.tabs-v.tabs-auto #sidebar::after {
	display: none !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #sidebar::before {
	content: "";
	position: absolute;
	left: 17px;
	width: 20px;
	top: calc(var(--tn-bar) / var(--tn-zoom, 1) + 10px);
	height: 1px;
	border-radius: 1px;
	background: var(--l2);
	opacity: 1;
	pointer-events: none;
	transition: opacity 0.14s var(--ease);
}
html.tabs-v.tabs-auto #sidebar .nav-head,
html.tabs-v.tabs-auto #sidebar .tn-vt-find,
html.tabs-v.tabs-auto #sidebar .tn-vt-none {
	opacity: 0 !important;
	pointer-events: none !important;
	white-space: nowrap !important;
	transition: opacity 0.14s var(--ease) !important;
}
html.tabs-v.tabs-auto #sidebar .nav-row {
	width: 38px !important;
	padding-left: 10px !important;
	padding-right: 10px !important;
	justify-content: flex-start !important;
	overflow: hidden !important;
	box-shadow: none !important;
}
html.tabs-v.tabs-auto #sidebar .nav-row > :not(.tn-dk):not(.tn-tab-icon):not(.ico) {
	opacity: 0 !important;
	pointer-events: none !important;
}
html.tabs-v.tabs-auto #sidebar .tn-ib-foot {
	margin-left: 5px !important;
	transition: margin-left 0.18s var(--out);
}
html.tabs-v.tabs-auto #sidebar :is(.tn-up, .tn-kick) {
	width: 28px !important;
	height: 28px !important;
	padding: 0 7px !important;
	margin-left: 5px !important;
	gap: 0 !important;
	justify-content: flex-start !important;
	overflow: hidden !important;
	font-size: 0 !important;
	border-radius: 8px !important;
}
html.tabs-v.tabs-auto #sidebar :is(.tn-up, .tn-kick) > :not(.ico) {
	display: none !important;
}

/* Base collapsed 52px top avatar in Studio & Rail */
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar {
	transform: none !important;
	opacity: 1 !important;
	pointer-events: auto !important;
	-webkit-app-region: no-drag !important;
	width: 52px !important;
	padding-left: 8px !important;
	padding-right: 6px !important;
	justify-content: center !important;
	transition:
		width 0.18s var(--out),
		padding 0.18s var(--out),
		opacity 0.14s var(--ease) !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tb-in {
	flex: 0 0 38px !important;
	width: 38px !important;
	justify-content: center !important;
	align-items: center !important;
	gap: 0 !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tb-in > .tb-lead {
	display: contents !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tb-in > :not(.tn-peers):not(.tb-lead),
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tb-lead > :not(.tn-peers) {
	display: none !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tn-peers:not([hidden]) {
	margin: 0 auto !important;
	padding: 0 !important;
	width: 32px !important;
	height: 32px !important;
	min-width: 0 !important;
	justify-content: center !important;
	border-radius: 9px !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tn-peers > .tn-peer-av {
	width: 22px !important;
	height: 22px !important;
}
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar .tn-peers > :not(.tn-me):not(:first-child) {
	display: none !important;
}

/* Expanded #sidebar (only touches #sidebar & sibling #tabbar — 0 cost on #panel/html, no nested :has()) */
html.tabs-v.tabs-auto.tn-vt-out #sidebar,
html.tabs-v.tabs-auto #sidebar:hover,
html.tabs-v.tabs-auto #sidebar:has(.tn-vt-find:focus-within),
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar:hover ~ #sidebar,
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar:has(.tb-add.open, .tn-peers[aria-expanded="true"]) ~ #sidebar,
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #sidebar:has(~ #tabbar:hover, ~ #tabbar .tb-add.open, ~ #tabbar .tn-peers[aria-expanded="true"]) {
	width: var(--vt-w) !important;
	background: var(--pop-bg) !important;
	-webkit-backdrop-filter: var(--pop-filter) !important;
	backdrop-filter: var(--pop-filter) !important;
	box-shadow:
		0 0 0 0.5px var(--pop-edge),
		2px 0 4px light-dark(rgb(0 0 0/6%), rgb(0 0 0/30%)),
		18px 0 48px -16px light-dark(rgb(0 0 0/22%), rgb(0 0 0/55%)) !important;

	&::before {
		opacity: 0 !important;
	}
	.nav-head,
	.tn-vt-find,
	.tn-vt-none {
		opacity: 1 !important;
		pointer-events: auto !important;
	}
	.nav-row {
		width: auto !important;
		padding-right: 8px !important;
	}
	.nav-row > :not(.tn-dk):not(.tn-tab-icon):not(.ico) {
		opacity: 1 !important;
		pointer-events: auto !important;
	}
	.tn-ib-foot {
		margin-left: 0 !important;
	}
	:is(.tn-up, .tn-kick) {
		width: auto !important;
		height: 28px !important;
		padding: 0 10px 0 7px !important;
		margin-left: 0 !important;
		gap: 6px !important;
		justify-content: flex-start !important;
		font-size: 12px !important;
		border-radius: 999px !important;
	}
	:is(.tn-up, .tn-kick) > :not(.ico) {
		display: inline !important;
	}
}

/* Expanded #tabbar in Studio & Rail */
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto.tn-vt-out #tabbar,
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar:is(:hover, :focus-within),
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar:has(.tb-add.open, .tn-peers[aria-expanded="true"]),
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #sidebar:is(:hover, :has(.tn-vt-find:focus-within)) ~ #tabbar,
html:is(.lay-studio, .lay-rail).tabs-v.tabs-auto #tabbar:has(~ #sidebar:hover, ~ #sidebar:has(.tn-vt-find:focus-within)) {
	width: var(--vt-w) !important;
	justify-content: flex-start !important;

	.tb-in {
		flex: 1 1 auto !important;
		width: auto !important;
		justify-content: flex-start !important;
	}
	.tb-in .tn-session-tab:not([hidden]) {
		display: inline-flex !important;
	}
	.tb-in .tb-add:not([hidden]) {
		display: grid !important;
		place-items: center !important;
	}
	.tb-in .tb-blocks:not([hidden]) {
		display: flex !important;
		left: 8px !important;
		right: 8px !important;
		justify-content: center !important;
	}
	.tb-in .tb-blocks.open:not([hidden]) {
		background: var(--raise) !important;
	}
	.tn-peers:not([hidden]) {
		margin: 0 0 0 2px !important;
		padding: 0 5px !important;
		width: auto !important;
		height: 26px !important;
		min-width: 30px !important;
		border-radius: 8px !important;
	}
	.tn-peers > .tn-peer-av {
		width: 20px !important;
		height: 20px !important;
	}
	.tn-peers > .tn-peer-av:not([hidden]),
	.tn-peers > .tn-peer-more:not([hidden]) {
		display: inline-grid !important;
	}
}
html.lay-studio.tabs-v.tabs-auto.tn-vt-out #tabbar,
html.lay-studio.tabs-v.tabs-auto #tabbar:is(:hover, :focus-within),
html.lay-studio.tabs-v.tabs-auto #tabbar:has(.tb-add.open, .tn-peers[aria-expanded="true"]),
html.lay-studio.tabs-v.tabs-auto #sidebar:is(:hover, :has(.tn-vt-find:focus-within)) ~ #tabbar,
html.lay-studio.tabs-v.tabs-auto #tabbar:has(~ #sidebar:hover, ~ #sidebar:has(.tn-vt-find:focus-within)) {
	padding: 0 10px 0 calc(max(78px, var(--tl-inset, 0px)) / var(--tn-zoom, 1)) !important;
	.tb-in .tb-files:not([hidden]) {
		display: inline-flex !important;
	}
}
html.csd:not(.csd-tl).lay-studio.tabs-v.tabs-auto.tn-vt-out #tabbar,
html.csd:not(.csd-tl).lay-studio.tabs-v.tabs-auto #tabbar:is(:hover, :focus-within),
html.csd:not(.csd-tl).lay-studio.tabs-v.tabs-auto #tabbar:has(.tb-add.open, .tn-peers[aria-expanded="true"]),
html.csd:not(.csd-tl).lay-studio.tabs-v.tabs-auto #sidebar:is(:hover, :has(.tn-vt-find:focus-within)) ~ #tabbar,
html.csd:not(.csd-tl).lay-studio.tabs-v.tabs-auto #tabbar:has(~ #sidebar:hover, ~ #sidebar:has(.tn-vt-find:focus-within)) {
	padding: 0 10px !important;
}
html.lay-rail.tabs-v.tabs-auto.tn-vt-out #tabbar,
html.lay-rail.tabs-v.tabs-auto #tabbar:is(:hover, :focus-within),
html.lay-rail.tabs-v.tabs-auto #tabbar:has(.tb-add.open, .tn-peers[aria-expanded="true"]),
html.lay-rail.tabs-v.tabs-auto #sidebar:is(:hover, :has(.tn-vt-find:focus-within)) ~ #tabbar,
html.lay-rail.tabs-v.tabs-auto #tabbar:has(~ #sidebar:hover, ~ #sidebar:has(.tn-vt-find:focus-within)) {
	padding: calc(var(--tn-rail-top) / var(--tn-zoom, 1)) 6px 2px 10px !important;
	.tb-in {
		gap: 2px !important;
	}
	.tb-in .tb-set:not([hidden]) {
		display: inline-flex !important;
	}
}
]]
tern.css("sidebar-rail", SIDEBAR_RAIL_CSS)
