local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Style = FS.Style

---------------------------------------------------------------------------
-- "War Hall": stone, bronze and class banners.
-- A look is only data: textures, colours and the heading font. The pages ask
-- FS.Style for them, so another look is one more file like this one.
-- The artwork in Media\WarHall is drawn for this addon. The heading font is
-- Cinzel (SIL Open Font License, see Cinzel-OFL.txt).
---------------------------------------------------------------------------

local DIR = "Interface\\AddOns\\FellowshipSync\\Media\\WarHall\\"

Style.SKINS = Style.SKINS or {}
table.insert(Style.SKINS, {
    id = "warhall",
    name = "War Hall",
    dir = DIR,
    headingFont = DIR .. "Cinzel-Bold.ttf",
    -- bg / border / accent are what the pages use for bars and highlights
    palette = { bg = { 0.14, 0.12, 0.105 }, border = { 0.43, 0.30, 0.15 }, accent = { 0.95, 0.76, 0.42 } },
    window = { 0.165, 0.138, 0.122 },
    header = { 0.34, 0.105, 0.09 },
    rail = { 0.105, 0.085, 0.075 },
    -- Boxes: { tint of the stone, edge colour, edge width, thin inner line }
    roles = {
        panel  = { { 0.150, 0.125, 0.110 }, { 0.43, 0.30, 0.15 }, 1 },
        card   = { { 0.120, 0.098, 0.087 }, { 0.55, 0.39, 0.20 }, 2, { 0.045, 0.034, 0.028 } },
        header = { { 0.095, 0.075, 0.066 }, { 0.36, 0.26, 0.14 }, 1 },
        pill   = { { 0.090, 0.072, 0.063 }, { 0.33, 0.24, 0.13 }, 1 },
        accent = { { 0.250, 0.170, 0.095 }, { 0.70, 0.50, 0.26 }, 2, { 0.09, 0.055, 0.03 } },
    },
    button = { bg = { 0.185, 0.145, 0.118 }, edge = { 0.46, 0.33, 0.17 }, text = { 0.90, 0.84, 0.73 } },
    buttonActive = { bg = { 0.50, 0.135, 0.105 }, edge = { 0.86, 0.64, 0.34 }, text = { 1.00, 0.92, 0.77 } },
    input = { bg = { 0.045, 0.036, 0.031 }, edge = { 0.36, 0.26, 0.14 } },
    rows = { { 0.120, 0.099, 0.087 }, { 0.155, 0.130, 0.114 } },
    selfRow = { 0.32, 0.115, 0.09 },
    pinRow = { 0.24, 0.17, 0.075 },
    text = { heading = { 0.97, 0.87, 0.68 }, normal = { 0.95, 0.83, 0.60 }, highlight = { 0.95, 0.91, 0.83 }, disable = { 0.74, 0.67, 0.56 } },
    -- Colour codes written into texts, moved to tones that read well on dark stone
    hex = { ["0070dd"] = "4a9fff", ["0070de"] = "4a9fff", ["a335ee"] = "c078ff", ["ffd100"] = "f6cf7a", ["888888"] = "b9a88e", ["aaaaaa"] = "c4b59c", ["666666"] = "948670", ["cccccc"] = "d8cbb5",
            ["ffffff"] = "f2e8d6", ["00e6ff"] = "7fd6e8", ["ff5555"] = "ff7a66", ["ff4040"] = "ff7a66", ["ff7777"] = "ff9080" },
})
