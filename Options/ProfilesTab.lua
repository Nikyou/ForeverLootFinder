local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}
local WIDTH = Options.COLUMN - 20
local GAP = 14

local function db() return ns.addon.db end

local function profileItems(excludeCurrent)
    local items = {}
    local current = db():GetCurrentProfile()
    local profiles = db():GetProfiles()
    table.sort(profiles)
    for _, name in ipairs(profiles) do
        if not excludeCurrent or name ~= current then items[#items + 1] = {value = name, text = name} end
    end
    return items
end

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Current profile"])
    left.help(L["Profiles hold display and alert settings. Filters and favourites are per character."], 0)
    controls.current = W.Dropdown(parent, WIDTH, profileItems, function(value) db():SetProfile(value) end)
    left.place(controls.current, 30 + GAP)

    left.title(L["New profile"])
    controls.newName = W.EditBox(parent, WIDTH - 90)
    left.place(controls.newName, 30 + GAP, 6)
    local createButton = W.Button(parent, L["Create"], nil, 22, function()
        local name = strtrim(controls.newName:GetText() or "")
        if name ~= "" then
            db():SetProfile(name)
            controls.newName:SetText("")
        end
    end)
    createButton:FitWidth()
    createButton:SetPoint("LEFT", controls.newName, "RIGHT", 6, 0)

    left.title(L["Copy from"])
    left.help(L["Copies another profile into this one."], 0)
    controls.copy = W.Dropdown(parent, WIDTH, function() return profileItems(true) end, function(value)
        Options:Confirm(format(L["Overwrite the current profile with \"%s\"?"], value),
                        {{label = L["Copy"], onClick = function() db():CopyProfile(value) end}, {label = L["Cancel"]}})
        controls.copy:SetValue(nil)
    end, L["Select a profile"])
    left.place(controls.copy, 30 + GAP)

    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Delete a profile"])
    controls.delete = W.Dropdown(parent, WIDTH, function() return profileItems(true) end, function(value)
        Options:Confirm(format(L["Delete the profile \"%s\"?"], value), {
            {
                label = L["Delete"],
                onClick = function()
                    db():DeleteProfile(value)
                    Options:RefreshActiveTab()
                end,
            }, {label = L["Cancel"]},
        })
        controls.delete:SetValue(nil)
    end, L["Select a profile"])
    right.place(controls.delete, 30 + GAP)

    right.title(L["Reset"])
    local reset = W.Button(parent, L["Reset current profile"], nil, 22, function()
        Options:Confirm(L["Reset this profile?"],
                        {{label = L["Reset"], onClick = function() db():ResetProfile() end}, {label = L["Cancel"]}})
    end)
    reset:FitWidth()
    right.place(reset, 30 + GAP)

    right.title(L["Share"])
    right.help(L["Share this profile as a string. Import asks before replacing."], 0)
    local export = W.Button(parent, L["Export profile"], nil, 22, function() Options:ShowProfileExport() end)
    export:FitWidth()
    right.place(export, 30)
    local import = W.Button(parent, L["Import profile"], nil, 22, function() Options:ShowProfileImport() end)
    import:FitWidth()
    import:SetPoint("LEFT", export, "RIGHT", 6, 0)
end

local function refresh()
    controls.current:SetValue(db():GetCurrentProfile())
    controls.copy:SetValue(nil)
    controls.delete:SetValue(nil)
end

table.insert(ns.OptionsTabs, {key = "profiles", label = L["Profiles"], Create = create, Refresh = refresh})
